"""Full-document confirmation of the frozen CES lexical policy.

Post-observation protocol: evaluate every covered group in a new book,
without clipping; mixed/absent cross-work controls in both directions.
No threshold refitting. Exact duplicate text endpoints are excluded
from additional proposals, never from baseline or evaluation.
"""
import argparse
from collections import defaultdict
from bisect import bisect_left
import math
from hashlib import sha256
import json
from pathlib import Path

import numpy as np

from benchmark_ces_lexical_residual import (
    TRAIN, DEV, FRESH, LIMIT, PINS, REVISION, RULE, read_work, train, norm,
    terms, evidence, reciprocal, clip, report, require, grid,
)

WORK="DuCoteDeChezSwann"
CONFIRM_PINS={
    "DuCoteDeChezSwann_EN-FR/cut_DuCoteDeChezSwann_en.xml": "1a52326730fac8779269194ce8b86ff04ba9b555",
    "DuCoteDeChezSwann_EN-FR/cut_DuCoteDeChezSwann_fr.xml": "3a2f23d925c038ac347212ff13fe8269d481e417",
    "DuCoteDeChezSwann_EN-FR/DuCoteDeChezSwann_sent_align_en-fr.xml": "8bdbc9adc5005d85e3325a3e3bba4356273b83a6"
}
CONFIRM_RULE="No refit; complete CES document, bidirectional intact/mixed/absent controls; no new additions touching exact duplicated training/prior query unit text."


def known_texts(corpus):
    prior={norm(t) for w in DEV+FRESH for side in corpus[w][0] for t in side[:LIMIT]}
    seen=set(prior)
    for w in TRAIN:
        docs,groups,_=corpus[w]
        for a,b in groups:
            if not a or not b:
                continue
            texts={norm(docs[i][j]) for i, ids in enumerate((a,b)) for j in ids}
            if not texts & prior:
                seen.update(texts)
    return seen


def sparse_score(a,b,table,surface=False):
    """Skip mathematically zero term-pair cells, retain exact original scorer."""
    ix=defaultdict(set)
    for j,words in enumerate(b):
        for t in words:
            ix[t].add(j)
    s=np.zeros((len(a),len(b)))
    c=np.zeros(s.shape,dtype=int)
    for i,words in enumerate(a):
        js=set()
        for t in words:
            js.update(ix[t])
            if not surface:
                for u in table.get(t,{}):
                    js.update(ix[u])
        for j in js:
            s[i,j],c[i,j],_,_=evidence(words,b[j],table,surface)
    return s,c


def parent_support(base, bounds, source_length):
    """Order-consistent strict baseline anchors in each candidate parent.
    Parent boundaries are candidate metadata, not reference alignment IDs.
    """
    out=[]
    lo=0
    for hi in bounds:
        tails=[]
        for i,j in sorted((i,j) for i,j in base if lo<=j<hi):
            at=bisect_left(tails,j)
            if at==len(tails):
                tails.append(j)
            else:
                tails[at]=j
        minimum=max(3,math.ceil(.02*min(source_length,hi-lo)))
        out.append(dict(start=lo,end=hi,anchors=len(tails),minimum=minimum,accepted=len(tails)>=minimum))
        lo=hi
    return out


