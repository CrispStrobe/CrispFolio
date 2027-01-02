"""Research-only pair-centred context evidence for work comparability.

Subtract each excerpt's own mean embedding, then normalize residuals.
This reduces shared language/topic background without external candidate
rosters. Both raw and residual use strict reciprocal competition. Parent
coverage prevents overlapping windows from multiplying independent votes.
"""
from dataclasses import dataclass
from itertools import product
import math
import numpy as np

from semantic_excerpt_comparability import anchor_evidence, balanced_unit_scores
from semantic_multiscale_comparability import evidence as multiscale, apply as old_apply

FROZEN_MULTISCALE=dict(fineRawFloor=.72,fineMargin=.01,minimumFineGroups=2,
    minimumFineFraction=.5,minimumCoarseAnchors=2,legacyRequiresFine=False)


def residuals(vectors, groups=None):
    x=np.asarray(vectors,dtype=np.float64)
    if x.ndim!=2 or not x.size or not np.isfinite(x).all():
        raise ValueError("Invalid embeddings")
    if groups is None:
        mean=x.mean(axis=0)
    else:
        if not groups or any(not len(g) for g in groups) or sorted(i for g in groups for i in g)!=list(range(len(x))):
            raise ValueError("Groups must partition embeddings")
        # Give each coarse parent equal influence, not each overlapping window.
        mean=np.stack([x[g].mean(axis=0) for g in groups]).mean(axis=0)
    c=x-mean
    n=np.linalg.norm(c,axis=1)
    # A degenerate window is not positive residual evidence.
    return np.divide(c,n[:,None],out=np.zeros_like(c),where=n[:,None]>1e-10)


@dataclass(frozen=True)
class Evidence:
    source_size:int
    target_size:int
    raw_anchors:int
    prior_passed:bool
    coarse:tuple
    fine:tuple
    # (source parent, target parent, least score, least margin)
    corroborated:tuple


def evidence(a,b,source,target,*,max_cells=2_000_000):
    a,b=np.asarray(a,dtype=np.float64),np.asarray(b,dtype=np.float64)
    if a.ndim!=2 or b.ndim!=2 or a.shape[1]!=b.shape[1]:
        raise ValueError("Incompatible embeddings")
    if max_cells<0 or a.shape[0]*b.shape[0]>max_cells:
        raise ValueError("Offline dense matrix budget exceeded")
    raw=a@b.T
    original=multiscale(raw,source,target)
    prior=old_apply(original,FROZEN_MULTISCALE)
    if min(original.source_size,original.target_size)<2:
        return Evidence(original.source_size,original.target_size,0,False,(),(),())
    centered=residuals(a,source)@residuals(b,target).T
    coarse=anchor_evidence(balanced_unit_scores(centered,source,target)).anchors
    ar={i:g for g,group in enumerate(source) for i in group}
    br={i:g for g,group in enumerate(target) for i in group}
    fine=tuple((ar[i],br[j],s,g) for i,j,s,g in anchor_evidence(centered).anchors)
    lookup={(i,j):(s,g) for i,j,s,g in coarse}
    corroborated=tuple((i,j,min(s,lookup[i,j][0]),min(g,lookup[i,j][1]))
        for i,j,s,g in fine if (i,j) in lookup)
    return Evidence(original.source_size,original.target_size,prior["coarseAnchors"],
                    prior["passed"],coarse,fine,corroborated)


def coverage(ev,kind,floor,margin):
    if kind not in ("coarse","fine","corroborated") or not (math.isfinite(floor) and 0<floor<=1 and math.isfinite(margin) and margin>=0):
        raise ValueError("Invalid residual evidence criterion")
    accepted={(i,j) for i,j,s,g in getattr(ev,kind) if s>=floor and g>margin}
    a,b=len({i for i,j in accepted}),len({j for i,j in accepted})
    return min(a,b),min(a/ev.source_size,b/ev.target_size),len(accepted)


def policies():
    return [dict(kind=k,residualFloor=f,margin=m,minimumGroups=n,
                 minimumFraction=r,minimumRawAnchors=c,combine=comb)
            for k,f,m,n,r,c,comb in product(
                ("coarse","fine","corroborated"),(.05,.1,.15,.2,.3),
                (0.,.01,.025,.05),(2,3),(.2,.3333333333333333,.5),
                (0,1,2),("replace","rescue"))]


def apply(ev,p,*,cached=None):
    k,f,m,n,r,c,comb=(p[x] for x in ("kind","residualFloor","margin",
        "minimumGroups","minimumFraction","minimumRawAnchors","combine"))
    if not (type(n) is int and n>=2 and 0<r<=1 and type(c) is int and c>=0
            and comb in ("replace","rescue")):
        raise ValueError("Invalid centred gate")
    groups,fraction,pairs=coverage(ev,k,f,m) if cached is None else cached
    positive=groups>=n and fraction>=r and ev.raw_anchors>=c
    passed=min(ev.source_size,ev.target_size)>=2 and (
        positive or (comb=="rescue" and ev.prior_passed))
    return dict(passed=passed,priorPassed=ev.prior_passed,
                rawAnchors=ev.raw_anchors,residualGroups=groups,
                residualFraction=fraction,residualPairs=pairs,
                rescued=passed and not ev.prior_passed,
                vetoedPrior=ev.prior_passed and not passed)
