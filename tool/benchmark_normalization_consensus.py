"""Offline baseline-preserving raw/normalized Arabic reciprocal rescue.

Three examined verse panels choose a policy; five separately examined 2:2
panels are replay only (never independent qualification). No text or models
are published. All proposal functions consume matrices, not reference IDs.
"""
import argparse
from itertools import product
import json
from pathlib import Path

import numpy as np

from benchmark_tatoeba_retrieval import csls, mutual

RULE = ("Preserve raw reciprocal links exactly. Only normalized reciprocal "
        "links with both endpoints unoccupied, raw full-pool bilateral rank "
        "and loss support, absolute raw score and shared reciprocal overlap "
        "anchors may be added. Zero additional wrong links per development "
        "scenario; stable grid ties. Replay examined distinct verse panels "
        "without fitting. No qualification or reader promotion.")


REPLACE_RULE = ("Separate weak-link replacement research: require shared reciprocal "
        "overlap anchors and strong normalized reciprocal margin; consider only "
        "normalized-only links whose conflicting raw reciprocal links are weak "
        "in original CSLS and contradicted by the normalized view. Reject entire "
        "connected replacement component unless all its proposed edges qualify. "
        "Every development case must preserve every correct raw edge and add no "
        "wrong edge. Fit development only; replay examined distinct panels. "
        "No qualification or reader promotion.")


def unit_cosine(a, b):
    return np.array([[(raw.max(axis=1).mean()+raw.max(axis=0).mean())/2
                      for _, y in b for raw in [x @ y.T]] for _, x in a])


def evidence(raw, normalized):
    raw, normalized = np.asarray(raw), np.asarray(normalized)
    if (raw.ndim != 2 or raw.shape != normalized.shape or min(raw.shape) < 2
            or not np.isfinite(raw).all() or not np.isfinite(normalized).all()):
        raise ValueError("Invalid matched score matrices")
    r, n = csls(raw), csls(normalized)
    base, norm = mutual(r), mutual(n)
    shared = base & norm
    used_a, used_b = {i for i, _ in base}, {j for _, j in base}
    candidates, replacements = [], []
    def gap(matrix, i, j):
        return min(float(matrix[i,j]-np.delete(matrix[i,:],j).max()),
                   float(matrix[i,j]-np.delete(matrix[:,j],i).max()))
    for i, j in sorted(norm-base):
        row, col = r[i, :], r[:, j]
        nr, nc = n[i, :], n[:, j]
        # Include ties pessimistically in the rank. Even with a supported
        # normalized winner, raw evidence must remain near the full-pool best.
        rank = max(int((row >= r[i, j]).sum()), int((col >= r[i, j]).sum()))
        loss = max(float(row.max()-r[i, j]), float(col.max()-r[i, j]))
        margin = min(float(n[i, j]-np.delete(nr, j).max()),
                     float(n[i, j]-np.delete(nc, i).max()))
        closed = {(i-1, j-1), (i+1, j+1)} <= shared
        record=((i,j),rank,loss,float(raw[i,j]),margin,closed)
        if i not in used_a and j not in used_b:
            candidates.append(record)
        else:
            conflicts=frozenset((x,y) for x,y in base if x==i or y==j)
            replacements.append((record,conflicts,max(gap(r,x,y) for x,y in conflicts),
                                 max(gap(n,x,y) for x,y in conflicts)))
    return base, norm, len(shared), min(raw.shape), candidates, replacements


def rescue(e, policy):
    base, _, anchors, size, candidates = e[:5]
    if policy is None or anchors < policy["anchors"] or anchors/size < policy["fraction"]:
        return set(base)
    return base | {edge for edge, rank, loss, score, margin, closed in candidates
                   if rank <= policy["rank"] and loss <= policy["loss"]
                   and score >= policy["rawFloor"] and margin > policy["normMargin"]
                   and (not policy["closedOnly"] or closed)}


