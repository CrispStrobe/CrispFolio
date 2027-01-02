"""Offline child-to-parent max margins with explicit gaps."""
import numpy as np

from semantic_mass_support import intervals


def margins(scores):
    """Best path using each link minus best path excluding it.

    A row may be skipped for zero or take one column. Columns may repeat
    or be skipped, but never decrease. Scores are relative to abstention.
    """
    n, m = scores.shape
    if not n or not m:
        return np.empty_like(scores, dtype=float)

    def prefixes(matrix):
        table = np.zeros((n + 1, m))
        for i, row in enumerate(matrix):
            take = np.maximum.accumulate(table[i] + row)
            table[i + 1] = np.maximum(table[i], take)
        return table[:-1]

    left = prefixes(scores)
    right = prefixes(scores[::-1, ::-1])[::-1, ::-1]
    take = left + scores + right
    skip = (left + right).max(axis=1)
    other = take.copy()
    best = take.argmax(axis=1)
    other[np.arange(n), best] = -np.inf
    rival = np.broadcast_to(np.maximum(skip, take.max(axis=1))[:, None], take.shape).copy()
    rival[np.arange(n), best] = np.maximum(skip, other.max(axis=1))
    return take - rival


def evidence(relative, views, x, y):
    flip = len(x) < len(y)
    a, b = (y, x) if flip else (x, y)
    left, right = intervals(a), intervals(b)
    scores = [m.T if flip else m for m, _ in views]
    overlap = np.array([[max(0, min(end, hi) - max(start, lo))/(end-start)
                         for lo, hi in right] for start, end in left])
    wins = sum((s == s.max(axis=1, keepdims=True)) &
               ((s == s.max(axis=1, keepdims=True)).sum(axis=1, keepdims=True) == 1)
               for s in scores)
    votes = np.zeros_like(overlap)
    anchors = np.zeros_like(overlap)
    for i, j in np.ndindex(votes.shape):
        edge = (j, i) if flip else (i, j)
        votes[i, j] = sum(v[edge] > 0 for _, v in views)
        anchors[i, j] = edge in relative
    score = 2*overlap + wins + votes + 3*anchors - 3.5
    return tuple(s.T if flip else s for s in (margins(score), overlap, wins, votes))


def align(relative, revised, views, x, y):
    out = set(revised)
    short, long = sorted((len(x), len(y)))
    if short < 3 or (short < 5 and long < 3*short):
        return out
    margin, overlap, wins, votes = evidence(relative, views, x, y)
    flip = len(x) < len(y)
    dense = max(len(x),len(y)) >= 2*min(len(x),len(y))
    fixed = {(j,i) if flip else (i,j) for i,j in relative}
    oriented = {(j,i) if flip else (i,j) for i,j in revised}
    supported = {j for i,j in fixed if overlap[(j,i) if flip else (i,j)] > 0}
    if len(supported) < 3 or not dense:
        return out
    for u, v in np.ndindex(margin.shape):
        e = (u, v)
        i,j = (v,u) if flip else e
        same = [abs(k-i) for k,l in fixed if l==j]
        near = min(same, default=np.inf)
        supported_edge = votes[e] >= 2 or (votes[e] == 1 and overlap[e] >= .95)
        if margin[e] >= 1.5 and wins[e] == 3 and supported_edge and near <= 3:
            out.add(e)
        if e not in relative and e in out:
            adjacent = any((k,j) in oriented for k in (i-1,i+1))
            competing = any(abs(k-i) <= 2 and l != j for k, l in fixed)
            if same and near > 3 and not adjacent and (margin[e] < 0 or competing):
                out.discard(e)
            if margin[e] < 0 and not same and votes[e] < 2:
                out.discard(e)
            if votes[e] == 1 and overlap[e] < .95:
                out.discard(e)
    return out


def sparse(relative, revised, views, x, y):
    out = set(revised)
    if min(len(x), len(y)) < 5 or max(len(x), len(y)) > 1.4*min(len(x), len(y)):
        return out
    margin, overlap, wins, votes = evidence(relative, views, x, y)
    flip = len(x) < len(y)
    anchors = {(j,i) if flip else (i,j) for i,j in relative if overlap[i,j] > 0}
    if len(anchors) < 3:
        return out
    parents = x if flip else y
    occupied = {u if flip else v for u, v in relative}
    minimum = 2*np.median(parents)
    for e in zip(*np.where(margin >= .5)):
        i,j = e[::-1] if flip else e
        if wins[e] < 2 or votes[e] < 1 or overlap[e] < .6:
            continue
        if j in occupied and parents[j] < minimum:
            continue
        if any(k == i or (i-k)*(j-l) < 0 for k,l in anchors):
            continue
        out.add(tuple(map(int,e)))
    return out


def predict_skip(relative, revised, views, x, y):
    if max(len(x), len(y)) >= 2 * min(len(x), len(y)):
        return align(relative, revised, views, x, y)
    return sparse(relative, revised, views, x, y)
