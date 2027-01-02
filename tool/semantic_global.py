"""Global offline alignment. All inputs are unlabeled features."""
from collections import defaultdict
from math import exp, log, log1p
import numpy as np


def logadd(a, b):
    if b > a:
        a, b = b, a
    return a if b == -np.inf else a + log1p(exp(b-a))


def lattice(sim, x, y, *, width=10, opening=1.5, extension=.25, swap=2.5):
    """Semi-Markov DAG. Return MAP edges, edge marginals and exclusion margins."""
    n, m = sim.shape
    if (n != len(x) or m != len(y) or width < 1 or not np.isfinite(sim).all()
            or any(t <= 0 for t in list(x)+list(y))):
        raise ValueError("Invalid dimensions")
    start = (0, 0, 0)
    end = (n+1, m+1, 0)
    forward = {start: 0.}
    best = {start: 0.}
    back = {}
    arcs = []
    xx = np.cumsum([0]+list(x))/max(1, sum(x))
    yy = np.cumsum([0]+list(y))/max(1, sum(y))
    for i in range(n+1):
        for j in range(m+1):
            moves = []
            if i == n and j == m:
                moves.append((end, (), 0.))
            if i < n:
                moves.append(((i+1, j, 1), (), -opening))
            if j < m:
                moves.append(((i, j+1, 2), (), -opening))
            if i < n and j < m:
                for di, dj in ((1, 0), (0, 1)):
                    edges, total = [], 0.
                    for k in range(width):
                        u, v = i+k*di, j+k*dj
                        if u >= n or v >= m:
                            break
                        edges.append((u, v))
                        total += float(sim[u, v])
                        if k or di:
                            ratio = (xx[u+1]-xx[i])/(yy[v+1]-yy[j])
                            cost = .85*abs(log(ratio)) + .7*k
                            moves.append(((u+1, v+1, 0), tuple(edges), total-cost))
                if i+1 < n and j+1 < m and swap is not None:
                    moves.append(((i+2, j+2, 0), ((i, j+1), (i+1, j)),
                                  float(sim[i, j+1]+sim[i+1, j])-swap))
            for state in range(3):
                src = i, j, state
                if src not in best:
                    continue
                for dst, edges, value in moves:
                    weight = -extension if state and dst[2] == state else value
                    arcs.append((src, dst, edges, weight))
                    forward[dst] = logadd(forward.get(dst, -np.inf), forward[src]+weight)
                    if best[src]+weight > best.get(dst, -np.inf):
                        best[dst] = best[src]+weight
                        back[dst] = src, edges
    path, node = set(), end
    while node != start:
        node, edges = back[node]
        path.update(edges)
    reverse, suffix = {end: 0.}, {end: 0.}
    posterior = np.zeros_like(sim, dtype=float)
    # Every complete path consumes a given row in exactly one transition.
    # An alternative excluding (i,j) must consume i without that edge.
    wanted = defaultdict(set)
    for edge in path:
        wanted[edge[0]].add(edge)
    rival = defaultdict(lambda: -np.inf)
    for src, dst, edges, weight in reversed(arcs):
        reverse[src] = logadd(reverse.get(src, -np.inf), reverse[dst]+weight)
        suffix[src] = max(suffix.get(src, -np.inf), suffix[dst]+weight)
        if dst == end:
            continue
        prob = exp(forward[src]+weight+reverse[dst]-forward[end])
        for edge in edges:
            posterior[edge] += prob
        for row in range(src[0], dst[0]):
            for edge in wanted[row]:
                if edge not in edges:
                    rival[edge] = max(rival[edge], best[src]+weight+suffix[dst])
    return path, posterior, {e: best[end]-rival[e] for e in path}


def affinity(views, x, y):
    """Blend locally scaled window MaxSim, reciprocal evidence and position."""
    def centers(z):
        return (np.cumsum(z)-np.asarray(z)/2)/sum(z)
    distance = abs(centers(x)[:, None]-centers(y)[None, :])
    result = -1.6 - np.minimum(3., distance*8)
    for matrix, votes in views:
        row = np.argsort(np.argsort(-matrix, axis=1), axis=1)
        col = np.argsort(np.argsort(-matrix, axis=0), axis=0)
        result += .55/(row+1) + .55/(col+1)
        for edge, count in votes.items():
            result[edge] += .55*min(2, count)
    return result


def extend(prior, path, posterior, margins):
    """Add bracketed MAP decisions only. Never force coverage."""
    stable = {e for e in prior & path if posterior[e] > .8}
    result = set(prior)
    if len(stable) < 4:
        return result
    for i, j in path-prior:
        if posterior[i, j] < .95 or margins[i, j] < 2:
            continue
        if (any(k < i and l < j for k, l in stable) and
                any(k > i and l > j for k, l in stable)):
            result.add((i, j))
    return result
