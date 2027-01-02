"""Numerical replay of previously examined historical structural scenarios.

Verifies streaming changes preserve dense anchors and prior decisions on
pinned vectors. Does not select a policy or claim new independent gold.
"""
import argparse
import json
from pathlib import Path
import numpy as np

from benchmark_excerpt_comparability import cases
from benchmark_length_support import DEV, QUAL, load_panel
from benchmark_paragraph_splits import pack
from benchmark_hierarchical_identity import PRIOR
from semantic_hierarchical_retrieval import evidence
from semantic_multiscale_comparability import evidence as dense_raw
from semantic_centered_comparability import evidence as dense_center, apply


def check(a,b):
    if [(i,j) for i,j,_,_ in a]!=[(i,j) for i,j,_,_ in b]:
        raise ValueError("Anchor identities differ")
    if len(a):
        err=float(np.max(np.abs(np.asarray(a)[:,2:]-np.asarray(b)[:,2:])))
        if err>1e-12:
            raise ValueError("Anchor scores differ")
    return len(a)


def replay(root):
    audits={};rows={}
    for name in (*DEV,QUAL):
        a,b,audits[name]=load_panel(name,root/("causis" if name=="causis-replay" else name))
        for scenario,x,y in cases(a,b):
            av,ag=pack(x);bv,bg=pack(y)
            old=dense_raw(av@bv.T,ag,bg)
            c=dense_center(av,bv,ag,bg)
            max_cells=max(4096,max(map(len,ag))*max(map(len,bg)))
            # At least one real case exceeds each tile, and all matrix
            # competitors, including ties, remain visible.
            h=evidence(av,bv,ag,bg,max_cells=max_cells)
            counts={key:check(getattr(old,key),getattr(h.raw,key))
                    for key in ("coarse","fine")}
            counts.update({"centered-"+key:check(getattr(c,key),getattr(h.centered,key))
                           for key in ("coarse","fine","corroborated")})
            if apply(c,PRIOR)!=apply(h.centered,PRIOR):
                raise ValueError("Prior gate changed")
            rows[name+"/"+scenario]={"windowPairs":len(av)*len(bv),
                "tileCells":max_cells,"anchors":counts,"priorPassed":c.prior_passed,
                "centeredPassed":apply(c,PRIOR)["passed"]}
    return {"audits":audits,"cases":rows,"exactAnchorIdentities":True,
            "scoreAbsoluteTolerance":1e-12,"unchangedPriorDecisions":len(rows),
            "readerPromotion":False}


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("historical_cache",type=Path)
    a=p.parse_args()
    print(json.dumps(replay(a.historical_cache),indent=1))


if __name__=="__main__":
    main()
