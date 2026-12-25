"""Summarise benchmark_parallels JSONL on stdin. Keep unjudged hits separate."""
import json
import sys
from collections import defaultdict

MODES = ("auto", "exact", "spelling", "lemma")


def report(rows):
    runs = defaultdict(dict)
    editions = {}
    for row in rows:
        case = tuple(row[k] for k in ("source", "query", "target"))
        for side in ("source", "target"):
            pack = row[side]
            metadata = {k: row.get(f"{side}_{k}") for k in ("edition", "revision")}
            if editions.setdefault(pack, metadata) != metadata:
                raise ValueError(f"Inconsistent edition or revision for {pack}")
        if runs[case]:
            first = next(iter(runs[case].values()))
            for field in ("expected_refs", "control_refs"):
                if set(first[field]) != set(row[field]):
                    raise ValueError(f"Inconsistent {field} for {case}")
        mode = row["mode"]
        if mode not in MODES or mode in runs[case]:
            raise ValueError(f"Unknown or duplicate mode {mode} for {case}")
        runs[case][mode] = row
    if not runs or any(set(r) != set(MODES) for r in runs.values()):
        raise ValueError("Expected one row per mode for each case")

    review = []
    summary = []
    for mode in MODES:
        tested = hits = controls = partial = 0
        rr = recall = 0.0
        for case, results in runs.items():
            row = results[mode]
            if "skipped" in row:
                continue
            targets = set(row["expected_refs"])
            negative = set(row["control_refs"])
            refs = row["references"]
            if not targets or targets & negative or len(refs) > 10 or len(set(refs)) != len(refs):
                raise ValueError(f"Invalid labels or ranking for {case}")
            tested += 1
            if mode == "lemma" and targets - set(row["tagged_targets"]):
                partial += 1
            ranks = [i for i, ref in enumerate(refs, 1) if ref in targets]
            hits += len(ranks)
            rr += 1 / ranks[0] if ranks else 0
            recall += len(ranks) / len(targets)
            for i, ref in enumerate(refs, 1):
                if ref in targets:
                    continue
                controls += int(ref in negative)
                review.append(dict(source=case[0], query=case[1], target=case[2], ref=ref,
                                   mode=mode, rank=i, label="control" if ref in negative else "unjudged"))
        summary.append(dict(mode=mode, cases=len(runs), evaluated=tested, skipped=len(runs)-tested,
                            coverage=tested/len(runs), partial_lemma_targets=partial,
                            known_precision_at_10=hits/(10*tested) if tested else None,
                            recall_at_10=recall/tested if tested else None,
                            mrr_at_10=rr/tested if tested else None, control_hits=controls))
    return {"editions": editions, "summary": summary, "review": review}


if __name__ == "__main__":
    print(json.dumps(report(json.loads(line) for line in sys.stdin if line.strip()),
                     indent=2, ensure_ascii=False))
