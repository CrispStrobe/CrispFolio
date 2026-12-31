"""Research-only bounded global CSLS and hierarchical witness retrieval.

A shortlist is never allowed to hide a window competitor. Both passes visit
every score tile; storage is linear in window/parent counts (+ a constant number of tiles).
Neither work identity nor a shortlist authorizes actual passage links.
"""
from dataclasses import dataclass
from math import fsum, isqrt
import numpy as np

from semantic_excerpt_comparability import Evidence
from semantic_multiscale_comparability import MultiscaleEvidence, apply as old_apply
from semantic_centered_comparability import Evidence as CenteredEvidence, FROZEN_MULTISCALE, residuals


def _tiles(n, m, side):
    for i in range(0, n, side):
        for j in range(0, m, side):
            yield slice(i, min(i+side,n)), slice(j,min(j+side,m))


def _top(old, x, k):
    return np.sort(np.concatenate((old, x), axis=1), axis=1)[:, -k:]


def anchors(n, m, score, *, side=64, k=10, tie_epsilon=1e-12):
    """Two-pass exact global competitors; score accepts two index slices.

    Near ties fail closed to avoid tile-dependent floating point decisions.
    The same deterministic score provider must be used for both passes.
    """
    if not (type(n) is int and n>0 and type(m) is int and m>0 and
            type(side) is int and side>0 and type(k) is int and k>0 and
            np.isfinite(tie_epsilon) and tie_epsilon>=0):
        raise ValueError("Invalid streaming parameters")
    if min(n,m)<2:
        return Evidence(n,m,())
    def checked(i,j):
        x=np.asarray(score(i,j),dtype=np.float64)
        if x.shape!=(i.stop-i.start,j.stop-j.start) or not np.isfinite(x).all():
            raise ValueError("Invalid similarity tile")
        return x
    ka,kb=min(k,m),min(k,n)
    ra=np.full((n,ka),-np.inf)
    cb=np.full((m,kb),-np.inf)
    for i,j in _tiles(n,m,side):
        x=checked(i,j)
        ra[i]=_top(ra[i],x,ka)
        cb[j]=_top(cb[j],x.T,kb)
    a,b=ra.mean(axis=1),cb.mean(axis=1)
    del ra,cb
    r2,c2=np.full((n,2),-np.inf),np.full((m,2),-np.inf)
    ri,ci=np.full(n,-1,dtype=int),np.full(m,-1,dtype=int)
    raw=np.empty(n)
    for i,j in _tiles(n,m,side):
        x=checked(i,j)
        z=2*x-a[i,None]-b[None,j]
        rows=z.argmax(axis=1)
        cols=z.argmax(axis=0)
        rr=np.arange(len(rows))
        cc=np.arange(len(cols))
        take=z[rr,rows]>r2[i,1]
        ri[i][take]=j.start+rows[take]
        raw[i][take]=x[rr[take],rows[take]]
        take=z[cols,cc]>c2[j,1]
        ci[j][take]=i.start+cols[take]
        r2[i]=_top(r2[i],z,2)
        c2[j]=_top(c2[j],z.T,2)
    rg,cg=np.diff(r2,axis=1).ravel(),np.diff(c2,axis=1).ravel()
    return Evidence(n,m,tuple((i,int(j),float(raw[i]),float(min(rg[i],cg[j])))
        for i,j in enumerate(ri) if ci[j]==i and min(rg[i],cg[j])>tie_epsilon))


def _groups(groups, n):
    if not groups or any(not len(g) for g in groups) or sorted(i for g in groups for i in g)!=list(range(n)):
        raise ValueError("Groups must partition embeddings")
    parents=np.empty(n,dtype=int)
    for i,g in enumerate(groups):
        parents[list(g)]=i
    return parents


def _pad(vectors, groups):
    sizes=np.array([len(g) for g in groups])
    width=int(sizes.max())
    ix=np.zeros((len(groups),width),dtype=int)
    for i,g in enumerate(groups):
        ix[i,:len(g)]=g
    mask=np.arange(width)[None,:]<sizes[:,None]
    return vectors[ix].reshape(-1,vectors.shape[1]),mask,sizes


