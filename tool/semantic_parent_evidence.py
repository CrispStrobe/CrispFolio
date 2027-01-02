"""Order-aware document evidence and conservative local expansion (offline).

All features use E5, not an independent neural model. The ordered-null statistic
conditions on observed strict reciprocal edges, then compares their LIS with
permuted target order. It is not a calibrated probability of parallelism.
"""
from bisect import bisect_left
from functools import lru_cache
from itertools import permutations
from collections import defaultdict
import numpy as np

from benchmark_parallel_robustness import balanced, normalized
from benchmark_paragraph_splits import pack
from benchmark_tatoeba_retrieval import mutual, csls


def lis(values):
    tails=[]
    for value in values:
        i=bisect_left(tails,value)
        if i==len(tails):tails.append(value)
        else:tails[i]=value
    return len(tails)


@lru_cache(maxsize=256)
def null_lengths(n):
    if n<=6:
        return np.array([lis(p) for p in permutations(range(n))])
    rng=np.random.default_rng(91823+n)
    return np.array([lis(rng.permutation(n)) for _ in range(512)])


def order_evidence(edges, n, m):
    # Strict reciprocal input means each coordinate occurs at most once.
    edges=sorted(edges)
    if len({i for i,j in edges})!=len(edges) or len({j for i,j in edges})!=len(edges):
        raise ValueError('Nonreciprocal anchors')
    if not edges:return (0.,0.,1.,0)
    k=lis([j for i,j in edges]); null=null_lengths(len(edges))
    coverage=k/min(n,m)
    lift=(k-float(null.mean()))/max(1.,min(n,m)-float(null.mean()))
    # Exact for <=6, conservative plus-one Monte Carlo estimate otherwise.
    probability=float((null>=k).mean()) if len(edges)<=6 else (1+int((null>=k).sum()))/(1+len(null))
    return coverage,lift,probability,k


def pair_features(a,b):
    x,ax=pack(a);y,by=pack(b)
    raw=x@y.T
    unit=balanced(raw,ax,by)
    center=normalized(x-x.mean(0))@normalized(y-y.mean(0)).T
    centered=balanced(center,ax,by)
    u=order_evidence(mutual(unit),*unit.shape)
    c=order_evidence(mutual(csls(centered)),*unit.shape)
    w=order_evidence(mutual(csls(raw)),*raw.shape)
    wc=order_evidence(mutual(csls(center)),*raw.shape)
    def symmax(mat):return float((mat.max(0).mean()+mat.max(1).mean())/2)
    doc=float(normalized(x.mean(0,keepdims=True))[0]@normalized(y.mean(0,keepdims=True))[0])
    return dict(raw=symmax(unit),windowRaw=symmax(raw),doc=doc,
                unitCoverage=u[0],unitLift=u[1],unitNull=u[2],unitAnchors=u[3],
                centeredCoverage=c[0],centeredLift=c[1],centeredNull=c[2],centeredAnchors=c[3],
                windowCoverage=w[0],windowLift=w[1],windowNull=w[2],windowAnchors=w[3],
                centeredWindowCoverage=wc[0],centeredWindowLift=wc[1],centeredWindowNull=wc[2],
                centeredWindowAnchors=wc[3])


def parent_features(a,b,source_parents,target_parents):
    parents_a=defaultdict(list);parents_b=defaultdict(list)
    for i,p in enumerate(source_parents):parents_a[p].append(i)
    for j,q in enumerate(target_parents):parents_b[q].append(j)
    return {(p,q):pair_features([a[i] for i in ii],[b[j] for j in jj])
            for p,ii in parents_a.items() for q,jj in parents_b.items()}


def accept_parents(features,policy):
    """Reject-only, using local order and raw-semantic evidence plus rivals.

    Parent names are opaque keys, never scored. A missing rival supplies no
    evidence; an unsupported single parent must pass the absolute gate too.
    """
    floor,coverage,probability,contrast=policy
    result=set()
    for (p,q),f in features.items():
        ordered=(min(f['unitNull'],f['windowNull'],f['centeredWindowNull'])<=probability and
                 max(f['unitCoverage'],f['windowCoverage'],f['centeredWindowCoverage'])>=coverage)
        if f['raw']<floor or not ordered:continue
        # Compare absolute evidence only with other candidate parents of
        # the same query. Never use document names or known correspondence.
        rivals=[g['raw'] for (r,s),g in features.items() if r==p and s!=q]
        if rivals and f['raw']+contrast<max(rivals):continue
        result.add((p,q))
    return result


def reject_edges(edges,accepted,ap,bp):
    return {(i,j) for i,j in edges if (ap[i],bp[j]) in accepted}


def accept_dual_windows(features, prior):
    """Frozen after first challenge: both ordered window views must support.

    This is a veto of accepted pairs, not another ranking. The two views
    share E5; their agreement is not statistical independence.
    """
    return {e for e in prior if max(features[e]['windowNull'],
                                    features[e]['centeredWindowNull']) <= .05
            and min(features[e]['windowCoverage'],
                    features[e]['centeredWindowCoverage']) >= .10}
