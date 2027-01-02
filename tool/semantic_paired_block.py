"""Experimental raw/normalized agreement over complete 1:1/1:2/2:1 blocks.

Only ordered unit boundaries, vectors and existing edges enter inference.
Each edge needs distinct directional window votes in BOTH representations,
with strict outside-block competition. No 2:2 Cartesian reconstruction.
"""
from dataclasses import dataclass
from itertools import product
import numpy as np

from benchmark_tatoeba_retrieval import csls, mutual
from semantic_clause_boundary import balanced, margin, loss


@dataclass(frozen=True)
class Block:
    edges: frozenset
    source: tuple
    target: tuple
    geometry: str
    coarse_loss: float
    # Votes: (origin member, destination member, min paired cosine,
    #         min paired outside margin). At most one per distinct window.
    forward: tuple
    reverse: tuple
    source_counts: tuple
    target_counts: tuple
    # Global exact-window reciprocal matches in both views: member pair,
    # source/target window indices, minimum cosine and bilateral margin.
    paired: tuple = ()


def _validate(a,b):
    if len(a)!=len(b) or not a:
        raise ValueError("Paired view size mismatch")
    d=None
    for x,y in zip(a,b):
        if (x.ndim!=2 or x.shape!=y.shape or not len(x)
                or not np.isfinite(x).all() or not np.isfinite(y).all()):
            raise ValueError("Paired windows must match and be finite")
        if d is None:d=x.shape[1]
        if x.shape[1]!=d:
            raise ValueError("Vector dimension mismatch")
    return d


def _pack(raw,norm):
    """Deduplicate identical pairs inside a unit (not independent evidence)."""
    raw2=[];norm2=[];groups=[]
    for a,b in zip(raw,norm):
        keep=list(dict.fromkeys((x.tobytes(),y.tobytes()) for x,y in zip(a,b)))
        by_key={(x.tobytes(),y.tobytes()):(x,y) for x,y in zip(a,b)}
        start=len(raw2)
        for key in keep:
            x,y=by_key[key];raw2.append(x);norm2.append(y)
        groups.append(tuple(range(start,len(raw2))))
    return np.stack(raw2),np.stack(norm2),groups


def _geometry(common, aa, bb, n, m):
    """Bounded, monotone shared anchors: no inference from order alone."""
    sa,sb=set(aa),set(bb)
    before=[];after=[]
    for i,j in common:
        if i in sa or j in sb:
            if i not in sa or j not in sb:return None
            continue
        if i<aa[0] and j<bb[0]:before.append((i,j))
        elif i>aa[-1] and j>bb[-1]:after.append((i,j))
        else:return None
    # Require globally ordered common anchors, even when the candidate
    # itself is compatible with every individual anchor.
    if any(y>=v for (x,y),(u,v) in zip(sorted(common),sorted(common)[1:])):
        return None
    left=any(aa[0]-i<=3 and bb[0]-j<=3 for i,j in before)
    right=any(i-aa[-1]<=3 and j-bb[-1]<=3 for i,j in after)
    if (aa[0]-1,bb[0]-1) in before and (aa[-1]+1,bb[-1]+1) in after:
        return "closed"
    if left and right:return "bracket"
    # A true terminal candidate must touch BOTH actual pool boundaries.
    # Require two anchors on the one remaining side, at least one nearby.
    if ((aa[0]==bb[0]==0 and right and len(after)>=2)
            or (aa[-1]==n-1 and bb[-1]==m-1 and left and len(before)>=2)):
        return "terminal"
    return None


def _votes(cosine,scaled,cosine_n,scaled_n,ins,outs,outside,origin,owners):
    rows=[]
    if not outside:return ()
    q=scaled[np.ix_(ins,outs)];qn=scaled_n[np.ix_(ins,outs)]
    best=q.max(1);best_n=qn.max(1)
    target=owners[np.asarray(outs)]
    # Strictly reject ties across constituent destination members. Ties
    # within a member are fine, but count as one vote from this origin.
    for k,i in enumerate(ins):
        r=set(target[q[k]==best[k]])
        s=set(target[qn[k]==best_n[k]])
        if len(r)!=1 or r!=s:continue
        j=int(np.argmax(q[k]));jn=int(np.argmax(qn[k]))
        score=min(float(cosine[i,outs[j]]),float(cosine_n[i,outs[jn]]))
        gap=min(float(best[k]-scaled[i,outside].max()),
                float(best_n[k]-scaled_n[i,outside].max()))
        rows.append((int(origin[i]),int(next(iter(r))),score,gap))
    return tuple(rows)


