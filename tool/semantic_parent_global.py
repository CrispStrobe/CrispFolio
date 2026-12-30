"""Conservative parent-conditioned global decoder, offline only.

Opaque parent keys define pools, not matches. Labels never enter this module.
The two E5 models share training lineage; agreement is corroboration, not an
independent statistical test. All new proposals use fixed old links.
"""
from collections import Counter
import numpy as np
from semantic_parent_evidence import accept_parents
from benchmark_e5_parent_challenge import FROZEN_PARENT


def parent_policy(small, base, rule):
    a=accept_parents(small,FROZEN_PARENT)
    b=accept_parents(base,FROZEN_PARENT)
    if rule=='small':return a
    if rule=='base':return b
    if rule=='either':return a|b
    if rule=='both':return a&b
    raise ValueError('Unknown parent rule')


def edge_evidence(edge, paths, views, raw, anchors):
    """Fixed parent-local evidence, no reference or label-based refinement."""
    i,j=edge
    (s,sp,sm),(b,bp,bm)=paths
    common=s&b
    rivals=[(k,l) for k,l in common if (k,l)!=edge and (k==i or l==j)]
    rival=max((min(sp[e],bp[e]) for e in rivals),default=0.)
    stable={e for e in anchors&common if min(sp[e],bp[e])>=.8}
    bracket=any(k<i and l<j for k,l in stable) and any(k>i and l>j for k,l in stable)
    crossing=any((i-k)*(j-l)<0 for k,l in anchors)
    win=[];votes=[]
    for family in views:
        win.append(max(sum(np.count_nonzero(m[i]>=m[edge])==1 for m,_ in family),
                       sum(np.count_nonzero(m[:,j]>=m[edge])==1 for m,_ in family)))
        votes.append(sum(v[edge]>0 for _,v in family))
    return dict(pSmall=float(sp[edge]),pBase=float(bp[edge]),inSmall=edge in s,inBase=edge in b,
                marginSmall=float(sm.get(edge,0.)),marginBase=float(bm.get(edge,0.)),
                rival=float(rival),minWins=min(win),maxWins=max(win),minVotes=min(votes),maxVotes=max(votes),
                raw=float(min(r[edge] for r in raw)),stable=len(stable),bracket=bracket,crossing=crossing)


def veto(edges, evidence, policy):
    """Delete only decisions unsupported by both paths, with a shared rival."""
    if policy is None:return set(edges)
    posterior, rival, max_votes, max_wins=policy
    return {e for e in edges if e not in evidence or not (
        not evidence[e]['inSmall'] and not evidence[e]['inBase'] and
        max(evidence[e]['pSmall'],evidence[e]['pBase'])<=posterior and
        evidence[e]['rival']>=rival and evidence[e]['maxVotes']<=max_votes and
        evidence[e]['maxWins']<=max_wins)}


def recover(edges, claims, policy):
    """Add only unambiguous, bracketed dual-path claims; never bootstrap."""
    if policy is None:return set(edges)
    post,margin,raw,wins,votes=policy
    proposed={e for e,f in claims.items() if e not in edges and
              f['inSmall'] and f['inBase'] and min(f['pSmall'],f['pBase'])>=post and
              min(f['marginSmall'],f['marginBase'])>=margin and f['raw']>=raw and
              f['minWins']>=wins and f['minVotes']>=votes and f['stable']>=4 and
              f['bracket'] and not f['crossing']}
    a,b=Counter(i for i,j in proposed),Counter(j for i,j in proposed)
    return set(edges)|{e for e in proposed if a[e[0]]==b[e[1]]==1}


def scope_reject(prior, accepted, ap, bp, complete_ordered_pairs=()):
    """Veto only complete, in-order parent comparisons verified by caller.

    Unknown, partial, displaced or reordered scope supplies no permission to
    delete a link. Eligibility is metadata, not inferred from similarity or
    reference truth. The default is therefore a no-op, never rematching.
    """
    eligible=set(complete_ordered_pairs)
    return {(i,j) for i,j in prior
            if (ap[i],bp[j]) not in eligible or (ap[i],bp[j]) in accepted}