def replace_weak(e, policy):
    base, _, anchors, size, _, candidates = e
    if policy is None or anchors < policy["anchors"] or anchors/size < policy["fraction"]:
        return set(base)
    pending=list(candidates); result=set(base)
    while pending:
        component=[pending.pop(0)]
        conflicts=set(component[0][1])
        # Two normalized reciprocal links can share a conflicting raw edge.
        # Evaluate the complete connected component, never greedily delete.
        changed=True
        while changed:
            changed=False
            for row in pending[:]:
                if conflicts & row[1]:
                    component.append(row); conflicts.update(row[1]); pending.remove(row); changed=True
        if all(rank<=policy["rank"] and loss<=policy["loss"] and score>=policy["rawFloor"]
               and margin>policy["normMargin"] and old_margin<=policy["weakRawMargin"]
               and contradiction < -policy["normContradiction"]
               for (_,rank,loss,score,margin,_),_,old_margin,contradiction in component):
            result.difference_update(conflicts)
            result.update(row[0][0] for row in component)
    return result


def replacement_grid():
    return [dict(rank=r,loss=l,rawFloor=f,normMargin=m,anchors=a,fraction=.15,
                 weakRawMargin=w,normContradiction=c)
            for r,l,f,m,a,w,c in product((2,3),(.015,.03,.06),(.75,.80),
                                         (.005,.015),(1,2),(.01,.025,.05),(.005,.015))]


def grid():
    return [dict(rank=r, loss=l, rawFloor=f, normMargin=m, anchors=a,
                 fraction=q, closedOnly=c)
            for r,l,f,m,a,q,c in product((2,3),(.005,.015,.03),(.75,.80,.85),
                                          (.0,.005,.015),(1,2),(.0,.25),(False,True))]