def parent_scores(a,b,source,target,*,max_cells=65536):
    """Return a blocked balanced-parent provider and safe parent tile size."""
    ga,gb=max(map(len,source)),max(map(len,target))
    side=isqrt(max_cells//(ga*gb))
    if side<1:
        raise ValueError("One parent pair exceeds similarity tile budget")
    def score(i,j):
        x,am,an=_pad(a,source[i])
        y,bm,bn=_pad(b,target[j])
        raw=(x@y.T).reshape(len(an),am.shape[1],len(bn),bm.shape[1])
        # Each direction takes maxima over only real windows; invalid
        # padded source windows must never contribute to a directional mean.
        raw=np.where(am[:,:,None,None]&bm[None,None,:,:],raw,-np.inf)
        left=np.where(am[:,:,None],raw.max(axis=3),0).sum(axis=1)/an[:,None]
        right=np.where(bm[None,:,:],raw.max(axis=1),0).sum(axis=2)/bn[None,:]
        return (left+right)/2
    return score,side


@dataclass(frozen=True)
class Hierarchy:
    raw: MultiscaleEvidence
    centered: CenteredEvidence


def evidence(a,b,source,target,*,max_cells=65536,max_pairs=50_000_000):
    a,b=np.asarray(a,dtype=np.float64),np.asarray(b,dtype=np.float64)
    if a.ndim!=2 or b.ndim!=2 or not a.size or not b.size or a.shape[1]!=b.shape[1] or not np.isfinite(a).all() or not np.isfinite(b).all():
        raise ValueError("Invalid embeddings")
    if type(max_cells) is not int or max_cells<1 or type(max_pairs) is not int or max_pairs<1 or len(a)*len(b)>max_pairs:
        raise ValueError("Similarity computation budget exceeded")
    ap,bp=_groups(source,len(a)),_groups(target,len(b))
    n,m=len(source),len(target)
    def multi(x,y):
        coarse,side=parent_scores(x,y,source,target,max_cells=max_cells)
        c=anchors(n,m,coarse,side=side).anchors
        if min(n,m)<2:
            return MultiscaleEvidence(n,m,(),())
        f=anchors(len(x),len(y),lambda i,j:x[i]@y[j].T,side=isqrt(max_cells)).anchors
        return MultiscaleEvidence(n,m,c,tuple((int(ap[i]),int(bp[j]),s,g) for i,j,s,g in f))
    raw=multi(a,b)
    prior=old_apply(raw,FROZEN_MULTISCALE)
    if min(n,m)<2:
        return Hierarchy(raw,CenteredEvidence(n,m,0,False,(),(),()))
    center=multi(residuals(a,source),residuals(b,target))
    lookup={(i,j):(s,g) for i,j,s,g in center.coarse}
    agree=tuple((i,j,min(s,lookup[i,j][0]),min(g,lookup[i,j][1]))
                for i,j,s,g in center.fine if (i,j) in lookup)
    return Hierarchy(raw,CenteredEvidence(n,m,prior["coarseAnchors"],
        prior["passed"],center.coarse,center.fine,agree))


def support(ev, raw_floor, margin, kind):
    """Group-balanced raw evidence, normalized on BOTH witness sides.

    Weighted options use continuous anchor quality to break coarse
    coverage ties. Each parent receives only its strongest vote.
    """
    weighted=kind.endswith("-weighted")
    kind=kind.removesuffix("-weighted")
    if not (0<=raw_floor<=1 and np.isfinite(margin) and margin>=0 and
            kind in ("fine","both","intersection")):
        raise ValueError("Invalid parent support criterion")
    def weights(anchors):
        pairs={}
        for i,j,s,g in anchors:
            if s>=raw_floor and g>margin:
                q=min(1.,max(0.,(s-raw_floor)/max(1e-12,1-raw_floor)))
                q=.5+.5*q*min(1.,g/.1) if weighted else 1.
                pairs[i,j]=max(pairs.get((i,j),0.),q)
        return pairs
    c,f=weights(ev.raw.coarse),weights(ev.raw.fine)
    def votes(p):
        a,b={},{}
        for (i,j),q in p.items():
            a[i]=max(a.get(i,0.),q)
            b[j]=max(b.get(j,0.),q)
        return min(len(a),len(b)),min(fsum(a.values())/ev.raw.source_size,
                                     fsum(b.values())/ev.raw.target_size)
    if kind=="intersection":
        return votes({p:min(c[p],f[p]) for p in c.keys()&f.keys()})
    if kind=="fine":
        return votes(f)
    ca,cf=votes(c);fa,ff=votes(f)
    return min(ca,fa),min(cf,ff)


def reciprocal_work_choices(scores, votes, *, minimum_groups, minimum_fraction, work_margin):
    """Absolute support AND reciprocal best with another work on each side.

    Scores include all supplied candidate works, even those below the
    support threshold. Missing-target simulations must rerun this function
    after deletion; never recycle ranks from the full roster.
    """
    x=np.asarray(scores,dtype=np.float64);v=np.asarray(votes)
    if (x.ndim!=2 or x.shape!=v.shape or not x.size or not np.isfinite(x).all()
        or np.any((x<0)|(x>1)) or not np.issubdtype(v.dtype,np.integer) or np.any(v<0)
        or type(minimum_groups) is not int or minimum_groups<2
        or not 0<minimum_fraction<=1 or not np.isfinite(work_margin) or work_margin<0):
        raise ValueError("Invalid work competition")
    if min(x.shape)<2:
        return set()
    rows,cols=x.argmax(axis=1),x.argmax(axis=0)
    rg=np.diff(np.sort(x,axis=1)[:,-2:],axis=1).ravel()
    cg=np.diff(np.sort(x,axis=0)[-2:,:],axis=0).ravel()
    return {(i,int(j)) for i,j in enumerate(rows)
        if cols[j]==i and min(rg[i],cg[j])>max(work_margin,1e-12)
        and v[i,j]>=minimum_groups and x[i,j]>=minimum_fraction}
