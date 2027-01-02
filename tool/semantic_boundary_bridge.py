"""Experimental, order-aware three-edge boundary bridge (never a 2x2 clique).

Only embeddings, ordered unit boundaries, and reciprocal anchors are used.
A bridge adds at most one off-diagonal edge and, if needed, a missing
diagonal inside an exact closed 1:1 gap. Never remove an accepted edge.
"""
import numpy as np
from benchmark_tatoeba_retrieval import csls


def boundary_vectors(units):
    """First and last window of each unit, independently of reference IDs."""
    return np.stack([u[k] for u in units for k in (0,-1)])


def bridge_features(raw, source, target, base, margins, boundary_raw):
    raw=np.asarray(raw,dtype=float);boundary_raw=np.asarray(boundary_raw,dtype=float)
    if boundary_raw.shape!=(2*len(source),2*len(target)) or not np.isfinite(boundary_raw).all():
        raise ValueError("Invalid boundary matrix")
    if min(len(source),len(target))<2:return []
    window=csls(raw);edge=csls(boundary_raw);result=[]
    ordered=sorted(base)
    # Work with consecutive diagonal units; either both reciprocal anchors,
    # or one missing diagonal between two direct flanking reciprocal anchors.
    for i in range(len(source)-1):
        for j in range(len(target)-1):
            diag={(i,j),(i+1,j+1)}
            anchors=diag&base
            if len(anchors)==2:flanks=anchors
            elif len(anchors)==1:
                missing=next(iter(diag-anchors));x,y=missing
                flanks={(x-1,y-1),(x+1,y+1)}
                if not flanks<=base:continue
            else:continue
            # Any crossing or endpoint claimed by a different reciprocal
            # anchor makes the local order assumption untrustworthy.
            if any((x in (i,i+1) or y in (j,j+1)) and (x,y) not in diag
                   or (x<i and y>=j) or (x>i+1 and y<=j+1) for x,y in ordered):
                continue
            anchor_margin=min(margins.get(a,-1.) for a in flanks)
            for forward in (True,False):
                # Later source head -> earlier target tail (or its transpose).
                x,y=(i+1,j) if forward else (i,j+1)
                u,v=(2*x,2*y+1) if forward else (2*x+1,2*y)
                own_u=2*(i if forward else i+1)+(1 if forward else 0)
                own_v=2*(j+1 if forward else j)+(0 if forward else 1)
                pair=edge[u,v]
                local=min(pair-edge[u,own_v],pair-edge[own_u,v])
                loss=max(edge[u,:].max()-pair,edge[:,v].max()-pair)
                # The opposite direction is a separate hypothesis; a
                # diagonal cannot be replaced by its unsupported opposite.
                opp_u,opp_v=(2*i+1,2*(j+1)) if forward else (2*(i+1),2*j+1)
                opposite=pair-edge[opp_u,opp_v]
                # If one diagonal is missing, verify remaining interior
                # evidence after trimming the boundary that joins the cross edge.
                gap_margin=float("inf")
                for a,b in diag-base:
                    ss=source[a];tt=target[b]
                    if a==x:ss=ss[1:] if forward else ss[:-1]
                    if b==y:tt=tt[:-1] if forward else tt[1:]
                    if not ss or not tt:gap_margin=-1.;break
                    q=window[np.ix_(ss,tt)]
                    src_flank=[z for t in (a-1,a+1) if 0<=t<len(source) for z in source[t]]
                    tgt_flank=[z for t in (b-1,b+1) if 0<=t<len(target) for z in target[t]]
                    if not src_flank or not tgt_flank:gap_margin=-1.;break
                    gap_margin=min(float((q.max(1)-window[np.ix_(ss,tgt_flank)].max(1)).mean()),
                                   float((q.max(0)-window[np.ix_(src_flank,tt)].max(0)).mean()))
                result.append((frozenset(diag|{(x,y)}),dict(anchorMargin=anchor_margin,
                    boundaryMargin=float(local),globalLoss=float(loss),oppositeMargin=float(opposite),
                    rawCosine=float(boundary_raw[u,v]),gapMargin=gap_margin,closedGap=len(anchors)==1)))
    return result


def extend_bridges(base,previous,features,policy):
    if not base<=previous:raise ValueError("Missing reciprocal baseline")
    eligible=[]
    for edges,f in features:
        if (policy.get("closedGapOnly",False) and not f["closedGap"] or
            f["anchorMargin"]<=policy["anchorMargin"] or
            f["boundaryMargin"]<=policy["boundaryMargin"] or
            f["globalLoss"]>policy["globalLoss"] or
            f["oppositeMargin"]<=policy.get("oppositeMargin",0.) or
            f["rawCosine"]<policy["rawCosine"] or
            f["gapMargin"]<=policy["gapMargin"]):continue
        left={x for x,y in edges};right={y for x,y in edges}
        if any((x in left or y in right) and (x,y) not in edges for x,y in previous):continue
        if edges<=previous:continue
        eligible.append((edges,left,right))
    # If two hypotheses touch the same endpoint, abstain on both.
    out=set(previous)
    for k,(edges,left,right) in enumerate(eligible):
        if not any(k!=l and (left&other_left or right&other_right)
                   for l,(_,other_left,other_right) in enumerate(eligible)):
            out.update(edges)
    return out
