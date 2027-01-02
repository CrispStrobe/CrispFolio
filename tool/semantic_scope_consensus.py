"""Conservative consensus additions with explicit verified parent scope.

The scope-aware parent gate remains reject-only. Additions are a separate
experiment; no candidate supplies anchors for another candidate. Neither
model independence nor correctness is inferred from parent metadata.
"""
from collections import Counter

from semantic_parent_global import scope_reject


def scope_global_consensus(hybrid, recovered, accepted, ap, bp, complete_ordered_pairs=()):
    """Preserve hybrid edges unless the scoped parent veto rejects them.

    Global consensus is additive, not a substitute for the hybrid. For
    unverified scope only the ordinary global consensus is used.
    """
    return scope_reject(set(hybrid) | set(recovered), accepted, ap, bp, complete_ordered_pairs)


def add_consensus(prior, local_claims, global_claims, anchors, ap, bp,
                  complete_ordered_pairs=(), corroborated_pairs=(),
                  require_global=True):
    """Fixed local MAP anchors and optional whole-pool agreement.

    Parent support must come from both encoders for *additions*, while
    original edges use the more permissive either-encoder retention rule.
    Anchors are prior links supported by both local paths (marginal >= .8).
    Abstain for missing scope, fewer than two anchors, crossings or conflicts.
    """
    eligible=set(complete_ordered_pairs)&set(corroborated_pairs)
    original=set(prior)
    claims=set()
    for i,j in set(local_claims)-original:
        if require_global and (i,j) not in global_claims:continue
        parent=ap[i],bp[j]
        if parent not in eligible:continue
        fixed={e for e in set(anchors.get(parent,()))&original
               if (ap[e[0]],bp[e[1]])==parent}
        if len(fixed)<2 or any((i-k)*(j-l)<0 for k,l in fixed):continue
        claims.add((i,j))
    a,b=Counter(i for i,j in claims),Counter(j for i,j in claims)
    return original|{e for e in claims if a[e[0]]==b[e[1]]==1}