def features(raw_a, raw_b, norm_a, norm_b, previous, common):
    if _validate(raw_a,norm_a)!=_validate(raw_b,norm_b):
        raise ValueError("Cross-view dimension mismatch")
    n,m=len(raw_a),len(raw_b)
    if n<2 or m<2:return []
    if any(not (0<=i<n and 0<=j<m) for i,j in previous|common):
        raise ValueError("Edge index outside candidate pool")
    # Use original full-pool coarse and fine scores. Never renormalize
    # only a proposed gap, which would inflate a bad residual match.
    raw_coarse=csls(balanced(raw_a,raw_b))
    norm_coarse=csls(balanced(norm_a,norm_b))
    # Common anchors must have semantic evidence in BOTH views; do not
    # accept arbitrary externally supplied positional anchors.
    if not common <= mutual(raw_coarse)&mutual(norm_coarse):
        raise ValueError("Unverified common anchor")
    if len(common)<2:return []
    ar,an,ag=_pack(raw_a,norm_a);br,bn,bg=_pack(raw_b,norm_b)
    cr=ar@br.T;cn=an@bn.T
    sr=csls(cr);sn=csls(cn)
    ao=np.array([i for i,g in enumerate(ag) for _ in g])
    bo=np.array([j for j,g in enumerate(bg) for _ in g])
    stable_pairs=tuple((int(ao[x]),int(bo[y]),x,y,
                       min(float(cr[x,y]),float(cn[x,y])),
                       min(float(margin(sr,x,y)),float(margin(sn,x,y))))
                       for x,y in sorted(mutual(sr)&mutual(sn)))
    groups=lambda k: [(i,) for i in range(k)]+[(i,i+1) for i in range(k-1)]
    blocks=[]
    for aa,bb in product(groups(n),groups(m)):
        if len(aa)==len(bb)==2:continue
        edges=frozenset(product(aa,bb))
        if not edges-previous or any((i in aa or j in bb) and (i,j) not in edges for i,j in previous):
            continue
        geom=_geometry(common,aa,bb,n,m)
        if geom is None:continue
        ai=[i for a in aa for i in ag[a]];bi=[j for b in bb for j in bg[b]]
        ax=[i for a,g in enumerate(ag) if a not in aa for i in g]
        bx=[j for b,g in enumerate(bg) if b not in bb for j in g]
        f=_votes(cr,sr,cn,sn,ai,bi,bx,ao,bo)
        r=_votes(cr.T,sr.T,cn.T,sn.T,bi,ai,ax,bo,ao)
        # If any edge lacks even potentially agreeing directional votes,
        # no policy in the grid can ever support the complete block.
        if not all(any(x==i and y==j for x,y,_,_ in f)
                   and any(x==j and y==i for x,y,_,_ in r) for i,j in edges):
            continue
        blocks.append(Block(edges,aa,bb,geom,
            max(max(loss(raw_coarse,i,j),loss(norm_coarse,i,j)) for i,j in edges),
            f,r,tuple(len(ag[i]) for i in aa),tuple(len(bg[j]) for j in bb),
            tuple(p for p in stable_pairs if (p[0],p[1]) in edges)))
    return blocks


def extend(previous,blocks,policy):
    if policy is None:return set(previous)
    eligible=set()
    for b in blocks:
        if b.geometry not in policy["geometry"] or b.coarse_loss>policy["coarseLoss"]:
            continue
        f=[(i,j) for i,j,c,g in b.forward if c>=policy["floor"] and g>policy["margin"]]
        r=[(j,i) for i,j,c,g in b.reverse if c>=policy["floor"] and g>policy["margin"]]
        if not all(sum(x==i for x,y in f)/k>=policy["coverage"] for i,k in zip(b.source,b.source_counts)):
            continue
        if not all(sum(y==j for x,y in r)/k>=policy["coverage"] for j,k in zip(b.target,b.target_counts)):
            continue
        if not all(f.count((i,j))>=min(policy["votes"],b.source_counts[b.source.index(i)])
                   and r.count((i,j))>=min(policy["votes"],b.target_counts[b.target.index(j)])
                   for i,j in b.edges):
            continue
        if "pairVotes" in policy:
            # Confirmation guard: agreement on the SAME global reciprocal
            # fine-window pair, not merely two votes for the same unit.
            # In a split/merge, all constituent edges must have support,
            # even if one of them was already accepted by the baseline.
            if policy.get("touchSplit") and len(b.edges)>1 and not b.edges&previous:
                continue
            pairs=[p for p in b.paired if p[4]>=policy["floor"] and p[5]>policy["pairMargin"]]
            if policy.get("pairOrder"):
                ordered=sorted(pairs,key=lambda p:p[2])
                if any(a[3]>=z[3] for a,z in zip(ordered,ordered[1:])):continue
            bad=False
            for i,j in b.edges:
                count=sum(x==i and y==j for x,y,*_ in pairs)
                a=b.source_counts[b.source.index(i)]; z=b.target_counts[b.target.index(j)]
                if (count<min(policy["pairVotes"],a,z)
                        or count/a<policy["pairCoverage"] or count/z<policy["pairCoverage"]):
                    bad=True;break
            if bad:continue
        eligible.add(b.edges)
    maximal=[e for e in eligible if not any(e<other for other in eligible)]
    out=set(previous)
    for edges in maximal:
        left={i for i,_ in edges};right={j for _,j in edges}
        if not any(other!=edges and any(i in left or j in right for i,j in other)
                   for other in maximal):
            out.update(edges)
    return out


def grid():
    return [dict(floor=f,margin=m,coverage=c,votes=v,coarseLoss=l,geometry=g)
            for f,m,c,v,l,g in product((.72,.80,.85),(.0,.005,.015),(.25,.5),
                (1,2),(.025,.06),(["closed"],["closed","bracket"],
                ["closed","bracket","terminal"]))]

def exact_pair_grid():
    """Separate second experiment: conservative exact reciprocal evidence."""
    return [dict(floor=f,margin=.005,coverage=.25,votes=1,coarseLoss=l,
                 geometry=g,pairVotes=v,pairCoverage=c,pairMargin=m,
                 pairOrder=True,touchSplit=t)
            for f,l,g,v,c,m,t in product((.72,.80,.85),(.025,.06),
                (["closed"],["closed","bracket"]),(1,2),(.25,.5),
                (.0,.005),(False,True))]
