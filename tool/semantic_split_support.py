"""Offline baseline-preserving, size-aware window support for 1:1/1:2/2:1.

Only candidate windows, unit boundaries and current reciprocal edges are read.
Reference IDs do not enter retrieval. All accepted blocks require directional
coverage of every member and distinct evidence for every constituent edge.
"""
from itertools import product
import numpy as np
from benchmark_tatoeba_retrieval import csls, mutual


def _validate_partition(units, n):
    flat=[i for unit in units for i in unit]
    if not units or any(not u for u in units) or sorted(flat)!=list(range(n)):
        raise ValueError("Units must partition the supplied window pool")


def _groups(n):
    return [(i,) for i in range(n)]+[(i,i+1) for i in range(n-1)]


def candidate_features(raw, source, target, *, include_anchors=False, routing=None):
    """Return baseline and label-free candidate evidence, for reuse across grid.

    Inputs partition the matrix rows/columns; grouping is contiguous only in
    the current supplied order. Candidate generation is offline, quadratic
    in unit pairs and not a production-memory implementation. Optional routing
    scores change window competition only; raw evidence and baseline are unchanged.
    """
    raw=np.asarray(raw,dtype=np.float64)
    if raw.ndim!=2 or min(raw.shape)<2 or not np.isfinite(raw).all():
        raise ValueError("Invalid similarity matrix")
    _validate_partition(source,raw.shape[0]);_validate_partition(target,raw.shape[1])
    balanced=np.array([[(raw[np.ix_(a,b)].max(axis=1).mean()+
                         raw[np.ix_(a,b)].max(axis=0).mean())/2 for b in target] for a in source])
    baseline=mutual(csls(balanced))
    scaled=csls(raw) if routing is None else np.asarray(routing,dtype=np.float64)
    if scaled.shape!=raw.shape or not np.isfinite(scaled).all():
        raise ValueError("Invalid window routing matrix")
    # Outside competition is computed at window granularity, only in the
    # actual candidate pool. No position, length-ratio, or reference shortcut.
    src_owner=np.empty(raw.shape[0],dtype=int)
    tgt_owner=np.empty(raw.shape[1],dtype=int)
    for i,us in enumerate(source):src_owner[us]=i
    for j,us in enumerate(target):tgt_owner[us]=j
    def direction(values, raw_values, ins, outs, outside, owners):
        inside=values[np.ix_(ins,outs)]
        # A tie for best inside is allowed only if both tied windows belong
        # to the same constituent unit; otherwise no distinct-member vote.
        best=inside.max(axis=1)
        tied=inside==best[:,None]
        selected=inside.argmax(axis=1)
        chosen=np.asarray(outs)[selected]
        target_owners=owners[chosen]
        distinct=((~tied)|(owners[np.asarray(outs)][None,:]==target_owners[:,None])).all(axis=1)
        margin=best-values[np.ix_(ins,outside)].max(axis=1)
        return raw_values[ins,chosen],margin,np.where(distinct,target_owners,-1)

    rows=[]
    anchors=[]
    for aa,bb in product(_groups(len(source)),_groups(len(target))):
        if len(aa)==len(bb)==2: continue
        edges=frozenset(product(aa,bb))
        # Never change an existing accepted baseline edge or attach a unit
        # already linked outside this candidate block.
        is_anchor = len(aa)==len(bb)==1 and edges <= baseline
        if is_anchor and not include_anchors:
            continue
        if not is_anchor and (not edges-baseline or any((i in aa or j in bb) and (i,j) not in edges for i,j in baseline)):
            continue
        ai=[i for u in aa for i in source[u]]; bj=[j for u in bb for j in target[u]]
        ao=[i for i in range(raw.shape[0]) if src_owner[i] not in aa]
        bo=[j for j in range(raw.shape[1]) if tgt_owner[j] not in bb]
        if not ao or not bo: continue
        fr,fg,fo=direction(scaled,raw,ai,bj,bo,tgt_owner)
        rr,rg,ro=direction(scaled.T,raw.T,bj,ai,ao,src_owner)
        record=(edges,aa,bb,src_owner[ai],tgt_owner[bj],fr,fg,fo,rr,rg,ro)
        (anchors if is_anchor else rows).append(record)
    return (baseline,rows,anchors) if include_anchors else (baseline,rows)


def extend(baseline, candidates, policy):
    floor,margin,coverage=(policy[k] for k in ("rawFloor","outsideMargin","memberCoverage"))
    if not (0<=floor<=1 and margin>=0 and 0<coverage<=1):
        raise ValueError("Invalid policy")
    eligible=[]
    for edges,aa,bb,ao,bo,fr,fg,fo,rr,rg,ro in candidates:
        f=(fr>=floor)&(fg>margin)&(fo>=0)
        r=(rr>=floor)&(rg>margin)&(ro>=0)
        if any(f[ao==i].mean()<coverage for i in aa) or any(r[bo==j].mean()<coverage for j in bb):
            continue
        if not all(np.any(f&(ao==i)&(fo==j)) and np.any(r&(bo==j)&(ro==i)) for i,j in edges):
            continue
        eligible.append(edges)
    # Supersets with evidence for every constituent edge may replace a
    # smaller proposal; conflicting maximal blocks abstain, never force a
    # greedy winner. No block can claim the same unit twice.
    maximal=[e for e in eligible if not any(e<x for x in eligible)]
    endpoints=[({i for i,j in e},{j for i,j in e}) for e in maximal]
    result=set(baseline)
    for k,e in enumerate(maximal):
        a,b=endpoints[k]
        if not any(k!=l and (a&c or b&d) for l,(c,d) in enumerate(endpoints)):
            result.update(e)
    return result

def guarded_extension(baseline, candidates, anchors, policy, gate, source_units, target_units):
    """Require independent high-support baseline anchors across the panel.

    The gate never removes baseline edges. It inhibits new proposals when
    document-level evidence is too sparse, including disjoint pools.
    It cannot prove overlap and is not a calibrated probability.
    """
    minimum=gate["minimumAnchors"]
    fraction=gate["minimumAnchorFraction"]
    if minimum<1 or not 0<=fraction<=1 or min(source_units,target_units)<1:
        raise ValueError("Invalid overlap gate")
    supported=len(extend(set(),anchors,policy))
    passed=supported>=minimum and supported/min(source_units,target_units)>=fraction
    return (extend(baseline,candidates,policy) if passed else set(baseline),supported,passed)
