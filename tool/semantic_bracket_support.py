"""Offline recovery of contiguous, complementary spans in closed anchor gaps.

Order is an explicit additional signal, not a reference identifier. Never
force a match merely because the gap cardinalities fit. No new links across
unbracketed ends, crossed anchors, or already occupied endpoints.
"""
from itertools import product
import numpy as np
from benchmark_tatoeba_retrieval import csls


def bracket_features(raw, source, target, baseline, margins):
    """Produce label-free features for exact 1:2 or 2:1 interior gaps."""
    raw=np.asarray(raw,dtype=float)
    scaled=csls(raw)
    ordered=sorted(baseline)
    result=[]
    for (i,j),(k,l) in zip(ordered,ordered[1:]):
        if (k-i,l-j) not in ((2,3),(3,2)):
            continue
        aa=tuple(range(i+1,k));bb=tuple(range(j+1,l))
        # A nonadjacent baseline edge can cross this local gap. Reject
        # rather than treating a crossed/warped section as monotone.
        if any((x<=i and y>j) or (x>=k and y<l) or
               (x in aa or y in bb) for x,y in ordered):
            continue
        # Orient as 1:2, then require *both* target constituents.
        if len(aa)==1:
            values,cos,one,two,flank1,flank2=scaled,raw,source[aa[0]], [target[x] for x in bb],source[i]+source[k],target[j]+target[l]
        else:
            values,cos,one,two,flank1,flank2=scaled.T,raw.T,target[bb[0]],[source[x] for x in aa],target[j]+target[l],source[i]+source[k]
        other=two[0]+two[1]
        scores=values[np.ix_(one,other)]
        single=[values[np.ix_(one,m)] for m in two]
        # Distinct, strict wins; tied windows do not vote.
        wins=[float((single[t].max(1)>single[1-t].max(1)).mean()) for t in (0,1)]
        gain=float(scores.max(1).mean()-max(s.max(1).mean() for s in single))
        forward=float((scores.max(1)-values[np.ix_(one,flank2)].max(1)).mean())
        reverse=min(float((s.max(0)-values[np.ix_(flank1,m)].max(0)).mean()) for s,m in zip(single,two))
        global_loss=max(float((values[:,m].max(0)-s.max(0)).mean()) for s,m in zip(single,two))
        raw_floor=min(float(cos[np.ix_(one,m)].max(0).mean()) for m in two)
        result.append((frozenset(product(aa,bb)),dict(anchorMargin=min(margins[i,j],margins[k,l]),
            voteFraction=min(wins),unionGain=gain,flankMargin=min(forward,reverse),
            globalLoss=global_loss,rawMean=raw_floor)))
    return result


def extend_brackets(base, previous, features, policy):
    """Extend previous accepted links, retaining all of them."""
    if not base<=previous:raise ValueError("Previous extension lost baseline")
    result=set(previous)
    for edges,f in features:
        if (f["anchorMargin"] <= policy["anchorMargin"] or
            f["voteFraction"] < policy["voteFraction"] or
            f["unionGain"] <= policy["unionGain"] or
            f["flankMargin"] <= policy["flankMargin"] or
            f["globalLoss"] > policy["globalLoss"] or
            f["rawMean"] < policy["rawMean"]):
            continue
        left={i for i,j in edges};right={j for i,j in edges}
        if any((i in left or j in right) and (i,j) not in edges for i,j in result):
            continue
        result.update(edges)
    return result
