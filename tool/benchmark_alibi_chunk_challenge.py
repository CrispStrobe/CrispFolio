"""Frozen semantic chunk policy on new deterministic omission/order stresses.

These are perturbations of already qualified witnesses, not fresh translators
or naturally omitted phrases. Preserve original IDs across edits for scoring.
"""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path

import numpy as np

from benchmark_alibi_semantic_residual import (
    REVISION, MODEL_PINS, MODEL_REVISION, DEVELOPMENT, QUALIFICATION,
    BASE, digest, load_work, make_panel, encode, strict, chain_fraction,
    proposal_features, proposed,
)
from benchmark_ces_lexical_residual import norm, require


def perturb(length, kind):
    ids=list(range(length))
    if kind=='sparse_omissions': return ids,[j for j in ids if j%7!=3]
    if kind=='missing_band': return ids,[j for j in ids if not length//3<=j<length//3+max(2,length//12)]
    if kind=='adjacent_swaps':
        target=ids.copy()
        for k in range(4,length-1,11):target[k],target[k+1]=target[k+1],target[k]
        return ids,target
    if kind=='same_work_absent':return ids[:length//2],ids[length//2:]
    raise ValueError('Unknown perturbation')


def challenge(records, panels, vectors, policy):
    seen={norm(s) for w in DEVELOPMENT for side in panels[w]['texts'] for s in side}
    out=[]; unique=set()
    for w in QUALIFICATION:
        p=panels[w]; n=len(p['texts'][0]); assert len(p['texts'][1])==n
        for d in (0,1):
            for kind in ('sparse_omissions','missing_band','adjacent_swaps','same_work_absent'):
                src,tgt=perturb(n,kind)
                for mixed in (False,True):
                    labels=[(w,j) for j in tgt];bounds=[(0,len(tgt))]
                    if mixed:
                        other=DEVELOPMENT[0];lo=len(labels);labels.extend((other,j) for j in range(len(panels[other]['texts'][1-d])));bounds.append((lo,len(labels)))
                    x=vectors[w][d][src];y=np.asarray([vectors[a][1-d][j] for a,j in labels])
                    scores=x@y.T
                    f,m,gate=BASE;support=[chain_fraction(scores[:,lo:hi]) for lo,hi in bounds]
                    base={(i,j) for i,j in strict(scores,f,m) if any(lo<=j<hi and s>=gate for (lo,hi),s in zip(bounds,support))}
                    feat=proposal_features(scores,bounds,base)
                    xt=[norm(p['texts'][d][i]) for i in src];yt=[norm(panels[a]['texts'][1-d][j]) for a,j in labels]
                    ca,cb=Counter(xt),Counter(yt)
                    veto=({i for i,s in enumerate(xt) if ca[s]>1 or s in seen},{j for j,s in enumerate(yt) if cb[s]>1 or s in seen})
                    additions=proposed(feat,base,veto,policy)
                    def ok(i,j):return labels[j]==(w,src[i])
                    before=sum(ok(*e) for e in base);good=[];wrong=[]
                    for i,j in sorted(additions):
                        t=labels[j];edge=[src[i],*t]
                        if ok(i,j):good.append(edge);unique.add((w,src[i]))
                        else:wrong.append(edge)
                    out.append(dict(work=w,direction=d,scenario=kind,mixed=mixed,gold=len(set(src)&set(tgt)),
                                    baselineCorrect=before,baselineWrong=len(base)-before,newCorrect=good,newWrong=wrong,newUnknown=[],lostCorrect=[]))
    totals=Counter();per=defaultdict(Counter)
    for r in out:
        t={k:r[k] for k in ('gold','baselineCorrect','baselineWrong')};t.update({k:len(r[k]) for k in ('newCorrect','newWrong','newUnknown','lostCorrect')})
        totals.update(t);per[r['scenario']].update(t)
    return dict(totals=dict(totals,uniqueCorrect=len(unique),safe=not totals['newWrong']),perScenario={k:dict(v) for k,v in per.items()},cases=out)


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('source',type=Path);p.add_argument('model',type=Path);p.add_argument('frozen',type=Path);p.add_argument('--threads',type=int,default=2);args=p.parse_args()
    raw=args.frozen.read_bytes();dev=json.loads(raw);require(dev['stage']=='development' and dev['modelPins']==MODEL_PINS and dev['revision']==REVISION and tuple(dev['baseline'])==BASE,'Bad frozen policy')
    policy=dev['results']['chunk']['selected'];works=DEVELOPMENT+QUALIFICATION
    records={w:load_work(args.source,w) for w in works};panels={w:make_panel(*records[w][:2],'chunk') for w in works}
    texts=list(dict.fromkeys(t for w in works for side in panels[w]['texts'] for t in side));v,audit=encode(texts,args.model,threads=args.threads);ix={s:i for i,s in enumerate(texts)}
    vectors={w:[v[[ix[t] for t in side]] for side in panels[w]['texts']] for w in works}
    r=challenge(records,panels,vectors,policy)
    print(json.dumps(dict(revision=REVISION,modelRevision=MODEL_REVISION,modelPins=MODEL_PINS,frozenSha256=digest(raw),policy=policy,encoding=audit,report=r,readerPromotion=False),indent=2))


if __name__=='__main__':main()
