"""Recover missed links from the union of two global paths."""
import numpy as np
from semantic_consensus import centered, margin
from semantic_overlap import support


def rescue(prior, small, base, path, prob, large, post):
    result = set(prior)
    common = path & large
    candidates = (path | large) - prior
    if min(prob.shape) < 2 or not common or not candidates:
        return result
    anchors = {e for e in common if min(prob[e], post[e]) >= .8}
    coverage = len(anchors) / max(prob.shape)
    agreement = len(common) / len(path | large)
    first, small_votes = support(*small)
    second, votes = support(*base)
    if first is None or second is None:
        return result
    distance = (first + second) / 2
    fine, coarse = centered(small), centered(base)
    bounds = [np.cumsum([0] + list(map(len, side))) for side in small]
    for i, j in candidates:
        if min(prob[i,j], post[i,j]) < .2:
            continue
        rows, cols = [slice(v[k], v[k+1]) for v,k in zip(bounds, (i,j))]
        block = coarse[rows, cols]
        deficit = margin(coarse, rows, cols)
        count = sum(owner == (i,j) for owner in votes.values())
        bracket = min(sum(a<i and b<j for a,b in anchors),
                      sum(a>i and b>j for a,b in anchors))
        if not bracket and (min(prob[i,j], post[i,j]) < .6 or (i,j) not in small_votes.values()):
            continue
        free = all(a != i and b != j for a,b in prior)
        # Compare against frozen anchors so that additions cannot cascade.
        dense = coverage >= .5 and len(anchors) >= min(prob.shape)
        if ((dense and count and deficit >= 0)
                or (coverage >= .3 and bracket >= 2 and deficit >= -.001
                    and fine[rows, cols].max() >= .02)
                or (distance <= .16 and agreement >= .6 and count >= 2
                    and (i,j) in small_votes.values() and block.max() >= .03)
                or (bracket and free and block.mean() >= .006)):
            result.add((i,j))
    return result
