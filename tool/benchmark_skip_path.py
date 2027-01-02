"""Audit per-case changes against revised intervals on historical and astronomy panels."""
import argparse
from collections import Counter
import json
from pathlib import Path

from benchmark_interval_transfer import (
    CONFIRM, EXPECTED, PLATO, PRIOR, SECOND, WIDE, astronomy, compare, guarded,
    recover, replay,
)
from semantic_skip_path import predict_skip


def summarize(rows, detailed=False):
    totals, changes = {}, {}
    for panel, case, gold, relative, views, x, y in rows:
        mass = recover(relative, views, x, y)
        prior = guarded(relative, mass, views, x, y)
        result = predict_skip(relative, prior, views, x, y)
        left = Counter(i for i, _ in gold)
        right = Counter(j for _, j in gold)
        many = {(i, j) for i, j in gold if left[i] > 1 or right[j] > 1}
        row = compare(gold, prior, result)
        row.update(cases=1, priorCorrect=len(prior & gold), priorWrong=len(prior-gold),
                   removedWrong=len(prior-result-gold), manyGold=len(many),
                   manyBefore=len(prior & many), manyAfter=len(result & many),
                   newWrongVsRelative=len(result-relative-gold),
                   priorNewWrongVsRelative=len(prior-relative-gold))
        group = panel + "/" + case.split("-")[0] if detailed else panel
        totals.setdefault(group, Counter()).update(row)
        if prior != result:
            changes[panel+"/"+case] = dict(added=sorted(result-prior),
                                             removed=sorted(prior-result),
                                             newWrong=sorted(result-prior-gold),
                                             lost=sorted((prior-result) & gold))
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
    results = {name: summarize(replay(d, sha)) for name, (d, sha) in runs.items()}
    for key in ("astronomy", "paired", "swapped"):
        rows = astronomy(args.fresh, paired=key == "paired", child_swaps=key == "swapped")
        results[key] = summarize(rows, True)
    print(json.dumps(results, sort_keys=True, separators=(",", ":")))


if __name__ == "__main__":
    main()
