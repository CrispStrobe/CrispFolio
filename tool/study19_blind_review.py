"""Generate and score a blinded, pooled human review panel from the frozen epic run.

No synthetic or automatic labels are human judgments. Preparation never reveals
method, rank, score or prior scholarly gold to reviewers. Scoring fails closed
on mismatched panels and retains disagreements and missing reviews as unresolved.
"""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path

from study13_epic_retrieval import BUDGET, DATASET, PINS, QUERY_COUNT, REVISION, dump, frozen_rows, unique

PROTOCOL = "study19-blind-review-v1"
LABELS = {"relevant", "not_relevant", "uncertain"}
METHODS = (
    "crispfolio_lexical", "passim_character_alignment",
    "tesserae_no_exclusions", "tesserae_legacy_top10",
    "tesserae_latin_preset", "tesserae_source_df_10pct",
)


def canonical_digest(value):
    return hashlib.sha256(json.dumps(value, ensure_ascii=False, sort_keys=True,
                                     separators=(",", ":")).encode("utf-8")).hexdigest()


def read(path):
    return json.loads(path.read_text(encoding="utf-8"))


def build_panel(receipt):
    if (receipt.get("protocol") != "fixed-source-anchor-ablation-v1" or
            receipt.get("dataset") != DATASET or receipt.get("revision") != REVISION or
            receipt.get("licence") != "CC-BY-4.0" or
            receipt.get("pins") != {k: list(v) for k, v in PINS.items()} or
            receipt.get("review_budget_per_query") != BUDGET or
            receipt.get("source_count") != PINS["corpus"][0]):
        raise ValueError("Unexpected or unpinned historical ablation receipt")
    results = receipt["results"]
    if set(results) != set(METHODS):
        raise ValueError("Every fixed retrieval policy must be present")
    rankings = {}
    universe = None
    for method in METHODS:
        records = results[method]["per_query"]
        queries = {}
        for record in records:
            q = record["query_id"]
            returned = record["returned"]
            if (not isinstance(q, str) or not q or q in queries or not isinstance(returned, list) or
                    len(returned) > BUDGET or any(not isinstance(s, str) or not s for s in returned) or
                    len(returned) != len(set(returned)) or q in returned):
                raise ValueError(f"Invalid or duplicate retrieval row: {method}")
            queries[q] = returned
        if len(queries) != QUERY_COUNT or (universe is not None and set(queries) != universe):
            raise ValueError("Methods have different or incomplete query universes")
        universe = set(queries)
        rankings[method] = queries
    if any(s in universe for qs in rankings.values() for srcs in qs.values() for s in srcs):
        raise ValueError("Query and source identities overlap")
    pairs = {(q, s) for qs in rankings.values() for q, srcs in qs.items() for s in srcs}
    lookup = {pair: canonical_digest([PROTOCOL, REVISION, *pair]) for pair in pairs}
    if len(set(lookup.values())) != len(pairs):
        raise ValueError("Pair-ID collision")
    # Bind labels to the entire rankings, not just pair membership. A changed
    # order or result policy requires creating a new panel.
    panel_id = canonical_digest({"protocol": PROTOCOL, "dataset": DATASET,
                                 "revision": REVISION, "rankings": rankings})
    panel = {"protocol": PROTOCOL, "panel_id": panel_id, "dataset": DATASET,
             "revision": REVISION, "licence": receipt["licence"], "review_budget_per_query": BUDGET,
             "pairs": sorted(({"pair_id": pid, "query_id": q, "source_id": s}
                              for (q, s), pid in lookup.items()), key=lambda x: x["pair_id"])}
    return panel, rankings, lookup


