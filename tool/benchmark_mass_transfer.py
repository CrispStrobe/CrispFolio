"""Measure normalized passage mass and semantic agreement on existing caches."""
import argparse
import json
from collections import Counter
from pathlib import Path

from benchmark_relative_transfer import NATURAL, EXPECTED
from benchmark_wide_transfer import (WIDE, cases, compare, predict, predict_wide,
                                     read_inputs, units, RECEIPTS)
from semantic_wide_blocks import features


def scenarios(m, v):
    if isinstance(m["panels"], list):
        panels = {}
        for p in m["panels"]:
            if "intact" in p["cases"]:
                panels[p["id"]] = [[u["windows"] for u in side] for side in p["cases"]["intact"]]
        m = {"panels": panels}
    works = {}
    for name, (left, right) in m["panels"].items():
        if name != "actions":
            works[name] = units(left, v), units(right, v)
        if name == "Saffar3":
            yield name, "original", units(left, v, [0,1,2,3,3,3,4,5,6,7]), units(right, v)
        elif name == "boundary":
            yield name, "original", units(left, v, [0,1,1,1,2,3,4,5]), units(right, v)
        elif name in NATURAL:
            x, y, focus = NATURAL[name]
            a, b = units(left, v, x), units(right, v, y)
            yield name, "original", a, b
            yield name, "reverse", b, a
            for side, items in enumerate((a, b)):
                for i, (refs, _) in enumerate(items):
                    label = "drop" if focus in refs else "other"
                    cut = items[:i] + items[i+1:]
                    yield name, f"{label}-{side}-{i}", (a if side else cut), (cut if side else b)
        else:
            for case in cases(*works[name]):
                yield name, *case
    for x, (a, _) in works.items():
        for y, (_, b) in works.items():
            if x != y:
                yield "crossWork", x+"-"+y, a, [(frozenset(), vec) for _, vec in b]


def replay(directory, expected):
    m, v, audit = read_inputs(directory, directory / "vectors.jsonl")
    if audit["manifestSha256"] != expected:
        raise ValueError("Unexpected panel")
    policy = json.loads((RECEIPTS / "window-splits-qualification.json").read_bytes())["policy"]
    for panel, case, a, b in scenarios(m, v):
        base = predict_wide(a, b, predict(a, b, policy)["votes2"])["relative"]
        gold = {(i, j) for i, (r, _) in enumerate(a) for j, (s, _) in enumerate(b) if r & s}
        yield panel, case, gold, base, features(a, b), [len(t) for _, t in a], [len(t) for _, t in b]


CONFIRM = "287599c46b182a1e3bf3e42d9ca937ef0ab671a430e9d9e48a4d07948fadb4ea"
PRIOR = "17d0b6889d70dfc7bbd5132391b55ae4b09cfccccdbb232eaf000a342b55bac2"
SECOND = "b18c599dde75b52a9c8640a6aad0e82ab8a821994f55d1c6efdd67ff4329ab67"
PLATO = "62e5ca92327e24e6ee96e9af50bb70b4357d691b7ef2755d552a610821a03646"


def summarize(rows):
    from semantic_mass_support import recover
    totals, changes = {}, {}
    for panel, case, gold, base, views, x, y in rows:
        result = recover(base, views, x, y)
        initial = recover(base, views, x, y, guarded=False)
        left = Counter(i for i, _ in gold)
        right = Counter(j for _, j in gold)
        many = {(i, j) for i, j in gold if max(left[i], right[j]) > 1}
        row = compare(gold, base, result)
        row.update(cases=1, initialWrong=len((initial-base)-gold), initialGain=len((initial-base)&gold), priorCorrect=len(base & gold), manyGold=len(many),
                   manyBefore=len(base & many), manyAfter=len(result & many))
        group = panel
        if panel in NATURAL and case != "original":
            group += {"reverse": "Reverse", "drop": "Omission",
                      "other": "ContextOmission"}[case.split("-")[0]]
        totals.setdefault(group, Counter()).update(row)
        if result != base:
            changes[panel + "/" + case] = dict(
                added=sorted(result-base), wrong=sorted((result-base)-gold),
                lost=sorted((base-result) & gold))
    return dict(totals=totals, changes=changes)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for key in ("relative", "wide", "previous"):
        parser.add_argument(key, type=Path)
    args = parser.parse_args()
    runs = {"relative": (args.relative, EXPECTED), "wide": (args.wide, WIDE),
            "wideConfirmation": (args.wide / "confirmation", CONFIRM),
            "previous": (args.previous, PRIOR),
            "previousConfirmation": (args.previous / "confirmation", SECOND),
            "natural": (args.previous / "natural", PLATO)}
    print(json.dumps({key: summarize(replay(d, sha)) for key, (d, sha) in runs.items()},
                     sort_keys=True, indent=2))


if __name__ == "__main__":
    main()
