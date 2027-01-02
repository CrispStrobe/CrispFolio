"""Separate local-window ablation on the natural rescue excerpts."""
import argparse
from collections import Counter
import json
from pathlib import Path
from benchmark_natural_rescue import prepare, REFERENCES, CONFIRMATION, FINAL, cases
from reuse_encoder import encode
from semantic_span_fill import span_fill


def evaluate(works, vectors):
    totals, changes = {}, {}
    for name, case, a, b in cases(works):
        gold = {(i,j) for i,(r,_) in enumerate(a) for j,(s,_) in enumerate(b) if r&s}
        pairs = [tuple([v[sl] for _,sl in side] for side in (a,b)) for v in vectors]
        baseline, added = span_fill(*pairs)
        for key in ("all", case.split("-")[0], name):
            totals.setdefault(key,Counter()).update(cases=1, gold=len(gold),
                before=len(baseline & gold), after=len((baseline|added) & gold),
                wrongBefore=len(baseline-gold), newWrong=len(added-gold))
        if added:
            changes[name+"/"+case] = dict(added=sorted(added), newWrong=sorted(added-gold))
    return dict(totals=totals,changes=changes)


def rescue_bounds(report, directory):
    """Bound incremental true positives when earlier exact link IDs are incomplete."""
    totals = Counter()
    seen = set()
    for filename in ("natural-rescue", "rescue-confirmation", "rescue-final"):
        for name, case, row in json.loads((directory/(filename+".json")).read_bytes()):
            key = name+"/"+case
            if key in seen:
                raise ValueError("Duplicate case")
            seen.add(key)
            counts = row["totals"]
            change = report["changes"].get(key, {})
            if change.get("newWrong"):
                raise ValueError("Unsafe addition")
            candidates = set(map(tuple,change.get("added",[])))
            known = {tuple(edge) for record in row["changes"].values() for edge in record["added"]}
            remaining = len(candidates-known)
            totals.update(cases=1, before=counts["correct"], gold=counts["gold"],
                          wrong=counts["wrong"],
                          gainMin=max(0,remaining-counts["priorCorrect"]),
                          gainMax=min(remaining,counts["gold"]-counts["correct"]))
    if not set(report["changes"]).issubset(seen):
        raise ValueError("No previous receipt for changed case")
    return totals


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for key in ("source", "e5", "mini"):
        parser.add_argument(key, type=Path)
    args = parser.parse_args()
    works, texts = prepare(args.source, {**REFERENCES, **CONFIRMATION, **FINAL})
    vectors = [encode(texts, args.e5), encode(texts, args.mini, "mini")]
    report = evaluate(works, vectors)
    report["rescueBounds"] = rescue_bounds(report, Path(__file__).resolve().parents[1]/"docs/benchmarks")
    print(json.dumps(report, sort_keys=True))
