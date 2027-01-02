"""Exact reciprocal CSLS retrieval using bounded-memory score tiles.

Two exhaustive passes, no approximation or training. The first retains top-k
raw values in each direction and the second retains top-two scaled scores.
Time remains quadratic in candidate count; memory avoids a dense N*M matrix.
This offline prototype is not wired into the Flutter reader.
"""
import numpy as np


def _topk(existing, new, k):
    joined=np.concatenate((existing,new),axis=1)
    return np.partition(joined,joined.shape[1]-k,axis=1)[:,-k:]


def _merge_top2(scores, ids, rows, values, start):
    """Keep the best and runner-up from disjoint candidate tiles, including ties."""
    old=scores[rows]
    old_ids=ids[rows]
    # Tile top two via argpartition, stable tie differences do not matter
    # because a tied winning score never becomes a reciprocal claim.
    k=min(2,values.shape[1])
    local=np.argpartition(values,values.shape[1]-k,axis=1)[:,-k:]
    new=np.take_along_axis(values,local,axis=1)
    merged=np.concatenate((old,new),axis=1)
    merged_ids=np.concatenate((old_ids,local+start),axis=1)
    order=np.argsort(merged,axis=1)[:,-2:][:,::-1]
    scores[rows]=np.take_along_axis(merged,order,axis=1)
    ids[rows]=np.take_along_axis(merged_ids,order,axis=1)


def streaming_reciprocal_csls(source,target,*,k=10,tile=128,margin=0.):
    a,b=np.asarray(source,dtype=np.float64),np.asarray(target,dtype=np.float64)
    if (a.ndim!=2 or b.ndim!=2 or a.shape[1]!=b.shape[1] or not a.shape[1]
        or min(len(a),len(b))<2 or type(k) is not int or k<1 or type(tile) is not int or tile<1
        or not np.isfinite(margin) or margin<0 or not np.isfinite(a).all() or not np.isfinite(b).all()):
        raise ValueError("Invalid streaming CSLS inputs")
    n,m=len(a),len(b);ka,kb=min(k,m),min(k,n)
    top_a=np.full((n,ka),-np.inf);top_b=np.full((m,kb),-np.inf)
    def tiles():
        for i in range(0,n,tile):
            for j in range(0,m,tile):
                yield slice(i,min(n,i+tile)),slice(j,min(m,j+tile))
    for i,j in tiles():
        raw=a[i]@b[j].T
        if not np.isfinite(raw).all():
            raise ValueError("Nonfinite similarity")
        top_a[i]=_topk(top_a[i],raw,ka)
        top_b[j]=_topk(top_b[j],raw.T,kb)
    mean_a=np.sort(top_a,axis=1).mean(axis=1)
    mean_b=np.sort(top_b,axis=1).mean(axis=1)
    del top_a,top_b
    scores_a=np.full((n,2),-np.inf);scores_b=np.full((m,2),-np.inf)
    ids_a=np.full((n,2),-1,dtype=np.int64);ids_b=np.full((m,2),-1,dtype=np.int64)
    for i,j in tiles():
        scaled=2*(a[i]@b[j].T)-mean_a[i,None]-mean_b[None,j]
        _merge_top2(scores_a,ids_a,i,scaled,j.start)
        _merge_top2(scores_b,ids_b,j,scaled.T,i.start)
    gap_a=scores_a[:,0]-scores_a[:,1];gap_b=scores_b[:,0]-scores_b[:,1]
    edges={(i,int(j)) for i,j in enumerate(ids_a[:,0]) if ids_b[j,0]==i and gap_a[i]>margin and gap_b[j]>margin}
    return edges
