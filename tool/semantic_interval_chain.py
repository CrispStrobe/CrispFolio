"""Experimental interval completion. Do not enable in the reader."""
import numpy as np
from semantic_mass_support import intervals


def complete(base, views, x, y):
    out = set(base)
    for flip in (False, True):
        a, b = (y, x) if flip else (x, y)
        if len(a) < len(b) or len(b) < 3:
            continue

        def edge(i, j):
            return (j, i) if flip else (i, j)

        anchors = {edge(i, j) for i, j in base}
        left, right = intervals(a), intervals(b)
        scores = [m.T if flip else m for m, _ in views]
        chain = {(i, j) for i, j in anchors
                 if min(left[i][1], right[j][1]) > max(left[i][0], right[j][0])}
        if len({j for _, j in chain}) < 3:
            continue
        for i, (start, end) in enumerate(left):
            if any(k == i for k, _ in anchors):
                continue
            j = int(np.searchsorted([r for _, r in right], (start + end)/2))
            lo, hi = right[j]
            cover = (min(end, hi) - max(start, lo)) / (end - start)
            if cover < .75:
                continue
            ranks = [np.count_nonzero(m[i] >= m[i, j]) for m in scores]
            votes = sum(v[edge(i, j)] > 0 for _, v in views)
            before = [(k, l) for k, l in chain if k < i]
            after = [(k, l) for k, l in chain if k > i]
            prev = max(before, default=(-1, -1))
            nxt = min(after, default=(len(a), len(b)))
            if not prev[1] <= j <= nxt[1]:
                continue
            if len(a) >= 3*len(b):
                if prev[1] == j == nxt[1] and (votes or min(ranks) == 1):
                    out.add(edge(i, j))
                strong = ranks.count(1) == 3 or (scores[1][i, j] > 0 and scores[2][i, j] > 0)
                if cover >= .95 and strong and j in (prev[1], nxt[1]) and min(ranks) == 1:
                    out.add(edge(i, j))
            elif j in (prev[1], nxt[1]):
                if len(b) < 5 or len(a) - len(b) > 2:
                    continue
                group = [k for k, l in anchors if l == j]
                if not group or max(group + [i]) - min(group + [i]) > 2:
                    continue
                if min(ranks) == 1 and b[j] >= 1.5*np.median(b):
                    out.add(edge(i, j))
            elif prev[0]-prev[1] == i-j == nxt[0]-nxt[1] and before and after:
                if (min(ranks) == 1 or votes) and len(b) >= 5 and not any(l == j for _, l in anchors):
                    out.add(edge(i, j))
    return out


def guarded(relative, mass, views, x, y):
    """Reject detached extensions and admit coherent runs with reciprocal support."""
    trusted = set(mass)
    for flip in (False, True):
        a, b = (y, x) if flip else (x, y)
        if len(a) < 2*len(b) or len(b) < 3:
            continue

        def edge(i, j):
            return (j, i) if flip else (i, j)

        for i, j in (edge(*t) for t in mass-relative):
            group = [k for k in range(len(a)) if edge(k, j) in relative]
            nearby = any(abs(i-k) <= 2 and l != j for k, l in (edge(*t) for t in relative))
            if group and nearby and min(abs(i-k) for k in group) > 2:
                trusted.discard(edge(i, j))
    result = complete(trusted, views, x, y) - (mass - trusted)
    for flip in (False, True):
        a, b = (y, x) if flip else (x, y)
        if len(a) < 2*len(b) or len(b) < 5:
            continue

        def edge(i, j):
            return (j, i) if flip else (i, j)

        left, right = intervals(a), intervals(b)
        scores = [m.T if flip else m for m, _ in views]
        for j, (lo, hi) in enumerate(right):
            strong = set()
            for i, (start, end) in enumerate(left):
                if min(end, hi) <= max(start, lo):
                    continue
                votes = sum(v[edge(i, j)] > 0 for _, v in views)
                if votes and all(np.count_nonzero(m[i] >= m[i, j]) == 1 for m in scores):
                    strong.add(i)
            for i in strong:
                if i-1 in strong or i+1 in strong or edge(i-1, j) in trusted or edge(i+1, j) in trusted:
                    result.add(edge(i, j))
    return result
