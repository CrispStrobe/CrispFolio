"""Research-only catalogue-relative work retrieval; NEVER an excerpt veto.

A document score averages nearest-window similarities bidirectionally.
Reciprocal competition uses the available work candidates, not reference
labels. Candidate omission controls are needed because ranking alone cannot
establish an absolute match.
"""
from itertools import product
import numpy as np
from semantic_excerpt_comparability import anchor_evidence

SCORE_KINDS=("mean","balancedTop1","balancedTop3","balancedTop6")


def scores(raw):
    x=np.asarray(raw,dtype=np.float64)
    if x.ndim!=2 or not x.size or not np.isfinite(x).all():
        raise ValueError("Invalid local similarities")
    def balanced(k):
        a=np.sort(x,axis=1)[:,-min(k,x.shape[1]):].mean()
        b=np.sort(x,axis=0)[-min(k,x.shape[0]):,:].mean()
        return float((a+b)/2)
    return dict(mean=float(x.mean()), balancedTop1=balanced(1),
                balancedTop3=balanced(3), balancedTop6=balanced(6))


def direct_anchors(matrix):
    x=np.asarray(matrix,dtype=np.float64)
    if x.ndim!=2 or not x.size or not np.isfinite(x).all():
        raise ValueError("Invalid work score matrix")
    if min(x.shape)<2:return ()
    r=x.argmax(1);c=x.argmax(0)
    rg=np.diff(np.sort(x,axis=1)[:,-2:],axis=1).ravel()
    cg=np.diff(np.sort(x,axis=0)[-2:,:],axis=0).ravel()
    return tuple((i,int(j),float(x[i,j]),float(min(rg[i],cg[j])))
                 for i,j in enumerate(r) if c[j]==i and min(rg[i],cg[j])>0)


def anchors(matrix,method):
    if method=="direct":return direct_anchors(matrix)
    if method=="csls":return anchor_evidence(matrix).anchors
    raise ValueError("Unknown method")


def policies():
    return [dict(score=s, method=m, rawFloor=f, margin=g)
            for s,m,f,g in product(SCORE_KINDS,("direct","csls"),
                (0.,.80,.82,.84,.86), (0.,.0005,.001,.002,.004,.008,.016))]
