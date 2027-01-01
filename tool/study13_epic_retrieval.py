"""Reproduce scholar-curated historical verse retrieval with real Passim and CrispFolio."""
import argparse
from collections import defaultdict
import gzip
import hashlib
import json
import math
from pathlib import Path
import urllib.request

DATASET = "PoetryMTEB/LatinEpicIntertextualityRetrieval"
REVISION = "27f4fb7a1485f2fd6dffb5f3a2d529b0fc799e95"
PASSIM_REVISION = "878ccb3c396e814cf5110d1575ab823c21fa74c9"
PINS = {
    "corpus": (39675, "a414db005252b51ce7e388a0195c5bafebe0b44d9ad8f3f9a9787c4340935d84"),
    "queries": (482, "de0f16ec464686060cd1b63de69fdfc2e708a7a312c73a9c320acae8ad1bdd10"),
    "qrels": (978, "52969426a9727f42eb22408c12e7d0b47a6e8a38d5ea135159a40705f63bb6e0"),
}
QUERY_COUNT = 64
QUERY_OFFSET = 64  # First block was an exploratory pilot; never reuse it for calibration.
BUDGET = 10
# Character shingles appropriate to short verse lines, fixed before evaluating gold.
PASSIM_ARGS = ["--output-format", "json", "--all-pairs", "--pairwise", "--fields", "role",
               "--filterpairs", "role = 'query' AND role2 = 'source'",
               "--n", "6", "--min-match", "2", "--min-align", "18", "--maxDF", "200"]


