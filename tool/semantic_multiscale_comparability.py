"""Experimental, order-free multiscale identity evidence.

Coarse reciprocal anchors are complemented by fine-window matches distributed
over DISTINCT parent units on both sides. A repeated/hub group is one vote,
regardless of its number of windows. No positional or reference supervision.
"""
from dataclasses import dataclass
from itertools import product
import math

import numpy as np

from semantic_excerpt_comparability import anchor_evidence, balanced_unit_scores

LEGACY = dict(rawFloor=0., margin=.005, minimumAnchors=3, minimumFraction=.1)


@dataclass(frozen=True)
class MultiscaleEvidence:
    source_size: int
    target_size: int
    coarse: tuple
    # parent source, parent target, raw similarity, strict two-sided CSLS margin
    fine: tuple


def evidence(raw, source, target):
    raw = np.asarray(raw, dtype=np.float64)
    coarse = anchor_evidence(balanced_unit_scores(raw, source, target))
    if min(coarse.source_size,coarse.target_size)<2:
        return MultiscaleEvidence(coarse.source_size,coarse.target_size,(),())
    fine = anchor_evidence(raw)
    a = {i:g for g, group in enumerate(source) for i in group}
    b = {i:g for g, group in enumerate(target) for i in group}
    return MultiscaleEvidence(coarse.source_size, coarse.target_size,
        coarse.anchors, tuple((a[i], b[j], score, gap) for i,j,score,gap in fine.anchors))


def fine_support(ev, floor, margin):
    links = {(i,j) for i,j,raw,gap in ev.fine if raw >= floor and gap > margin}
    sa, sb = len({i for i,j in links}), len({j for i,j in links})
    # Require coverage on BOTH sides, not only the smaller pool.
    return min(sa,sb), min(sa/ev.source_size, sb/ev.target_size), len(links)


def policies():
    # Entire grid fixed before scoring qualification. Both legacy and rescue
    # may require fine corroboration; legacy alone remains a comparison.
    return [dict(fineRawFloor=f, fineMargin=m, minimumFineGroups=g,
                 minimumFineFraction=r, minimumCoarseAnchors=c,
                 legacyRequiresFine=check)
            for f,m,g,r,c,check in product(
                (.72,.76,.80,.84,.88), (0.,.005,.01,.02), (2,3,4),
                (.15,.25,.375,.5), (1,2), (False,True))]


def apply(ev, policy, *, precomputed=None):
    f,m,g,r,c,check = (policy[k] for k in (
        "fineRawFloor","fineMargin","minimumFineGroups","minimumFineFraction",
        "minimumCoarseAnchors","legacyRequiresFine"))
    if not (math.isfinite(f) and 0<=f<=1 and math.isfinite(m) and m>=0
            and type(g) is int and g>=2 and 0<r<=1
            and type(c) is int and c>=1 and type(check) is bool):
        raise ValueError("Invalid multiscale policy")
    coarse = sum(raw >= LEGACY["rawFloor"] and gap > LEGACY["margin"]
                 for _,_,raw,gap in ev.coarse)
    legacy = coarse >= LEGACY["minimumAnchors"] and coarse/min(ev.source_size,ev.target_size)>=LEGACY["minimumFraction"]
    count,fraction,pairs = precomputed if precomputed is not None else fine_support(ev,f,m)
    supported = count>=g and fraction>=r
    rescue = coarse>=c and supported
    passed = min(ev.source_size,ev.target_size)>=2 and ((legacy and (supported or not check)) or rescue)
    return dict(passed=passed, legacyPassed=legacy, coarseAnchors=coarse,
                fineGroups=count, fineFraction=fraction, finePairs=pairs,
                rescueAccepted=passed and not legacy)
