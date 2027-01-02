"""Label-free parent corroboration for offline semantic split proposals.

Only immutable, globally reciprocal baseline anchors supply evidence.
Candidate-document identities denote pool boundaries, not alignment references.
"""
from collections import Counter, defaultdict
from math import ceil


def monotone_count(edges):
    """Longest chain strictly increasing in both coordinates, including ties."""
    lengths = []
    ordered = sorted(set(edges))
    for k, (i, j) in enumerate(ordered):
        lengths.append(1 + max((lengths[t] for t, (a, b) in enumerate(ordered[:k])
                                if a < i and b < j), default=0))
    return max(lengths, default=0)


def parent_support(baseline, anchors, source_parents, target_parents):
    """Frozen CES parent threshold, adapted to strict E5 reciprocal anchors."""
    source_counts, target_counts = Counter(source_parents), Counter(target_parents)
    groups = defaultdict(set)
    for i, j in set(baseline) & set(anchors):
        if not (0 <= i < len(source_parents) and 0 <= j < len(target_parents)):
            raise ValueError("Invalid anchor")
        groups[source_parents[i], target_parents[j]].add((i, j))
    result = {}
    for a, n in source_counts.items():
        for b, m in target_counts.items():
            support = monotone_count(groups[a, b])
            required = max(3, ceil(.02 * min(n, m)))
            result[a, b] = dict(anchors=support, required=required,
                                passed=support >= required)
    return result


def gate(baseline, proposals, anchors, source_parents, target_parents):
    """Keep immutable baseline; veto entire connected extensions across parents.

    Candidate components include the baseline links incident on new proposals.
    No candidate edge, after acceptance or otherwise, can increase support.
    """
    base = set(baseline)
    candidates = base | set(proposals)
    support = parent_support(base, anchors, source_parents, target_parents)
    by_source, by_target = defaultdict(set), defaultdict(set)
    for i, j in candidates:
        if not (0 <= i < len(source_parents) and 0 <= j < len(target_parents)):
            raise ValueError("Invalid proposal")
        by_source[i].add((i, j))
        by_target[j].add((i, j))
    result = set(base)
    unseen = set(candidates)
    while unseen:
        pending = [min(unseen)]
        component = set()
        while pending:
            edge = pending.pop()
            if edge in component:
                continue
            component.add(edge)
            i, j = edge
            pending.extend((by_source[i] | by_target[j]) - component)
        unseen -= component
        parents = {(source_parents[i], target_parents[j]) for i, j in component}
        if len(parents) == 1 and support[next(iter(parents))]["passed"]:
            result.update(component)
    return result, support
