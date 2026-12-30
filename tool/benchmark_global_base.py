"""Larger-encoder global paths on the same development roster."""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import numpy as np
from benchmark_global import (CONFIRM, EXPECTED, PLATO, PRIOR, SECOND, WIDE, decode,
                              compare, replay, astronomy, affinity, lattice)
from benchmark_interval_transfer import FRESH, astronomy_cases
from benchmark_mass_transfer import scenarios
from benchmark_parallel_robustness import normalized, read_inputs
from semantic_wide_blocks import features
from encode_global_base import read_base


def larger(directory, key, expected):
    m, v, audit = read_inputs(directory, directory/"vectors.jsonl")
    if audit["manifestSha256"] != expected:
        raise ValueError("Unexpected roster")
    v = np.frombuffer(read_base(directory), np.float32).reshape(len(v), 768).astype(float)
    if not np.isfinite(v).all() or np.min(np.linalg.norm(v, axis=1)) < .01:
        raise ValueError("Invalid vectors")
    v = normalized(v)
    tests = (astronomy_cases(m, v, paired=key == "paired", child_swaps=key == "swapped")
             if expected == FRESH else scenarios(m, v))
    for panel, case, a, b in tests:
        x, y = [len(t) for _, t in a], [len(t) for _, t in b]
        yield panel, case, *lattice(affinity(features(a,b), x, y), x, y)


def combine(small, big):
    for row, other in zip(small, big, strict=True):
        if row[:2] != other[:2]:
            raise ValueError("Misordered scenarios")
        yield (*row, *other[2:])


def hybrid(skip, x, y, path, prob, margin, big, post):
    from semantic_global import extend
    result = extend(skip, path, prob, margin)
    dense = max(len(x), len(y)) >= 2*min(len(x), len(y))
    stable = {e for e in skip & big if post[e] > .8}
    if len(stable) < 4:
        return result
    common = path & big
    for i, j in big-result:
        if post[i,j] < (.95 if dense else .98) or prob[i,j] < .1:
            continue
        if any(k<i and l<j for k,l in common) and any(k>i and l>j for k,l in common):
            result.add((i,j))
    # Conflicting assignments are common in long splits. Only veto on
    # comparable counts and a strong shared competing assignment.
    if not dense:
        strong = {e for e in common if prob[e] > .90 and post[e] > .90}
        for i,j in skip-big-path:
            if prob[i,j] < .02 and post[i,j] < .02 and any(i == k or j == l for k,l in strong):
                result.remove((i,j))
    return result


def summarize(rows):
    totals, changes = {}, {}
    for panel, case, gold, skip, _, x, y, path, prob, margin, big, post, _ in rows:
        result = hybrid(skip, x, y, path, prob, margin, big, post)
        left = Counter(i for i, _ in gold)
        right = Counter(j for _, j in gold)
        many = {(i,j) for i,j in gold if left[i] > 1 or right[j] > 1}
        for name, edges in (("base", big), ("hybrid", result)):
            row = compare(gold, skip, edges)
            row.update(cases=1, manyGold=len(many), manyCorrect=len(edges & many),
                       removedWrong=len(skip-edges-gold))
            totals.setdefault(name, Counter()).update(row)
        if result != skip:
            changes[panel+"/"+case] = [sorted(result-skip), sorted(skip-result),
                                       sorted(result-skip-gold), sorted((skip-result)&gold)]
    return dict(totals=totals, changes=changes)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("fresh", "relative", "wide", "previous"):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    runs = {"relative": (args.relative, EXPECTED), "wide": (args.wide, WIDE),
            "wideConfirmation": (args.wide / "confirmation", CONFIRM),
            "previous": (args.previous, PRIOR),
            "previousConfirmation": (args.previous / "confirmation", SECOND),
            "natural": (args.previous / "natural", PLATO)}
    for key in ("astronomy", "paired", "swapped"):
        runs[key] = (args.fresh, FRESH)
    results = {}
    for key, (d, sha) in runs.items():
        small = (astronomy(d, paired=key == "paired", child_swaps=key == "swapped")
                 if sha == FRESH else replay(d, sha))
        results[key] = summarize(combine(decode(small), larger(d, key, sha)))
        results[key]["baseSha256"] = hashlib.sha256((d/"base.bin").read_bytes()).hexdigest()
    print(json.dumps(results, sort_keys=True, separators=(",", ":")))


if __name__ == "__main__":
    main()
