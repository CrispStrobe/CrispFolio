"""Small-panel grid fit for affine gaps. Keep the candidate separate from reader rules."""
from collections import Counter
import json
from pathlib import Path
import sys
from benchmark_global import EXPECTED, replay, astronomy, compare, affinity, lattice


def fit(rows):
    # Penalize wrong edges more heavily than misses, including negative pairs.
    totals = {}
    for _, _, gold, _, views, x, y in rows:
        scores = affinity(views, x, y)
        for opening in (.5, 1.5, 3.):
            for extension in (0., .25, .5):
                path = lattice(scores, x, y, opening=opening, extension=extension)[0]
                totals.setdefault((opening,extension), Counter()).update(
                    correct=len(gold & path), wrong=len(path-gold))
    selected = max(totals, key=lambda k: totals[k]["correct"]-3*totals[k]["wrong"])
    return selected, {str(k):v for k,v in totals.items()}


def evaluate(rows, chosen):
    result = Counter()
    for _, _, gold, _, views, x, y in rows:
        matrix = affinity(views, x, y)
        prior = lattice(matrix, x, y)[0]
        trial = lattice(matrix, x, y, opening=chosen[0], extension=chosen[1])[0]
        result.update(compare(gold, prior, trial))
    return result


if __name__ == "__main__":
    selected, grid = fit(replay(Path(sys.argv[1]), EXPECTED))
    print(json.dumps(dict(selected=selected, grid=grid,
                          astronomy=evaluate(astronomy(Path(sys.argv[2])), selected)), indent=2))
