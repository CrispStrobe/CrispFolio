"""Label-free excerpt comparability evidence, independent of passage links.

The veto consumes a balanced unit-similarity matrix (not addresses, position
or predicted gap paths). It never creates or changes a surviving edge.
This is experimental evidence, not a probability that excerpts overlap.
"""
from dataclasses import dataclass
from itertools import product
import numpy as np


def balanced_unit_scores(raw, source, target):
    """Equal directional averaging of local maxima; each unit counts once."""
    raw = np.asarray(raw, dtype=np.float64)
    if raw.ndim != 2 or not raw.size or not np.isfinite(raw).all():
        raise ValueError("Invalid local similarities")
    for groups, n in ((source, raw.shape[0]), (target, raw.shape[1])):
        if not groups or any(not len(g) for g in groups) or sorted(i for g in groups for i in g) != list(range(n)):
            raise ValueError("Unit groups must partition windows")
    return np.array([[(raw[np.ix_(a,b)].max(axis=1).mean() +
                       raw[np.ix_(a,b)].max(axis=0).mean())/2
                      for b in target] for a in source])


@dataclass(frozen=True)
class Evidence:
    source_size: int
    target_size: int
    # (source index, target index, raw score, two-sided scaled runner-up gap)
    anchors: tuple


def anchor_evidence(matrix, k=10):
    """Strict reciprocal CSLS anchors, global competitors on both axes.

    Each candidate votes at most once in either direction. A tie is never
    evidence. With no runner-up, the veto fails closed.
    """
    x = np.asarray(matrix, dtype=np.float64)
    if x.ndim != 2 or not x.size or not np.isfinite(x).all() or k < 1:
        raise ValueError("Invalid unit similarities")
    n, m = x.shape
    if min(n,m) < 2:
        return Evidence(n,m,())
    a = np.sort(x, axis=1)[:, -min(k,m):].mean(axis=1)
    b = np.sort(x, axis=0)[-min(k,n):, :].mean(axis=0)
    scaled = 2*x-a[:,None]-b[None,:]
    rows = scaled.argmax(axis=1)
    cols = scaled.argmax(axis=0)
    row_gaps = np.diff(np.sort(scaled,axis=1)[:,-2:],axis=1).ravel()
    col_gaps = np.diff(np.sort(scaled,axis=0)[-2:,:],axis=0).ravel()
    return Evidence(n,m,tuple((i,int(j),float(x[i,j]),float(min(row_gaps[i],col_gaps[j])))
                    for i,j in enumerate(rows) if cols[j]==i and min(row_gaps[i],col_gaps[j])>0))


def policies():
    return [dict(rawFloor=f, margin=g, minimumAnchors=n, minimumFraction=r)
            for f,g,n,r in product((.0,.72,.76,.80,.84,.88),
                                   (0.,.005,.01,.02,.04), (1,2,3), (.1,.2,.3,.4,.5))]


def apply_veto(evidence, policy, edges):
    """Return original edges or abstain on the entire excerpt pair."""
    floor, margin, minimum, fraction = (policy[x] for x in
        ("rawFloor","margin","minimumAnchors","minimumFraction"))
    if not (0<=floor<=1 and margin>=0 and np.isfinite(margin) and
            minimum>=1 and type(minimum) is int and 0<fraction<=1):
        raise ValueError("Invalid comparability gate")
    supported = sum(raw >= floor and gap > margin for _,_,raw,gap in evidence.anchors)
    proportion = supported / min(evidence.source_size,evidence.target_size)
    passed = supported >= minimum and proportion >= fraction
    return (set(edges) if passed else set()), {
        "supportedAnchors":supported, "anchorFraction":proportion, "passed":passed
    }
