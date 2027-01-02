"""Bounded, omission-aware *unqualified* paragraph-length alignment baseline.

No learned parameters, language embeddings, or semantic claims. Inputs are
positive word counts; rows contain one-based inclusive paragraph ranges.
"""
from bisect import bisect_left
import math

MOVES=((1,1),(1,2),(2,1),(1,3),(3,1),(2,2),(1,0),(0,1))


def length_path(source,target,band=64):
    if not source or not target or any(x<0 for x in (*source,*target)):
        return {'status':'abstain-empty-or-invalid','rows':[]}
    # Empty paragraphs are retained explicitly as zero-length positions.
    a,b=[0],[0]
    for x in source:a.append(a[-1]+x)
    for x in target:b.append(b[-1]+x)
    n,m=len(source),len(target)
    if not a[-1] or not b[-1] or max(n,m)>20000 or max(n,m)/min(n,m)>6:
        return {'status':'abstain-size-or-ratio','rows':[]}
    # Fixed scale compares both normalized word masses; zero mass does not
    # force a match. Cumulative mass only limits the search, not correctness.
    scale=(a[-1]+b[-1])/2
    a=[x/a[-1]*scale for x in a];b=[x/b[-1]*scale for x in b]
    scores={(0,0):0.0};prev={}
    width=max(8,min(96,band)); max_states=2_000_000
    for i in range(n+1):
        center=bisect_left(b,a[i]);lo=max(0,center-width);hi=min(m,center+width)
        if i==0:lo=0
        if i==n:hi=m
        for j in range(lo,hi+1):
            if i==0 and j==0:continue
            best=None
            for di,dj in MOVES:
                x,y=i-di,j-dj
                if x<0 or y<0 or (x,y) not in scores:continue
                la,lb=a[i]-a[x],b[j]-b[y]
                if di and dj:
                    if not la or not lb:continue
                    # Scale-invariant normalized mass mismatch plus a merge penalty.
                    cost=abs(la-lb)/max(la+lb,1)+.10*(di+dj-2)
                else:
                    # Allow omissions and unmatched openings; do not make a
                    # large section free to disappear or assign it a fake link.
                    cost=.65+.35*min(1,(la+lb)/(scale/max(n,m)))
                    if not la and not lb:cost=.02
                candidate=scores[(x,y)]+cost
                if best is None or candidate<best[0]-1e-12:best=(candidate,x,y,cost)
            if best is not None:
                scores[(i,j)]=best[0];prev[(i,j)]=best[1:]
            if len(scores)>max_states:return {'status':'abstain-state-limit','rows':[]}
    if (n,m) not in scores:return {'status':'abstain-band-gap','rows':[]}
    result=[];i,j=n,m
    while i or j:
        x,y,cost=prev[(i,j)];result.append({'source':[x+1,i] if i>x else None,'target':[y+1,j] if j>y else None,
            'cost':round(cost,6),'status':'unqualified-length-candidate' if i>x and j>y else 'one-sided-length-gap'})
        i,j=x,y
    return {'status':'unqualified-length-path','method':'normalized paragraph word mass, banded dynamic programming with explicit gaps; no word/semantic confidence',
            'total_cost':round(scores[(n,m)],6),'rows':list(reversed(result))}
