"""Experimental length-aware split support with a separate unit-level anchor gate.

Scores and boundaries only. Sublinear vote requirements are a heuristic,
not binomial probabilities (adjacent windows are correlated). No positions,
gold identifiers, or length ratios between languages enter scoring.
"""
import math
import numpy as np
from semantic_split_support import candidate_features
from benchmark_tatoeba_retrieval import csls


def support_required(windows, scale, footprint=0.):
    if windows<1 or not math.isfinite(scale) or scale<=0 or not math.isfinite(footprint) or not 0<=footprint<1:
        raise ValueError("Invalid evidence requirement")
    return min(windows,max(1,math.ceil(scale*math.sqrt(windows)),math.floor(windows*footprint)+1))


def eligible_blocks(features, policy, shape):
    floor=policy["rawFloor"]; margin=policy["outsideMargin"]; scale=policy["voteScale"]
    distinct=policy["minDistinct"]
    correction=policy["footprintCorrection"]
    if not isinstance(correction,bool) or len(shape)!=2 or min(shape)<2:raise ValueError("Invalid footprint policy")
    if not (0<=floor<=1 and math.isfinite(margin) and margin>=0 and math.isfinite(scale) and scale>0 and distinct in (1,2)):
        raise ValueError("Invalid length-support policy")
    eligible=[]
    for edges,aa,bb,ao,bo,fr,fg,fo,rr,rg,ro in features:
        f=(fr>=floor)&(fg>margin)&(fo>=0)
        r=(rr>=floor)&(rg>margin)&(ro>=0)
        # A larger group gets more chances to attract a best window. Optionally
        # require more votes than its fraction of the opposite window pool.
        # This is a census correction, not a significance test.
        fp=len(bo)/shape[1] if correction else 0.
        rp=len(ao)/shape[0] if correction else 0.
        if any(f[ao==i].sum()<support_required(int((ao==i).sum()),scale,fp) for i in aa):continue
        if any(r[bo==j].sum()<support_required(int((bo==j).sum()),scale,rp) for j in bb):continue
        # The target member must receive support from distinct source
        # windows, and vice versa. A vote cannot support two split members.
        if not all((f&(ao==i)&(fo==j)).sum()>=min(distinct,int((ao==i).sum())) and
                   (r&(bo==j)&(ro==i)).sum()>=min(distinct,int((bo==j).sum()))
                   for i,j in edges):
            continue
        eligible.append(edges)
    return eligible


def nonconflicting_extension(baseline, eligible):
    maximal=[e for e in eligible if not any(e<x for x in eligible)]
    endpoints=[({i for i,j in e},{j for i,j in e}) for e in maximal]
    result=set(baseline)
    for k,e in enumerate(maximal):
        a,b=endpoints[k]
        if not any(k!=l and (a&c or b&d) for l,(c,d) in enumerate(endpoints)):
            result.update(e)
    return result


def build_evidence(raw, source, target, *, routing=None):
    raw=np.asarray(raw,dtype=np.float64)
    base,features,anchors=candidate_features(raw,source,target,include_anchors=True,routing=routing)
    # This aggregate evidence is a separate scale of the *same* embedding
    # model; it is not an independent neural model or statistical test.
    balanced=np.array([[(raw[np.ix_(a,b)].max(axis=1).mean()+
                         raw[np.ix_(a,b)].max(axis=0).mean())/2 for b in target] for a in source])
    scaled=csls(balanced)
    if min(scaled.shape)<2:
        return base,features,anchors,{},min(scaled.shape),raw.shape
    margins={}
    for i,j in base:
        margins[i,j]=min(scaled[i,j]-np.delete(scaled[i,:],j).max(),
                         scaled[i,j]-np.delete(scaled[:,j],i).max())
    return base,features,anchors,margins,min(scaled.shape),raw.shape


def proposal(evidence, policy):
    base,features,anchors,margins,size,shape=evidence
    out=nonconflicting_extension(base,eligible_blocks(features,policy,shape))
    supported={next(iter(e)) for e in eligible_blocks(anchors,policy,shape)}
    return out,[(e,margins[e]) for e in supported],size


def apply_gate(base, expanded, anchors, size, gate):
    if not base<=expanded:raise ValueError("Extension must preserve baseline")
    if size<1 or gate["minimumAnchors"]<1 or not 0<=gate["minimumFraction"]<=1 or not math.isfinite(gate["unitMargin"]) or gate["unitMargin"]<0:
        raise ValueError("Invalid anchor gate")
    n=sum(bool(v>gate["unitMargin"]) for _,v in anchors)
    passed=n>=gate["minimumAnchors"] and n/size>=gate["minimumFraction"]
    return (expanded if passed else set(base)),n,passed
