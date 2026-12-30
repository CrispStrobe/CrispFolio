"""Conservative post-filter for displaced and unrelated excerpts."""
from collections import Counter
import numpy as np


def support(left, right):
    """Return displacement and the owner of each unique reciprocal window pair."""
    def pack(side):
        return np.vstack(side).astype(float), np.repeat(np.arange(len(side)), list(map(len, side)))

    x, a = pack(left)
    y, b = pack(right)
    sim = x @ y.T
    centered = sim - sim.mean(0) - sim.mean(1)[:, None]
    row = centered == centered.max(1, keepdims=True)
    col = centered == centered.max(0, keepdims=True)
    i, j = np.where(row & col & (row.sum(1, keepdims=True) == 1)
                    & (col.sum(0, keepdims=True) == 1))
    if not len(i):
        return None, {}
    distance = np.mean(abs((i+.5)/len(a) - (j+.5)/len(b)))
    return float(distance), {(k, l): (int(a[k]), int(b[l])) for k, l in zip(i, j)}


def gate(prior, small, base, path, prob, large, post):
    """Require aligned windows across two models. Abstain on ambiguous evidence."""
    if not prior:
        return set()
    for x, y in zip(small, base, strict=True):
        if list(map(len, x)) != list(map(len, y)):
            raise ValueError("Both models must use identical window boundaries")
    a, left = support(*small)
    b, right = support(*base)
    if a is None or b is None:
        return set(prior)
    distance = (a+b)/2
    votes = Counter(left.values()) + Counter(right.values())
    shared = Counter(left[k] for k in left.keys() & right.keys())
    anchors = prior & path & large
    result = set(prior)
    for edge in prior:
        count = votes[edge]
        confidence = max(prob[edge], post[edge])
        if ((distance > .15 and count <= 1 and confidence < .01)
                or (distance > .20 and count == 0 and confidence < .5)):
            result.remove(edge)
    # Require identical window indices in both runs, not just passage counts.
    for edge, count in shared.items():
        interior = all(0 < i < len(side)-1 for i, side in zip(edge, small))
        if count >= 3 or (count == 2 and interior and len(anchors) >= 4
                          and min(prob[edge], post[edge]) > .7):
            result.add(edge)
    return result