def with_licensed_evidence(panel, cache):
    """Optional local-only packet from independently digest-verified data files."""
    cache.mkdir(parents=True, exist_ok=True)
    corpus = unique(frozen_rows(cache, "corpus"), "id")
    queries = unique(frozen_rows(cache, "queries"), "id")
    rows = []
    for pair in panel["pairs"]:
        q, src = pair["query_id"], pair["source_id"]
        query_text, source_text = queries[q]["text"], corpus[src]["text"]
        if (not isinstance(query_text, str) or not query_text.strip() or
                not isinstance(source_text, str) or not source_text.strip()):
            raise ValueError("Missing review evidence")
        rows.append(pair | {"query_text": query_text, "source_text": source_text})
    return panel | {"pairs": rows, "evidence_credit":
        "PoetryMTEB/LatinEpicIntertextualityRetrieval; Burns et al. 2021 scholarly parallels; CC BY 4.0; "
        f"https://huggingface.co/datasets/{DATASET}/tree/{REVISION}"}


def template(panel, reviewer="", only=None):
    return {"protocol": PROTOCOL, "panel_id": panel["panel_id"], "reviewer": reviewer,
            "judgments": [{"pair_id": p["pair_id"], "label": None, "reason": ""}
                          for p in panel["pairs"] if only is None or p["pair_id"] in only]}


def read_labels(payload, panel, allowed_labels):
    if payload.get("protocol") != PROTOCOL or payload.get("panel_id") != panel["panel_id"]:
        raise ValueError("Judgments belong to a different panel")
    reviewer = payload.get("reviewer")
    if not isinstance(reviewer, str) or not reviewer.strip():
        raise ValueError("Distinct reviewer identifier required")
    pair_ids = {p["pair_id"] for p in panel["pairs"]}
    seen, labels = set(), {}
    raw = payload.get("judgments")
    if not isinstance(raw, list):
        raise ValueError("Judgment list required")
    for row in raw:
        if not isinstance(row, dict) or set(row) != {"pair_id", "label", "reason"}:
            raise ValueError("Invalid judgment fields")
        pid, label, reason = row["pair_id"], row["label"], row["reason"]
        if not isinstance(pid, str) or pid not in pair_ids or pid in seen:
            raise ValueError("Unknown or duplicate judged pair")
        seen.add(pid)
        if not isinstance(reason, str):
            raise ValueError("Reason must be text")
        if label is None and not reason.strip():
            continue  # Unsubmitted blank template row.
        if not isinstance(label, str) or label not in allowed_labels or not reason.strip():
            raise ValueError("Every submitted judgment needs a valid label and reason")
        labels[pid] = label
    return reviewer.strip(), labels


def agreement(a, b):
    # Binary overlap only; uncertain/missing pairs remain visible separately.
    pairs = [(a[k], b[k]) for k in sorted(a.keys() & b.keys())
             if a[k] != "uncertain" and b[k] != "uncertain"]
    if not pairs:
        return {"binary_double_reviewed": 0, "observed_agreement": None, "cohen_kappa": None}
    n = len(pairs)
    observed = sum(x == y for x, y in pairs) / n
    ca, cb = Counter(x for x, _ in pairs), Counter(y for _, y in pairs)
    expected = sum(ca[label] * cb[label] for label in ("relevant", "not_relevant")) / (n * n)
    return {"binary_double_reviewed": n, "observed_agreement": observed,
            "cohen_kappa": (observed - expected) / (1 - expected) if expected < 1 else None}


def score(receipt, first, second, adjudicator=None):
    panel, rankings, lookup = build_panel(receipt)
    return score_panel(panel, rankings, lookup, first, second, adjudicator)