def candidate_cases(corpus, book, table, fresh_decoys=False, parent_decoys=False):
    known=known_texts(corpus)
    docs,groups,_=book
    # Two pre-existing authors serve as negatives; no other new work is used
    # to adapt the rule. All fresh source/target sentences are evaluated.
    lo=LIMIT if fresh_decoys else 0
    specs=([(w,2*LIMIT,3*LIMIT) for w in FRESH[:2]]+[(FRESH[2],LIMIT,2*LIMIT)]
           if parent_decoys else [(w,lo,lo+LIMIT) for w in FRESH[:2]])
    decoy_segments=[[corpus[w][0][i][start:end] for w,start,end in specs] for i in (0,1)]
    decoy_docs=[sum(parts,[]) for parts in decoy_segments]
    a,b=[list(map(terms,d)) for d in docs]
    x,y=[list(map(terms,d)) for d in decoy_docs]
    true=sparse_score(a,b,table)+sparse_score(a,b,{},True)
    ar=sparse_score(a,y,table)+sparse_score(a,y,{},True)
    br=sparse_score(x,b,table)+sparse_score(x,b,{},True)
    reverse=defaultdict(dict)
    for u,p in table.items():
        for v,w in p.items():
            reverse[v][u]=w
    out=[]
    for d in (0,1):
        src,tgt=(a,b) if d==0 else (b,a)
        decoys=y if d==0 else x
        mapping=groups if d==0 else [(v,u) for u,v in groups]
        gold,unknown,null,closed=clip(mapping,(len(src),len(tgt)))
        require(not any(unknown),"Complete document has clipped gold")
        t=true if d==0 else tuple(v.T for v in true)
        n=ar if d==0 else tuple(v.T for v in br)
        bad_src={i for i,v in enumerate(docs[d]) if norm(v) in known}
        for label,target,raw,truth in (("intact",tgt,t,True),("absent",decoys,n,False),
                                     ("mixed",tgt+decoys,tuple(np.concatenate(pair,axis=1) for pair in zip(t,n)),True)):
            s,c,x0,y0=raw
            base=reciprocal(x0,y0,.10,.01,2)
            target_text=(docs[1-d] if label=="intact" else decoy_docs[1-d] if label=="absent"
                         else docs[1-d]+decoy_docs[1-d])
            bad_dst={j for j,v in enumerate(target_text) if norm(v) in known}
            # Guard new proposals, not the baseline. Keep the true rankings:
            # do not rematch if an exact duplicate would have won.
            eligible=reciprocal(s,c,0.,0.,1)
            blocked={(i,j) for i,j in eligible if i in bad_src or j in bad_dst}
            sizes=([len(tgt)] if label=="intact" else [len(s) for s in decoy_segments[1-d]]
                   if label=="absent" else [len(tgt)]+[len(s) for s in decoy_segments[1-d]])
            bounds=np.cumsum(sizes).tolist()
            support=parent_support(base,bounds,len(src)) if parent_decoys else []
            parent_blocked={(i,j) for i,j in eligible if any(
                not p["accepted"] and p["start"]<=j<p["end"] for p in support)}
            # Use explicit post-score veto in evaluator; never modify score matrix.
            out.append(dict(id=f"{d}:{label}",a=src,b=target,scores=s,counts=c,base=base,
                            gold=gold if truth else set(),unknown=unknown if truth else (set(),set()),
                            null=null if truth else (set(),set()),closed=closed if truth else set(),
                            table=table if d==0 else reverse,mixed=label=="mixed",targetLength=len(tgt),
                            blocked=blocked, parentBlocked=parent_blocked,parentAudit=support,
                            duplicateSource=len(bad_src),duplicateTarget=len(bad_dst)))
    return out


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sources",type=Path)
    parser.add_argument("development",type=Path)
    parser.add_argument("qualification",type=Path)
    modes=parser.add_mutually_exclusive_group()
    modes.add_argument("--fresh-decoys",action="store_true",help="Post-observation replay on disjoint decoy passages")
    modes.add_argument("--parent-decoys",action="store_true",help="Frozen parent gate on further disjoint decoy passages")
    args=parser.parse_args()
    dr=args.development.read_bytes();qr=args.qualification.read_bytes()
    dev,q=map(json.loads,(dr,qr))
    require(dev["mode"]=="development" and q["mode"]=="qualification" and
            q["developmentSha256"]==sha256(dr).hexdigest() and dev["policy"]==q["policy"] and
            dev["rule"]==q["rule"]==RULE and dev["totals"]["safe"],"Wrong frozen receipts")
    p=tuple(dev["policy"])
    require(p in grid() and not p[3],"Expected frozen non-split policy")
    corpus={w:read_work(args.sources,w,PINS) for w in TRAIN+DEV+FRESH}
    table,audit=train(corpus)
    require(audit==dev["training"]==q["training"] and dev["sources"]==q["sources"]==
            {w:corpus[w][2] for w in corpus},"Changed original training or sources")
    book=read_work(args.sources,WORK,CONFIRM_PINS)
    rows=candidate_cases(corpus,book,table,args.fresh_decoys,args.parent_decoys)
    # Unchanged frozen rule, with/without deterministic duplicate veto.
    raw=report([dict(c,blocked=set()) for c in rows],p)
    guarded=report(rows,p)
    parent_extra={}
    if args.parent_decoys:
        parent=report([dict(c,blocked=c["blocked"]|c["parentBlocked"]) for c in rows],p)
        parent_extra=dict(parentGate="At least max(3,ceil(.02*min(source units,target parent units))) monotone surface baseline anchors; never rerank or remove old links",
                          parentAudit=[dict(case=c["id"],parents=c["parentAudit"]) for c in rows],
                          parentDecoyRanges=[[w,192,288] for w in FRESH[:2]]+[[FRESH[2],96,192]],
                          parentGuarded=parent)
    print(json.dumps(dict(schema="ces-lexical-full-confirmation-v1",revision=REVISION,rule=CONFIRM_RULE,
                          developmentSha256=sha256(dr).hexdigest(),qualificationSha256=sha256(qr).hexdigest(),
                          work=WORK,source=book[2],units=list(map(len,book[0])),groups=len(book[1]),
                          decoyRange=None if args.parent_decoys else [LIMIT,2*LIMIT] if args.fresh_decoys else [0,LIMIT],
                          postObservationDecoyReplay=args.fresh_decoys or args.parent_decoys,
                          selected=p,training=audit,
                          duplicateAudit=[dict(case=c["id"],source=c["duplicateSource"],target=c["duplicateTarget"])
                                          for c in rows],
                          unguarded=raw,guarded=guarded,
                          confirmed=not (args.fresh_decoys or args.parent_decoys) and guarded["totals"]["safe"] and guarded["totals"]["addedCorrect"]>0,
                          readerPromotion=False,**parent_extra),indent=2))


if __name__=="__main__":
    main()