def dump(path, obj):
    path.write_text(json.dumps(obj, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def jsonl(path):
    with (gzip.open(path, "rt", encoding="utf-8") if path.suffix == ".gz"
          else path.open(encoding="utf-8")) as f:
        for line in f:
            if line.strip():
                yield json.loads(line)


def unique(rows, key):
    result = {}
    for row in rows:
        k = row[key]
        if not isinstance(k, str) or not k or k in result:
            raise ValueError(f"Invalid/duplicate {key}: {k}")
        result[k] = row
    return result


def frozen_rows(out, section):
    import pyarrow.parquet as pq

    n, expected = PINS[section]
    path = out / f"{section}.parquet"
    url = f"https://huggingface.co/datasets/{DATASET}/resolve/{REVISION}/{section}/test-00000-of-00001.parquet"
    if not path.exists():
        with urllib.request.urlopen(url, timeout=120) as r:
            path.write_bytes(r.read())
    if hashlib.sha256(path.read_bytes()).hexdigest() != expected:
        raise ValueError(f"{section} checksum changed")
    rows = pq.read_table(path).to_pylist()
    if len(rows) != n:
        raise ValueError(f"{section} row count changed")
    return rows


def prepare(out):
    out.mkdir(parents=True, exist_ok=True)
    corpus = unique(frozen_rows(out, "corpus"), "id")
    queries = unique(frozen_rows(out, "queries"), "id")
    if set(corpus) & set(queries):
        raise ValueError("Source and query IDs overlap")
    # Selection is independent of the labels and either engine's results.
    picked = sorted(queries, key=lambda x: hashlib.sha256(x.encode()).hexdigest())[QUERY_OFFSET:QUERY_OFFSET + QUERY_COUNT]
    qrels = defaultdict(set)
    for row in frozen_rows(out, "qrels"):
        q, s = row["query-id"], row["corpus-id"]
        if q not in queries or s not in corpus or row["score"] != 1.0 or s in qrels[q]:
            raise ValueError(f"Invalid/duplicate qrel: {q}/{s}")
        qrels[q].add(s)
    if set(qrels) != set(queries):
        raise ValueError("Missing annotated queries")
    records = [
        {"id": x["id"], "text": x["text"], "role": "source",
         "group": f'{x["author"].lower()}-{x["book"]}'}
        for x in sorted(corpus.values(), key=lambda x: (x["author"], x["book"], x["line"]))
    ] + [{"id": q, "text": queries[q]["text"], "role": "query"} for q in picked]
    if any(not isinstance(x["text"], str) or not x["text"].strip() for x in records):
        raise ValueError("Empty text")
    with (out / "input.jsonl").open("w", encoding="utf-8") as f:
        for record in records:
            f.write(json.dumps(record, ensure_ascii=False) + "\n")
    dump(out / "gold.json", {q: sorted(qrels[q]) for q in picked})
    # Separate positive execution control; never included in the benchmark corpus.
    control_texts = (
        "Astronomers record the changing seasons while careful observers compare measurements.",
        "Nauta per aequora ventis faventibus ad insulam navigat.",
        "Agricola frumentum colligit et arbores diligenter curat.",
        "Magistri libros veteres legunt atque notas in tabulis scribunt.",
    )
    with (out / "control.jsonl").open("w", encoding="utf-8") as f:
        for i, control_text in enumerate(control_texts):
            for role in ("query", "source"):
                f.write(json.dumps({"id": f"control-{i}-{role}", "role": role,
                                    "text": control_text}) + "\n")


def ranked(scores):
    return [s for s, _ in sorted(scores.items(), key=lambda v: (-v[1], v[0]))[:BUDGET]]


def passim_rankings(directory, queries, sources):
    # Only a successfully written actual alignment directory may yield empty results.
    if not (directory / "_SUCCESS").is_file():
        raise ValueError("Passim alignment output missing completion marker")
    scores = {q: {} for q in queries}
    parts = sorted(p for p in directory.rglob("part-*") if p.is_file())
    if not parts:
        raise ValueError(f"No Spark alignment part files: {directory}")
    for path in parts:
        if not (path.name.endswith(".json") or path.name.endswith(".json.gz")):
            raise ValueError(f"Unexpected Spark alignment part format: {path.name}")
        for row in jsonl(path):
            q, s = row["id"], row["id2"]
            if q not in queries or s not in sources:
                raise ValueError(f"Unexpected Passim pair {q}/{s}")
            score = row["matches"]
            if type(score) is not int or score < 0:
                raise ValueError("Invalid aligned-character match count")
            for key, text in (("", queries[q]["text"]), ("2", sources[s]["text"])):
                start, end = row[f"begin{key}"], row[f"end{key}"]
                if not 0 <= start < end <= len(text):
                    raise ValueError(f"Out-of-bounds Passim alignment: {q}/{s}")
            scores[q][s] = max(score, scores[q].get(s, 0))
    return {q: ranked(v) for q, v in scores.items()}


def evaluate(rankings, gold, source_ids):
    if set(rankings) != set(gold):
        raise ValueError("Missing or unexpected query result; explicit empty lists required")
    per_query = []
    for q, relevant in sorted(gold.items()):
        returned = rankings[q]
        relevant = set(relevant)
        if not relevant or not relevant <= source_ids:
            raise ValueError("Invalid evaluation gold")
        if (len(returned) > BUDGET or len(set(returned)) != len(returned)
                or not set(returned) <= source_ids):
            raise ValueError(f"Invalid ranked candidates: {q}")
        found = [i for i, s in enumerate(returned, 1) if s in relevant]
        dcg = sum(1 / math.log2(i + 1) for i in found)
        ideal = sum(1 / math.log2(i + 1) for i in range(1, min(len(relevant), BUDGET) + 1))
        per_query.append({
            "query_id": q, "relevant_count": len(relevant), "returned": returned,
            "known_hits": len(found), "unjudged_returned": len(returned) - len(found),
            "recall": len(found) / len(relevant), "ndcg": dcg / ideal,
            "missed_known": sorted(relevant - set(returned)),
        })
    n = len(per_query)
    known = sum(x["known_hits"] for x in per_query)
    total = sum(x["relevant_count"] for x in per_query)
    return {
        "queries": n, "known_relevant": total, "retrieved_known": known,
        "micro_recall_at_10": known / total,
        "macro_recall_at_10": sum(x["recall"] for x in per_query) / n,
        "hit_rate_at_10": sum(x["known_hits"] > 0 for x in per_query) / n,
        "known_ndcg_at_10": sum(x["ndcg"] for x in per_query) / n,
        "unjudged_returned": sum(x["unjudged_returned"] for x in per_query),
        "per_query": per_query,
    }


def check_control(out):
    control = list(jsonl(out / "control.jsonl"))
    control_queries = unique([x for x in control if x["role"] == "query"], "id")
    control_sources = unique([x for x in control if x["role"] == "source"], "id")
    control_run = passim_rankings(out / "control-passim" / "align.json", control_queries, control_sources)
    dump(out / "control-receipt.json", control_run)
    expected = {q: q.replace("-query", "-source") for q in control_queries}
    if not expected or any(source not in control_run[q] for q, source in expected.items()):
        raise ValueError(f"Passim failed verse-length duplicate-text controls: {control_run!r}")
    return control_run


def compare(out):
    records = list(jsonl(out / "input.jsonl"))
    queries = unique([x for x in records if x["role"] == "query"], "id")
    sources = unique([x for x in records if x["role"] == "source"], "id")
    gold = json.loads((out / "gold.json").read_text())
    if set(queries) != set(gold):
        raise ValueError("Input and gold query universe differs")
    folio = json.loads((out / "folio.json").read_text())
    control_run = check_control(out)
    passim = passim_rankings(out / "passim" / "align.json", queries, sources)
    results = {
        "crispfolio_lexical": evaluate(folio, gold, set(sources)),
        "passim_character_alignment": evaluate(passim, gold, set(sources)),
    }
    receipt = {
        "dataset": DATASET, "revision": REVISION, "licence": "CC-BY-4.0",
        "gold": "Burns et al. 2021, published scholarly parallels, https://aclanthology.org/2021.naacl-main.389/",
        "pins": PINS, "query_selection": "SHA-256 ID order, indices 64–127; first 64 reserved as exploratory pilot",
        "source_count": len(sources), "review_budget_per_query": BUDGET,
        "passim_revision": PASSIM_REVISION, "passim_args": PASSIM_ARGS,
        "passim_positive_execution_control": "passed", "control_rankings": control_run,
        "limitation": "Positive-only scholarly qrels; unjudged pairs are not false positives. No attribution or exact span accuracy claim.",
        "results": results,
    }
    dump(out / "receipt.json", receipt)
    for k, v in results.items():
        print(f'{k}: {v["retrieved_known"]}/{v["known_relevant"]} known relevant lines, '
              f'micro Recall@10={v["micro_recall_at_10"]:.4f}, known nDCG@10={v["known_ndcg_at_10"]:.4f}')


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("command", choices=("prepare", "control", "compare"))
    p.add_argument("out", type=Path)
    args = p.parse_args()
    {"prepare": prepare, "control": check_control, "compare": compare}[args.command](args.out)
