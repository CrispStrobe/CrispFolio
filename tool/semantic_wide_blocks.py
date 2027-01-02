"""Add complete 3:1 / 1:3 hypotheses only with distinct reciprocal window evidence."""
from collections import Counter
import numpy as np

from benchmark_parallel_robustness import balanced, normalized
from benchmark_tatoeba_retrieval import csls, mutual
from benchmark_window_chain import whiten
from benchmark_paragraph_splits import pack


def view(matrix, ax, by, raw):
    # Reciprocal winners cannot reuse a parent window for different children.
    left = {u: i for i, group in enumerate(ax) for u in group}
    right = {u: j for j, group in enumerate(by) for u in group}
    votes = Counter((left[i], right[j]) for i, j in mutual(csls(matrix)) if raw[i, j] >= .70)
    return csls(balanced(matrix, ax, by)), votes


def features(a, b):
    x, ax = pack(a)
    y, by = pack(b)
    raw = x @ y.T
    center = normalized(x - x.mean(0)) @ normalized(y - y.mean(0)).T
    u, v = whiten(x, y)
    return [view(m, ax, by, raw) for m in (center, u @ v.T, raw)]


def candidates(views, base, *, corroborate=True, minimum=1, anchored=True):
    """The child must uniquely prefer the parent over all remaining units."""
    result = set()
    for reverse in (False, True):
        scores = [m.T if reverse else m for m, _ in views]
        n, m = scores[0].shape
        if n < 3 or m < 2:
            continue
        winners = {}
        for i in range(n):
            j = int(scores[0][i].argmax())
            edge = (j, i) if reverse else (i, j)
            support = [sum(mat[i] >= mat[i, j]) == 1 and votes[edge] >= minimum
                       for mat, (_, votes) in zip(scores, views)]
            if support[0] and (not corroborate or any(support[1:])):
                winners[i] = (j, edge)
        for start in range(n - 2):
            members = [winners.get(k) for k in range(start, start + 3)]
            if None in members or len({p for p, _ in members}) != 1:
                continue
            block = frozenset(edge for _, edge in members)
            if block - base and (not anchored or block & base):
                result.add(block)
    return result


def extend(base, blocks):
    """Abstain on overlapping new hypotheses. Preserve all prior links."""
    result = set(base)
    for block in blocks:
        if not any(other != block and any(i == k or j == l for i, j in block for k, l in other)
                   for other in blocks):
            result.update(block)
    return result


def comparable(block, a, b):
    """Compare the total window counts of the triple and the single parent."""
    left = sum(len(a[i][1]) for i in {i for i, _ in block})
    right = sum(len(b[j][1]) for j in {j for _, j in block})
    return 2 * min(left, right) >= max(left, right)


def long_parent(block, a, b):
    """Compare the singleton to its own witness, robust to translation expansion."""
    left, right = {i for i, _ in block}, {j for _, j in block}
    group, side = (left, a) if len(left) == 1 else (right, b)
    parent = next(iter(group))
    rest = [len(v) for i, (_, v) in enumerate(side) if i != parent]
    return bool(rest) and len(side[parent][1]) >= 1.5 * np.median(rest)


def predict_wide(a, b, base):
    views = features(a, b)
    variants = dict(center=dict(corroborate=False), corroborated={}, two=dict(minimum=2),
                    unanchored=dict(anchored=False))
    blocks = {name: candidates(views, base, **kw) for name, kw in variants.items()}
    # A weaker block must be bracketed by reciprocal matches on both sides.
    flanks = mutual(views[0][0])
    bracketed = set()
    for block in blocks["unanchored"]:
        first, last = min(block), max(block)
        if ((first[0] - 1, first[1] - 1) in flanks and
                (last[0] + 1, last[1] + 1) in flanks):
            bracketed.add(block)
    blocks["bracketed"] = blocks["two"] | bracketed
    # Second round. No inference-time access to references, lengths in windows only.
    for name, strict in (("length", True), ("lengthCenter", False)):
        extra = blocks["unanchored"] if strict else candidates(
            views, base, corroborate=False, anchored=False)
        blocks[name] = blocks["bracketed"] | {g for g in extra if comparable(g, a, b)}
    # Exploratory replay only, defined after observing both test rosters.
    blocks["relative"] = blocks["bracketed"] | {
        g for g in blocks["lengthCenter"] if long_parent(g, a, b)}
    return dict(baseline=base, **{name: extend(base, group) for name, group in blocks.items()})
