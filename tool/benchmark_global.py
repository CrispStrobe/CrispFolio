"""Global path, guarded additions, and exact regression accounting."""
import argparse
from collections import Counter
import json
from pathlib import Path

from benchmark_skip_path import (CONFIRM, EXPECTED, PLATO, PRIOR, SECOND, WIDE,
                                 astronomy, compare, guarded, predict_skip, recover, replay)
from semantic_global import affinity, extend, lattice


def decode(rows):
    for panel, case, gold, relative, views, x, y in rows:
        prior = guarded(relative, recover(relative, views, x, y), views, x, y)
        skip = predict_skip(relative, prior, views, x, y)
        yield panel, case, gold, skip, views, x, y, *lattice(affinity(views, x, y), x, y)


def summarize(rows):
    totals, changes = {}, {}
    for panel, case, gold, skip, views, x, y, path, prob, margins in rows:
        final = extend(skip, path, prob, margins)
        left = Counter(i for i, _ in gold)
        right = Counter(j for _, j in gold)
        many = {(i, j) for i, j in gold if left[i] > 1 or right[j] > 1}
        for name, result in (("skip", skip), ("global", path), ("guarded", final)):
            row = compare(gold, skip, result)
            row.update(cases=1, manyGold=len(many), manyCorrect=len(many & result))
            totals.setdefault(name, Counter()).update(row)
        if final != skip:
            changes[panel+"/"+case] = dict(added=sorted(final-skip), wrong=sorted(final-skip-gold))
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
    results = {name: summarize(decode(replay(d, sha))) for name, (d, sha) in runs.items()}
    for key in ("astronomy", "paired", "swapped"):
        rows = astronomy(args.fresh, paired=key == "paired", child_swaps=key == "swapped")
        results[key] = summarize(decode(rows))
    print(json.dumps(results, sort_keys=True, indent=2))


if __name__ == "__main__":
    main()