def get_cases(root, stage):
    import benchmark_paragraph_splits as old
    from prepare_boundary_bridge_panels import load_bundle, FRESH, OLD_BIBLE
    from prepare_bible_boundary_panels import load_panel
    variants, audit = load_bundle(root, "dev" if stage == "development" else "fresh")
    panels, audits = {}, {"variants": audit}
    names = OLD_BIBLE if stage == "development" else FRESH
    for name in names:
        if stage == "development":
            a,b,source = load_panel(root,name)
            audits[name] = source
        else:
            a,b = variants[name]
        c,d = variants[name+"-norm"]
        if ([r for r,_ in a] != [r for r,_ in c]
                or [r for r,_ in b] != [r for r,_ in d]):
            raise ValueError("Raw and normalized reference order mismatch")
        panels[name] = (a,b,c,d)
    cases = {}
    def add(name,a,b,c,d,ii,jj,negative=False):
        aa,bb,cc,dd = ([pool[i] for i in indices]
                        for pool,indices in ((a,ii),(b,jj),(c,ii),(d,jj)))
        if negative:
            bb = [(frozenset("other:"+r for r in refs),v) for refs,v in bb]
        cases[name] = (aa,bb,evidence(unit_cosine(aa,bb),unit_cosine(cc,dd)))
    for name,(a,b,c,d) in panels.items():
        ii,jj=list(range(len(a))),list(range(len(b)))
        for suffix,si,tj in (("intact",ii,jj),("sourceOmissions",ii[1:],jj),
                             ("targetOmissions",ii,jj[1:]),("bothStaggered",ii[1:],jj[:-1]),
                             ("disjointForward",ii[:len(ii)//2],jj[-(len(jj)//2):]),
                             ("disjointReverse",ii[-(len(ii)//2):],jj[:len(jj)//2]),
                             ("reversedTarget",ii,jj[::-1])):
            add(name+"/"+suffix,a,b,c,d,si,tj)
    for x,(a,_,c,_) in panels.items():
        for y,(_,b,_,d) in panels.items():
            if x != y:
                add("cross-work/"+x+"-"+y,a,b,c,d,list(range(len(a))),list(range(len(b))),True)
    return cases,audits


def score(cases, policy, *, replace=False):
    import benchmark_paragraph_splits as old
    rows = {}
    for name,(a,b,e) in cases.items():
        edges=replace_weak(e,policy) if replace else rescue(e,policy)
        gold={(i,j) for i,(r,_) in enumerate(a) for j,(s,_) in enumerate(b) if r&s}
        norm_only=e[1]-e[0]
        unoccupied={record[0] for record in e[4]}
        rows[name] = dict(raw=old.metrics(e[0],a,b),normalized=old.metrics(e[1],a,b),
                          rescued=old.metrics(edges,a,b),sharedAnchors=e[2],
                          addedCorrect=len((edges-e[0])&gold),
                          addedWrong=len((edges-e[0])-gold),
                          lostCorrect=len((e[0]-edges)&gold),
                          removedWrong=len((e[0]-edges)-gold),
                          normalizedOnlyGold=len(norm_only&gold),
                          normalizedOnlyWrong=len(norm_only-gold),
                          blockedByRawEndpointsGold=len((norm_only-unoccupied)&gold),
                          unoccupiedCandidateGold=len(unoccupied&gold))
    return rows


def main():
    from benchmark_paragraph_splits import totals, digest
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("stage",choices=("development","replay"))
    p.add_argument("root",type=Path)
    p.add_argument("--development-receipt",type=Path)
    p.add_argument("--replace-weak",action="store_true",help="Separate replacement experiment")
    args=p.parse_args()
    cases,audits=get_cases(args.root,args.stage)
    options=replacement_grid() if args.replace_weak else grid()
    rule=REPLACE_RULE if args.replace_weak else RULE
    choice=None; extras={}
    if args.stage=="development":
        if args.development_receipt:
            p.error("Development cannot consume a receipt")
        best=0; eligible=0
        for pol in options:
            rows=score(cases,pol,replace=args.replace_weak)
            if all(r["addedWrong"]==0 and r["lostCorrect"]==0 for r in rows.values()):
                eligible+=1
                correct=sum(r["addedCorrect"] for r in rows.values())
                if correct>best:
                    best,choice=correct,pol
        extras["eligiblePolicies"]=eligible
    else:
        if not args.development_receipt:
            p.error("Replay requires frozen development receipt")
        raw=args.development_receipt.read_bytes();dev=json.loads(raw)
        if (dev["stage"]!="development" or dev["rule"]!=rule
                or dev["gridSize"]!=len(options) or not dev["strictSafety"]
                or dev["selected"] not in [None,*options]):
            raise ValueError("Invalid frozen selection")
        # Require the exact prior pinned caches, not an arbitrary claimed
        # training receipt. Reconstruct the audit before accepting a policy.
        _, expected=get_cases(args.root,"development")
        if dev["audits"]!=expected:
            raise ValueError("Development provenance mismatch")
        choice=dev["selected"]
        extras["developmentReceiptSha256"]=digest(raw)
    rows=score(cases,choice,replace=args.replace_weak)
    print(json.dumps(dict(stage=args.stage,rule=rule,gridSize=len(options),
        selected=choice,audits=audits,**extras,
        **{k:totals({name:r[k] for name,r in rows.items()}) for k in ("raw","normalized","rescued")},
        addedCorrect=sum(r["addedCorrect"] for r in rows.values()),
        addedWrong=sum(r["addedWrong"] for r in rows.values()),
        lostCorrect=sum(r["lostCorrect"] for r in rows.values()),
        removedWrong=sum(r["removedWrong"] for r in rows.values()),
        **{k:sum(r[k] for r in rows.values()) for k in ("normalizedOnlyGold",
            "normalizedOnlyWrong","blockedByRawEndpointsGold","unoccupiedCandidateGold")},
        strictSafety=all(r["addedWrong"]==0 and r["lostCorrect"]==0 for r in rows.values()),
        qualifies=False,readerPromotion=False,scenarios=rows),indent=2))


if __name__=="__main__":
    main()
