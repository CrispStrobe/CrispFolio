"""Conservative interior proposals for a long paragraph spanning short units."""
from collections import defaultdict
from semantic_overlap import support


def span_fill(first, second):
    """Return reciprocal baseline and strictly bracketed extra proposals."""
    for x,y in zip(first, second, strict=True):
        if list(map(len,x)) != list(map(len,y)):
            raise ValueError("Window boundaries differ")
    d, a = support(*first)
    e, b = support(*second)
    anchors = set(a.values()) & set(b.values())
    n, m = map(len, first)
    if (min(n,m) < 2 or max(n,m) < 3*min(n,m) or d is None or e is None
            or d > .10 or e > .25):
        return anchors, set()
    flip = n > m
    def orient(i,j):
        return (j,i) if flip else (i,j)
    groups = defaultdict(list)
    for edge in anchors:
        parent, child = orient(*edge)
        groups[parent].append(child)
    if len(groups) < 2:
        return anchors, set()
    extra = set()
    end = -1
    for parent, children in sorted(groups.items()):
        lo, hi = min(children), max(children)
        if lo <= end:
            return anchors, set()
        end = hi
        for child in range(lo+1, hi):
            extra.add(orient(parent, child))
    return anchors, extra - anchors
