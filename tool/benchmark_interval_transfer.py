"""Evaluate the frozen and revised interval rules, keeping stress cases separate."""
import argparse
from collections import Counter
import json
from pathlib import Path

from benchmark_mass_transfer import (EXPECTED, WIDE, PRIOR, PLATO, SECOND, CONFIRM,
                                     replay, read_inputs, predict, predict_wide,
                                     features, units, compare, RECEIPTS)
from semantic_interval_chain import complete, guarded
from semantic_mass_support import recover

FRESH = "0c7f7dae71d6a81f3cb30e6ceb34f069f3d60d65844bfa94c811bc51b0a5f24b"
# Zero-based Latin body paragraphs covered by each Arabic passage.
REFS = {
    "thab-ann": [(0,)]*7 + [(1,)] + [(2,)]*2 + [(3,)]*4 + [(4,)]*10 + [(5,)]*6,
    "alhaz-conf": [(0,)]*3 + [(0, 1), (1,), (1, 2), (2,), (3,), (4,)] + [(5,)]*5,
}


def astronomy(directory, *, paired=False, child_swaps=False):
    m, v, audit = read_inputs(directory, directory / "vectors.jsonl")
    if audit["manifestSha256"] != FRESH:
        raise ValueError("Unexpected panel")
    policy = json.loads((RECEIPTS / "window-splits-qualification.json").read_bytes())["policy"]
    for name, case, s, t in astronomy_cases(m, v, paired=paired, child_swaps=child_swaps):
        base = predict_wide(s, t, predict(s, t, policy)["votes2"])["relative"]
        gold = {(i, j) for i, (r, _) in enumerate(s) for j, (u, _) in enumerate(t) if r & u}
        yield name, case, gold, base, features(s, t), [len(z) for _, z in s], [len(z) for _, z in t]



def astronomy_cases(m, v, *, paired=False, child_swaps=False):
    works = {}
    for name, (left, right) in m["panels"].items():
        a = [(frozenset(ref), v[ids]) for ref, ids in zip(REFS[name], left, strict=True)]
        works[name] = a, units(right, v)
    for name, (a, b) in works.items():
        tests = [("original", a, b), ("reverse", b, a)]
        tests.extend((f"child-{i}", a[:i]+a[i+1:], b) for i in range(len(a)))
        tests.extend((f"swap-{i}", a, b[:i]+[b[i+1], b[i]]+b[i+2:]) for i in range(len(b)-1))
        tests.extend((f"omit-{i}", a, b[:i]+b[i+1:]) for i in range(len(b)))
        for other, (_, side) in works.items():
            if other != name:
                tests.append(("cross", a, [(frozenset(), z) for _, z in side]))
        if paired:
            tests = [(f"children-{i}", a[:i]+a[i+2:], b) for i in range(len(a)-1)]
            tests.extend((f"parents-{i}", a, b[:i]+b[i+2:]) for i in range(len(b)-1))
        if child_swaps:
            tests = [(f"childSwap-{i}", a[:i]+[a[i+1], a[i]]+a[i+2:], b)
                     for i in range(len(a)-1)]
        for case, s, t in tests:
            yield name, case, s, t


def evaluate(rows):
    totals, changes = {}, {}
    for name, case, gold, relative, views, x, y in rows:
        base = recover(relative, views, x, y)
        left = Counter(i for i, _ in gold)
        right = Counter(j for _, j in gold)
        many = {(i, j) for i, j in gold if max(left[i], right[j]) > 1}
        for method, result in (("frozen", complete(base, views, x, y)),
                               ("revised", guarded(relative, base, views, x, y))):
            row = compare(gold, base, result)
            row.update(cases=1, prior=len(base & gold), manyGain=len((result-base) & many),
                       massWrong=len((base-relative)-gold), massGain=len((base-relative)&gold))
            key = method + "/" + name + "/" + case.split("-")[0]
            totals.setdefault(key, Counter()).update(row)
            if result != base:
                changes[method+"/"+name+"/"+case] = dict(
                    added=sorted(result-base), wrong=sorted(result-base-gold),
                    removed=sorted(base-result), lost=sorted((base-result)&gold))
    return dict(totals=totals, changes=changes)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("fresh", type=Path)
    parser.add_argument("--prior", nargs=3, type=Path, metavar=("RELATIVE", "WIDE", "PREVIOUS"))
    args = parser.parse_args()
    result = {"fresh": evaluate(astronomy(args.fresh))}
    result["inputs"] = json.loads((args.fresh / "manifest.json").read_bytes())["inputs"]
    if args.prior:
        relative, wide, previous = args.prior
        runs = {"relative": (relative, EXPECTED), "wide": (wide, WIDE),
                "wideConfirmation": (wide / "confirmation", CONFIRM),
                "previous": (previous, PRIOR),
                "previousConfirmation": (previous / "confirmation", SECOND),
                "natural": (previous / "natural", PLATO)}
        result.update({key: evaluate(replay(d, sha)) for key, (d, sha) in runs.items()})
    print(json.dumps(result, indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
