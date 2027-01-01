"""Compare fixed anchor policies against the identical STUDY-13 positive-only gold."""
import argparse
import json
from pathlib import Path
from study13_epic_retrieval import BUDGET, DATASET, REVISION, evaluate, jsonl, unique, dump

POLICIES = ("no_exclusions", "legacy_top10", "latin_preset", "source_df_10pct")
LATIN_PRESET = "et in ad ab a de ex e per cum ut ac atque aut vel sed qui quae quod est esse sunt".split()


def compare(out):
    def read(name):
        return json.loads((out / name).read_text(encoding="utf-8"))
    rows = list(jsonl(out / "input.jsonl"))
    sources = unique([r for r in rows if r["role"] == "source"], "id")
    queries = unique([r for r in rows if r["role"] == "query"], "id")
    gold = read("gold.json")
    previous = read("receipt.json")
    if (previous["dataset"] != DATASET or previous["revision"] != REVISION or
            previous["review_budget_per_query"] != BUDGET or
            previous["passim_positive_execution_control"] != "passed" or
            set(gold) != set(queries)):
        raise ValueError("Reference protocol mismatch")
    runs = read("anchor-ablation.json")
    if set(runs) != set(POLICIES):
        raise ValueError("Missing or unexpected fixed policy")
    results = dict(previous["results"])
    if set(results) != {"crispfolio_lexical", "passim_character_alignment"}:
        raise ValueError("Both original reference channels are required")
    for policy in POLICIES:
        run = runs[policy]
        config = run["config"]
        if (config["min_shared_terms"] != 2 or config["sound_weight"] != 0 or
                config["concept_bridge"] or config["legacy_top_n"] != (10 if policy == "legacy_top10" else 0) or
                config["max_source_df_ratio"] != (0.1 if policy == "source_df_10pct" else None) or
                config["exclude_terms"] != (LATIN_PRESET if policy == "latin_preset" else [])):
            raise ValueError("Unexpected policy configuration")
        counts = run["candidate_counts"]
        if set(counts) != set(queries) or type(run["runtime_ms"]) is not int or run["runtime_ms"] < 0:
            raise ValueError("Missing runtime or candidate counts")
        rankings = run["rankings"]
        for q, count in counts.items():
            if type(count) is not int or count < len(rankings[q]) or count > len(sources):
                raise ValueError("Invalid candidate count")
        result = evaluate(rankings, gold, set(sources))
        result.update(config=config, total_candidates=sum(counts.values()), candidate_counts=counts,
                      runtime_ms=run["runtime_ms"])
        if policy == "source_df_10pct":
            lists = run["resolved_source_df_exclusions"]
            if set(lists) != {r["group"] for r in sources.values()}:
                raise ValueError("Missing resolved source-group stoplists")
            if any(not isinstance(v, list) or v != sorted(set(v)) for v in lists.values()):
                raise ValueError("Invalid source-group stoplist")
            result["resolved_source_df_exclusions"] = lists
        results["tesserae_" + policy] = result
    receipt = {k: v for k, v in previous.items() if k != "results"}
    receipt.update(protocol="fixed-source-anchor-ablation-v1", results=results,
                   scope="Internal Tesserae-inspired lexical scorer, not an external Tesserae run; same frozen scholarly qrels and actual Passim results.")
    dump(out / "anchor-receipt.json", receipt)
    for k, v in results.items():
        print(f'{k}: {v["retrieved_known"]}/{v["known_relevant"]} known positives; recall@10={v["micro_recall_at_10"]:.4f}')


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("out", type=Path)
    compare(p.parse_args().out)
