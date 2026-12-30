"""Experimental raw/normalized consensus and short-span boundary evidence.

All scoring functions consume matrices, window boundaries and accepted edges
only. A normalization is a view of the same model, not independent evidence.
No reference IDs, tags or text-derived numbering enter this matcher.
"""
from itertools import product
import numpy as np
from benchmark_tatoeba_retrieval import csls, mutual


def balanced(a,b):
    return np.array([[(q.max(0).mean()+q.max(1).mean())/2
                      for q in (x@y.T for y in b)] for x in a])


def margin(s,i,j):
    if min(s.shape)<2:return -np.inf
    return min(s[i,j]-np.delete(s[i,:],j).max(),s[i,j]-np.delete(s[:,j],i).max())


def loss(s,i,j):
    return max(s[i,:].max()-s[i,j],s[:,j].max()-s[i,j])


def ordered_compatible(anchors,i,j):
    return all((x<i and y<j) or (x>i and y>j) or (x,y)==(i,j) for x,y in anchors)


def consensus_features(raw,norm,previous):
    """Propose only unoccupied 1:1 normalized reciprocal matches with raw support."""
    if raw.shape!=norm.shape or raw.ndim!=2 or not (np.isfinite(raw).all() and np.isfinite(norm).all()):
        raise ValueError("Invalid paired unit matrix")
    r,n=csls(raw),csls(norm)
    rb,nb=mutual(r),mutual(n); common=rb&nb
    out=[]
    for i,j in sorted(nb-previous):
        if any(x==i or y==j for x,y in previous):continue
        if not ordered_compatible(common,i,j):continue
        near=any(abs(x-i)<=2 and abs(y-j)<=2 for x,y in common)
        bracket=any(x<i and y<j for x,y in common) and any(x>i and y>j for x,y in common)
        out.append(((i,j),dict(normMargin=float(margin(n,i,j)),rawLoss=float(loss(r,i,j)),
                               rawCosine=float(raw[i,j]),anchors=len(common),near=near,bracket=bracket)))
    return common,out


def extend_consensus(previous,features,policy):
    if policy is None:return set(previous)
    return set(previous)|{edge for edge,f in features
        if f["normMargin"]>policy["normMargin"] and f["rawLoss"]<=policy["rawLoss"]
        and f["rawCosine"]>=policy["rawCosine"] and f["anchors"]>=policy["anchors"]
        and f["near"] and (not policy["bracket"] or f["bracket"])}


def span_matrix(a,b):
    """Six windows per unit: three prefix then three suffix (fixed scales)."""
    return np.vstack([np.vstack((h,t)) for h,t in a])@np.vstack([np.vstack((h,t)) for h,t in b]).T


def _span_features(raw,s,i,j,forward):
    # For earlier source tail -> later target head, compare to its own
    # expected target tail and the target head's expected source head.
    x,y=(i,j+1) if forward else (i+1,j)
    u=6*x+(3 if forward else 0);v=6*y+(0 if forward else 3)
    own_u=6*(i+1 if forward else i)+(0 if forward else 3)
    own_v=6*(j if forward else j+1)+(3 if forward else 0)
    opp_u,opp_v=(6*(i+1),6*j+3) if forward else (6*i+3,6*(j+1))
    opp=s[opp_u:opp_u+3,opp_v:opp_v+3].max()
    result=[]
    for k,l in product(range(3),repeat=2):
        a,b=u+k,v+l;p=s[a,b]
        local=min(p-s[a,own_v:own_v+3].max(),p-s[own_u:own_u+3,b].max())
        result.append((float(raw[a,b]),float(local),float(loss(s,a,b)),float(p-opp)))
    return result


def clause_features(raw_units,norm_units,raw_spans,norm_spans,common):
    """Prepare paired scores for the exact same scale pair, without labels."""
    n,m=raw_units.shape
    if norm_units.shape!=(n,m) or raw_spans.shape!=(6*n,6*m) or norm_spans.shape!=(6*n,6*m):
        raise ValueError("Mismatched paired views")
    if not all(np.isfinite(v).all() for v in (raw_units,norm_units,raw_spans,norm_spans)):
        raise ValueError("Nonfinite view")
    nr=csls(norm_units);rr=csls(raw_units);rs=csls(raw_spans);ns=csls(norm_spans)
    out=[]
    for i,j in product(range(n-1),range(m-1)):
        diag={(i,j),(i+1,j+1)}
        if any((x in (i,i+1) or y in (j,j+1)) and (x,y) not in diag
               or (x<i and y>=j) or (x>i+1 and y<=j+1) for x,y in common):continue
        anchor=diag&common
        if not anchor or len(common)<2:continue
        if len(anchor)==2:kind="double"
        else:
            x,y=next(iter(diag-anchor))
            if {(x-1,y-1),(x+1,y+1)}<=common:kind="closed"
            elif (x,y) in ((0,0),(n-1,m-1)):kind="terminal"
            else:kind="weak"
            if max(loss(rr,x,y),loss(nr,x,y))>.04:continue
        for forward in (True,False):
            edge=(i,j+1) if forward else (i+1,j)
            pairs=list(zip(_span_features(raw_spans,rs,i,j,forward),_span_features(norm_spans,ns,i,j,forward)))
            out.append((edge,diag,kind,pairs))
    return out


def extend_clauses(previous,features,policy):
    """One crossing edge per nonconflicting local hypothesis, no forced clique."""
    if policy is None:return set(previous)
    eligible=[]
    for edge,diag,kind,pairs in features:
        if edge in previous or kind not in policy["geometry"]:continue
        if not diag&previous:continue
        a={x for x,y in diag};b={y for x,y in diag}
        if any((x in a or y in b) and (x,y) not in diag for x,y in previous):continue
        # Both views must support the same original short-span pair, rather
        # than select different scales and conflate their maxima.
        if not any(r[0]>=policy["rawCosine"] and n[0]>=policy["normCosine"]
                   and r[1]>policy["rawMargin"] and n[1]>policy["normMargin"]
                   and r[2]<=policy["rawLoss"] and n[2]<=policy["normLoss"]
                   and r[3]>policy["rawOpposite"] and n[3]>policy["normOpposite"]
                   for r,n in pairs):continue
        eligible.append((edge,a,b))
    return set(previous)|{e for k,(e,a,b) in enumerate(eligible)
        if not any(k!=l and (a&c or b&d) for l,(_,c,d) in enumerate(eligible))}
