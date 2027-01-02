"""Frozen relative-parent test on additional Arabic–Latin passages."""
import argparse
from collections import Counter
import json
from pathlib import Path

from benchmark_wide_transfer import cases, predict, predict_wide, units, compare, read_inputs, RECEIPTS

EXPECTED = "7542acd315ee6ac807439797feb601b7ea0c36dd78218255fb8e9ebc652d66e6"
NATURAL = {"actions": ([0, 1, 2], [0]*5 + [1]*11 + [2]*3, 2),
           "visibility": ([0]*5 + [1]*3 + [2]*4, [0, 1, 2], 1)}


def score(items, policy, focus=None):
    totals, changes, hits = {}, {}, {}
    for name, a, b in items:
        base = predict(a, b, policy)["votes2"]
        pred = predict_wide(a, b, base)
        gold = {(i, j) for i, (r, _) in enumerate(a) for j, (s, _) in enumerate(b) if r & s}
        for method in ("baseline", "bracketed", "relative", "relativeVsBracketed"):
            ref, edges = (pred["bracketed"], pred["relative"]) if method == "relativeVsBracketed" else (base, pred[method])
            totals.setdefault(method, Counter()).update(compare(gold, ref, edges))
            if edges != ref:
                changes.setdefault(name, {})[method] = dict(
                    correct=sorted((edges-ref) & gold), wrong=sorted((edges-ref)-gold),
                    lost=sorted((ref-edges) & gold))
            if focus is not None:
                hits[method] = sorted((i, j) for i, j in edges & gold if focus in a[i][0])
    return dict(totals=totals, changes=changes, tripleHits=hits)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    d = parser.parse_args().directory
    m, v, audit = read_inputs(d, d / "vectors.jsonl")
    if audit["manifestSha256"] != EXPECTED:
        raise ValueError("Unexpected panel")
    policy = json.loads((RECEIPTS / "window-splits-qualification.json").read_bytes())["policy"]
    results = {}
    for name, (left, right) in m["panels"].items():
        if name in NATURAL:
            x, y, focus = NATURAL[name]
            a, b = units(left, v, x), units(right, v, y)
            results[name] = score([("original", a, b)], policy, focus)
            results[name+"Reverse"] = score([("reverse", b, a)], policy, focus)
            if x.count(focus) == 1:
                a = [u for u in a if focus not in u[0]]
            else:
                b = [u for u in b if focus not in u[0]]
            results[name+"Omitted"] = score([("omitted", a, b)], policy)
        else:
            results[name] = score(cases(units(left, v), units(right, v)), policy)
    # One segmentation per work. Actions overlaps Cantica.
    works = {k: sides for k, sides in m["panels"].items() if k != "actions"}
    results["crossWork"] = score((
        (x + "-" + y, units(left, v), units(right, v, [-1]*len(right)))
        for x, (left, _) in works.items() for y, (_, right) in works.items() if x != y
    ), policy)
    print(json.dumps(dict(audit=audit, inputs=m["inputs"], panels=results),
                     indent=2, sort_keys=True))


if __name__ == "__main__":
    main()
