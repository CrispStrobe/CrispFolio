"""Offline recovery using normalized window intervals and semantic winners."""
import numpy as np


def intervals(lengths):
    ends = np.cumsum([0] + lengths) / sum(lengths)
    return list(zip(ends, ends[1:]))


def unique(row, j):
    return np.count_nonzero(row >= row[j]) == 1


def recover(base, views, x, y, *, guarded=True):
    density = 3 if guarded else 2
    result = set(base)
    for flip in (False, True):
        a, b = (y, x) if flip else (x, y)
        if len(a) <= len(b) or len(b) < 3:
            continue
        def edge(i, j):
            return (j, i) if flip else (i, j)
        anchors = {(j, i) if flip else (i, j) for i, j in base}
        left, right = intervals(a), intervals(b)
        aligned = {l for k,l in anchors if min(left[k][1],right[l][1]) > max(left[k][0],right[l][0])}
        if len(aligned) * 3 < 2 * len(b):
            continue
        scores = [m.T if flip else m for m, _ in views]
        for i, (start, end) in enumerate(left):
            j = int(scores[0][i].argmax())
            if any(k == i for k, _ in anchors):
                continue
            lo, hi = right[j]
            overlap = (min(end, hi) - max(start, lo)) / (end - start)
            if overlap < .95 or hi-lo < 1.4*(end-start):
                continue
            support = sum(sum(m[i] >= m[i,j]) == 1 for m in scores)
            votes = sum(v[edge(i,j)] > 0 for _, v in views)
            same = any(l == j and abs(k-i) <= 2 for k,l in anchors)
            bracket = any(k<i and l<j for k,l in anchors) and any(k>i and l>j for k,l in anchors)
            dense = len(a) >= density * len(b)
            if guarded and not dense and len(b) < 5:
                continue
            if not dense and (not same or b[j] < 1.5*np.median(b)):
                continue
            if (same or bracket) and votes >= 2 and support >= 2:
                result.add(edge(i,j))
            elif same and support == 3 and dense:
                result.add(edge(i,j))
    # Fill single holes only when both sides agree on the parent.
    for flip in (False, True):
        scores = [m.T if flip else m for m, _ in views]
        n, m = scores[0].shape
        if m < 3 or n < density * m:
            continue
        fixed = {(j,i) if flip else (i,j) for i,j in result}
        for i,j in fixed:
            if (i+2,j) in fixed and not any(k == i+1 for k,_ in fixed):
                if sum(unique(s[i+1], j) for s in scores) >= 2:
                    result.add((j,i+1) if flip else (i+1,j))
    # Isolated one-to-one holes bounded by two consistent edges.
    for i,j in sorted(base):
        if guarded and (len(x) != len(y) and min(len(x), len(y)) < 5):
            continue
        if (i+2,j+2) not in base or any(k==i+1 or l==j+1 for k,l in result):
            continue
        if sum(unique(m[i+1], j+1) or unique(m[:,j+1], i+1) for m,_ in views)>=2:
            result.add((i+1,j+1))
    return result