def score_panel(panel, rankings, lookup, first, second, adjudicator=None):
    """Score a validated, digest-bound panel from any frozen retrieval protocol."""
    budget_per_query = panel["review_budget_per_query"]
    if type(budget_per_query) is not int or budget_per_query <= 0:
        raise ValueError("Invalid review budget")
    reviewer_a, a = read_labels(first, panel, LABELS)
    reviewer_b, b = read_labels(second, panel, LABELS)
    if reviewer_a == reviewer_b:
        raise ValueError("The two reviewers must be distinct")
    final, conflicts, incomplete = {}, set(), set()
    for pid in lookup.values():
        if pid not in a or pid not in b:
            incomplete.add(pid)
        elif a[pid] == b[pid] and a[pid] != "uncertain":
            final[pid] = a[pid]
        else:
            conflicts.add(pid)
    resolved_by_adjudication = 0
    if adjudicator is not None:
        reviewer_c, c = read_labels(adjudicator, panel, LABELS)
        if reviewer_c in (reviewer_a, reviewer_b):
            raise ValueError("Adjudicator must be a third distinct person")
        if set(c) - conflicts:
            raise ValueError("Adjudication can only resolve double-reviewed conflicts")
        for pid, label in c.items():
            if label != "uncertain":
                final[pid] = label
                resolved_by_adjudication += 1
    result = {"protocol": PROTOCOL, "panel_id": panel["panel_id"],
              "dataset": panel["dataset"], "revision": panel["revision"], "unique_pairs": len(lookup),
              "reviewer_1_submitted": len(a), "reviewer_2_submitted": len(b),
              "double_reviewed": len(a.keys() & b.keys()),
              "unsubmitted_double_reviews": len(incomplete), "conflicts_or_uncertain": len(conflicts),
              "resolved_by_adjudication": resolved_by_adjudication,
              "adjudicated_pairs": len(final), "agreement": agreement(a, b),
              "complete": len(final) == len(lookup), "methods": {}}
    for method, qs in rankings.items():
        returned = [lookup[q, s] for q, sources in qs.items() for s in sources]
        counts = Counter(final[pid] for pid in returned if pid in final)
        positive = counts["relevant"]
        judged = sum(counts.values())
        n = len(returned)
        unresolved = n - judged
        budget = len(qs) * budget_per_query
        result["methods"][method] = {
            "queries": len(qs), "budget_slots": budget, "returned_pairs": n,
            "unfilled_slots": budget - n, "adjudicated_pairs": judged,
            "relevant": positive, "not_relevant": counts["not_relevant"], "unresolved": unresolved,
            "judgment_coverage": judged / n if n else None,
            "precision_adjudicated_only": positive / judged if judged else None,
            "precision_all_returned": positive / n if n and not unresolved else None,
            "precision_bounds_all_returned": [positive / n, (positive + unresolved) / n] if n else None,
            "relevant_per_budget_bounds": [positive / budget, (positive + unresolved) / budget],
            "relevant_per_budget": positive / budget if not unresolved else None,
        }
    # IDs only: this can be used to prepare a private adjudicator template.
    return result, conflicts - final.keys()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    commands = parser.add_subparsers(dest="command", required=True)
    prepare = commands.add_parser("prepare")
    prepare.add_argument("receipt", type=Path)
    prepare.add_argument("out", type=Path)
    prepare.add_argument("--evidence-cache", type=Path, help="Optional pinned-source text packet, local only")
    evaluate = commands.add_parser("score")
    evaluate.add_argument("receipt", type=Path)
    evaluate.add_argument("reviewer_one", type=Path)
    evaluate.add_argument("reviewer_two", type=Path)
    evaluate.add_argument("out", type=Path)
    evaluate.add_argument("--adjudicator", type=Path)
    args = parser.parse_args()
    receipt = read(args.receipt)
    panel, _, _ = build_panel(receipt)
    args.out.mkdir(parents=True, exist_ok=True)
    if args.command == "prepare":
        dump(args.out / "blind-panel.json", panel)
        dump(args.out / "reviewer-template.json", template(panel))
        if args.evidence_cache is not None:
            dump(args.out / "blind-panel-with-text.json", with_licensed_evidence(panel, args.evidence_cache))
        print(f"{len(panel['pairs'])} unique pairs; two reviews each, then adjudicate disagreements")
    else:
        result, needs_adjudication = score(receipt, read(args.reviewer_one), read(args.reviewer_two),
                                           read(args.adjudicator) if args.adjudicator else None)
        dump(args.out / "adjudication-receipt.json", result)
        dump(args.out / "adjudicator-template.json", template(panel, only=needs_adjudication))
        print(f"{result['adjudicated_pairs']}/{result['unique_pairs']} pairs adjudicated; "
              f"complete={result['complete']}")


if __name__ == "__main__":
    main()
