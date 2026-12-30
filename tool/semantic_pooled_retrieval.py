"""Research-only all-roster window/parent competition with explicit nulls.

Global CSLS backgrounds include every window of every supplied work. Store
per-window maxima per competing work, not the rectangular similarity matrix.
Remove a work by rebuilding the pooled competition, not by masking old ranks.
No passage link is implied by work-level identity.
"""
from dataclasses import dataclass
from math import isqrt
import numpy as np
from semantic_hierarchical_retrieval import _tiles, _top, parent_scores


@dataclass(frozen=True)
class Direction:
    scaled: np.ndarray
    raw: np.ndarray
    parent_work: np.ndarray
    group_counts: np.ndarray


@dataclass(frozen=True)
class Pool:
    fine: tuple
    coarse: tuple


def _reduce(n,m,score,aw,bw,*,side,k=10,max_work_cells=2_000_000):
    """Two-pass globally normalized best score per opposite work.

    Returns both directions. Work membership is used only to aggregate
    competition; the score provider never receives an identity label.
    """
    aw,bw=np.asarray(aw),np.asarray(bw)
    if (aw.shape!=(n,) or bw.shape!=(m,) or min(n,m)<1
        or not np.issubdtype(aw.dtype,np.integer) or not np.issubdtype(bw.dtype,np.integer)
        or not np.array_equal(np.unique(aw),np.arange(int(aw.max())+1))
        or not np.array_equal(np.unique(bw),np.arange(int(bw.max())+1))
        or type(side) is not int or side<1 or type(k) is not int or k<1):
        raise ValueError("Invalid pooled competition")
    na,nb=int(aw.max())+1,int(bw.max())+1
    if n*nb+m*na>max_work_cells:
        raise ValueError("Per-work maxima budget exceeded")
    def checked(i,j):
        x=np.asarray(score(i,j),dtype=np.float64)
        if x.shape!=(i.stop-i.start,j.stop-j.start) or not np.isfinite(x).all():
            raise ValueError("Invalid similarity tile")
        return x
    ka,kb=min(k,m),min(k,n)
    ra,cb=np.full((n,ka),-np.inf),np.full((m,kb),-np.inf)
    for i,j in _tiles(n,m,side):
        x=checked(i,j)
        ra[i]=_top(ra[i],x,ka);cb[j]=_top(cb[j],x.T,kb)
    a,b=ra.mean(axis=1),cb.mean(axis=1)
    del ra,cb
    rs,cs=np.full((n,nb),-np.inf),np.full((m,na),-np.inf)
    rr,cr=np.full_like(rs,-np.inf),np.full_like(cs,-np.inf)
    def update(z,x,works,scaled,raw):
        for w in np.unique(works):
            ix=np.flatnonzero(works==w)
            local=z[:,ix];mx=local.max(axis=1)
            # If multiple windows of the SAME work tie on scaled score,
            # keep the lowest corresponding raw score conservatively.
            rv=np.min(np.where(local==mx[:,None],x[:,ix],np.inf),axis=1)
            take=mx>scaled[:,w]
            tie=mx==scaled[:,w]
            raw[take,w]=rv[take]
            raw[tie,w]=np.minimum(raw[tie,w],rv[tie])
            scaled[take,w]=mx[take]
    for i,j in _tiles(n,m,side):
        x=checked(i,j);z=2*x-a[i,None]-b[None,j]
        update(z,x,bw[j],rs[i],rr[i])
        update(z.T,x.T,aw[i],cs[j],cr[j])
    return (rs,rr),(cs,cr)


def _pack(works):
    vectors=[];groups=[];pw=[];ww=[];at=0
    for i,parents in enumerate(works):
        if not parents:raise ValueError("Empty work")
        for p in parents:
            x=np.asarray(p,dtype=np.float64)
            if x.ndim!=2 or not x.size or not np.isfinite(x).all():
                raise ValueError("Invalid parent")
            groups.append(list(range(at,at+len(x))));at+=len(x)
            vectors.append(x);pw.append(i);ww.extend([i]*len(x))
    return np.vstack(vectors),groups,np.array(pw),np.array(ww)


def _direction(scores, groups, pw):
    s,r=scores
    # Each parent has one equal-weight row: overlapping windows cannot
    # multiply evidence. Neither group size nor work length gets extra votes.
    return Direction(np.stack([s[g].mean(axis=0) for g in groups]),
                     np.stack([r[g].mean(axis=0) for g in groups]),pw,
                     np.bincount(pw))


