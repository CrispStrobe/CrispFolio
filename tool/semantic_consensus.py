"""Add links supported by both global paths and local window evidence."""
import numpy as np
from semantic_overlap import support


def centered(pair):
    x, y = [np.vstack(side).astype(float) for side in pair]
    sim = x @ y.T
    return sim - sim.mean(0) - sim.mean(1)[:, None] + sim.mean()


def margin(sim, rows, cols):
    """Mean deficit to best window matches in the better direction."""
    block = sim[rows, cols]
    return max((block.max(0)-sim[:, cols].max(0)).mean(),
               (block.max(1)-sim[rows].max(1)).mean())


def recover_consensus(prior, small, base, path, prob, large, post):
    result = set(prior)
    common = path & large
    anchors = {e for e in common if min(prob[e], post[e]) >= .8}
    coverage = len(anchors) / max(prob.shape)
    if coverage < .3 or not common - prior:
        return result
    distances = [support(*pair)[0] for pair in (small, base)]
    if None in distances:
        return result
    distance = sum(distances) / 2
    fine, coarse = centered(small), centered(base)
    bounds = [np.cumsum([0] + list(map(len, side))) for side in small]
    for i, j in common - prior:
        if min(prob[i,j], post[i,j]) < .6:
            continue
        rows, cols = [slice(v[k], v[k+1]) for v,k in zip(bounds, (i,j))]
        block = coarse[rows, cols]
        if (distance <= .14 and coverage >= .5 and min(prob[i,j], post[i,j]) >= .7
                and block.mean() >= .004):
            result.add((i,j))
            continue
        deficit = margin(coarse, rows, cols)
        if (distance <= .2 and coverage >= .5 and deficit >= -.002
                and margin(fine, rows, cols) >= -.001):
            result.add((i,j))
            continue
        if not (any(a<i and b<j for a,b in anchors)
                and any(a>i and b>j for a,b in anchors)):
            continue
        # A split can cover only part of its parent. Require near-best matches
        # averaged over all windows in at least one direction.
        if fine[rows,cols].mean() >= 0 and deficit >= -.001:
            result.add((i,j))
    return result