def evidence(a,b,*,max_cells=4096,max_pairs=50_000_000,max_work_cells=2_000_000):
    if (type(max_cells) is not int or max_cells<1 or type(max_pairs) is not int or max_pairs<1
        or type(max_work_cells) is not int or max_work_cells<1 or not a or not b):
        raise ValueError("Invalid budget or roster")
    av,ag,ap,aw=_pack(a);bv,bg,bp,bw=_pack(b)
    if av.shape[1]!=bv.shape[1] or len(av)*len(bv)>max_pairs:
        raise ValueError("Embedding mismatch or computation budget exceeded")
    f,g=_reduce(len(av),len(bv),lambda i,j:av[i]@bv[j].T,aw,bw,
                side=isqrt(max_cells),max_work_cells=max_work_cells)
    coarse,side=parent_scores(av,bv,ag,bg,max_cells=max_cells)
    c,d=_reduce(len(ag),len(bg),coarse,ap,bp,side=side,max_work_cells=max_work_cells)
    return Pool((_direction(f,ag,ap),_direction(g,bg,bp)),
                (_direction(c,[[i] for i in range(len(ag))],ap),
                 _direction(d,[[i] for i in range(len(bg))],bp)))


def _votes(d, raw_floor, scale_floor, margin):
    """Return work-by-work counts and continuous affinity.

    Explicit window null competes against ALL work scores. Absolute raw
    support is a separate requirement. Ties against works or null abstain.
    Affinity is a soft, bounded support feature, not a probability.
    """
    s,r=d.scaled,d.raw
    n,m=s.shape
    wins=s.argmax(axis=1);best=s[np.arange(n),wins]
    second=np.sort(s,axis=1)[:,-2] if m>1 else np.full(n,-np.inf)
    gap=best-np.maximum(second,scale_floor)
    ok=(gap>max(margin,1e-12))&(r[np.arange(n),wins]>=raw_floor)
    votes=np.zeros((len(d.group_counts),m),dtype=int)
    np.add.at(votes,(d.parent_work[ok],wins[ok]),1)
    # Continuous support can rank a candidate that loses narrow local
    # contests, BUT final threshold and distinct global votes remain required.
    quality=np.clip((s-scale_floor)/.1,0.,1.)*(r>=raw_floor)
    sums=np.zeros(votes.shape);np.add.at(sums,d.parent_work,quality)
    return votes,sums/d.group_counts[:,None]


def features(pool,*,scale,raw_floor,scale_floor,margin,extent,kind):
    if (scale not in ("fine","coarse","both") or extent not in ("balanced","shorter")
        or kind not in ("vote","affinity","mixed") or not 0<=raw_floor<=1
        or not np.isfinite(scale_floor) or not np.isfinite(margin) or margin<0):
        raise ValueError("Invalid pooled feature policy")
    def one(pair):
        a,b=pair;v,x=_votes(a,raw_floor,scale_floor,margin);u,y=_votes(b,raw_floor,scale_floor,margin)
        counts=np.minimum(v,u.T);na=a.group_counts[:,None];nb=b.group_counts[None,:]
        if extent=="balanced":
            score=np.minimum(v/na,u.T/nb);aff=np.minimum(x,y.T)
        else:
            score=counts/np.minimum(na,nb)
            aff=np.where(na<nb,x,np.where(na>nb,y.T,np.minimum(x,y.T)))
        return counts,score,aff
    if scale=="both":
        f,c=one(pool.fine),one(pool.coarse)
        votes,vr,ar=(np.minimum(x,y) for x,y in zip(f,c))
    else:votes,vr,ar=one(getattr(pool,scale))
    score=vr if kind=="vote" else ar if kind=="affinity" else (vr+ar)/2
    return score,votes


def choices(scores,votes,*,minimum_groups,null_score,work_margin):
    """Reciprocal best under an explicit work-level null candidate.

    All scores, even insufficient-support candidates, remain competitors.
    A work must beat NULL and every competing work in both directions.
    A singleton roster still has a null competitor, unlike pair-only CSLS.
    """
    s,v=np.asarray(scores),np.asarray(votes)
    if (s.ndim!=2 or s.shape!=v.shape or not s.size or not np.isfinite(s).all()
        or np.any((s<0)|(s>1)) or not np.issubdtype(v.dtype,np.integer) or np.any(v<0)
        or type(minimum_groups) is not int or minimum_groups<1
        or not 0<=null_score<1 or not np.isfinite(work_margin) or work_margin<0):
        raise ValueError("Invalid null competition")
    rows=s.argmax(axis=1);cols=s.argmax(axis=0)
    ra=np.sort(s,axis=1)[:,-2] if s.shape[1]>1 else np.full(s.shape[0],-np.inf)
    ca=np.sort(s,axis=0)[-2,:] if s.shape[0]>1 else np.full(s.shape[1],-np.inf)
    gap=np.maximum(work_margin,1e-12)
    return {(i,int(j)) for i,j in enumerate(rows) if cols[j]==i and v[i,j]>=minimum_groups
        and s[i,j]-max(ra[i],null_score)>gap and s[i,j]-max(ca[j],null_score)>gap}
