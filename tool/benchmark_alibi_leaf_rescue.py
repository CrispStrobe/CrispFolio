"""Independent MiniLM-first residual rescue after the frozen two-view guard.

A second proposal route, not a threshold relaxation of E5. Candidate needs
MiniLM bracket geometry and independent E5 score/order evidence. Guarded and
raw baseline links are immutable; no proposal becomes an anchor. Selection
uses Perrault original and stressed cases only. Later ALIBI is a replay.
"""
import argparse
from collections import Counter, defaultdict
from itertools import product
import json
from pathlib import Path

import numpy as np

from benchmark_alibi_semantic_residual import MODEL_PINS, DEVELOPMENT, QUALIFICATION, digest, encode, strict, proposal_features
from benchmark_alibi_natural_leaves import load_leaves, all_views, make_cases
from benchmark_alibi_leaf_corroboration import (
    MINILM_PINS, ORIGINAL, cached, encode_minilm, lexical_table, features,
    accept, stressed_cases, parent_ranges, parent_order, evaluate,
)
from benchmark_ces_lexical_residual import norm, require

GRID=tuple(product((2,3),(.4,.55,.7),(.02,.05),(.80,.84,.88),(.01,.025,.05),('e5','both')))


def rescue_features(c,views,e5,mini,guard_policy):
    w,g,d=c['w'],c['gid'],c['d'];src=views[w][g][d]
    tx=[[views[v][chunk][1-d][k][j] for v,chunk,j in c['labels']] for k in (0,1)]
    raw=np.asarray([e5[s] for s in src[0]])@np.asarray([e5[s] for s in tx[0]]).T
    ctx=np.asarray([e5[s] for s in src[1]])@np.asarray([e5[s] for s in tx[1]]).T
    comb=.65*raw+.35*ctx
    x=np.asarray([mini[s] for s in src[0]]);y=np.asarray([mini[s] for s in tx[0]])
    ms=x@y.T;mask=(np.linalg.norm(x,axis=1)>.5)[:,None]&(np.linalg.norm(y,axis=1)>.5)[None,:]
    ms=np.where(mask,ms,-2.);bounds=parent_ranges(c['labels'])
    parent={}
    for lo,hi in bounds:
        a,_=parent_order(raw[:,lo:hi]);b,_=parent_order(ctx[:,lo:hi]);m,_=parent_order(ms[:,lo:hi]);
        for j in range(lo,hi):parent[j]=(a or b,m)
    immutable=c['base']|{f['edge'] for f in c['guard'] if accept(f,guard_policy)}
    a_used={i for i,j in immutable};b_used={j for i,j in immutable}
    proposals=[]
    # MiniLM-only adjusted winner; E5 anchors remain the original raw base.
    for i,j,span,dist,score,deficit,margin in proposal_features(ms,bounds,c['base']):
        if i in a_used or j in b_used or i in c['veto'][0] or j in c['veto'][1]:continue
        e5score=float(comb[i,j]);e5def=max(float(comb[i].max()-e5score),float(comb[:,j].max()-e5score))
        if dist>.10 or margin<.015 or not mask[i,j]:continue
        proposals.append((i,j,span,score,deficit,e5score,e5def,*parent[j]))
    return proposals


def rescue_edges(feats,policy):
    if policy is None:return set()
    span,mfloor,mdef,efloor,edef,parent=policy
    edges=[(i,j) for i,j,s,r,d,e,f,ep,mp in feats if s<=span and r>=mfloor and d<=mdef and e>=efloor and f<=edef and ep and (parent!='both' or mp)]
    a=Counter(i for i,j in edges);b=Counter(j for i,j in edges)
    return {(i,j) for i,j in edges if a[i]==b[j]==1}


def adjudicate(c,edge,records):
    i,j=edge;v,h,k=c['labels'][j];w,g,d=c['w'],c['gid'],c['d']
    return (v,h)==(w,g) and records[w][0][g][d][i][2]==records[v][0][h][1-d][k][2]


def report(cases,records,policy,detail=False):
    t=Counter();per=defaultdict(Counter);unique=set();multi=set();changes=[]
    for c in cases:
        e=rescue_edges(c['rescue'],policy);row=Counter()
        for i,j in sorted(e):
            good=c['rescueTruth'][i,j];v,h,k=c['labels'][j]
            row['newCorrect' if good else 'newWrong']+=1
            if good:
                key=(c['w'],c['gid'],i,k) if c['d']==0 else (c['w'],c['gid'],k,i);unique.add(key)
                if i in c['multi']:multi.add(key)
            if detail:changes.append([c['w'],c['gid'],c['d'],c['name'],i,v,h,k,good])
        t.update(row);per[c['w']].update(row)
    totals=dict(newCorrect=t['newCorrect'],newWrong=t['newWrong'],newUnknown=0,lostCorrect=0,uniqueCorrect=len(unique),uniqueMultiTokenSource=len(multi),safe=not t['newWrong'])
    return dict(totals=totals,perWork={w:dict(r) for w,r in per.items()},changes=changes) if detail else totals


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('stage',choices=('development','replay'));p.add_argument('source',type=Path);p.add_argument('e5',type=Path);p.add_argument('minilm',type=Path);p.add_argument('cache',type=Path);p.add_argument('guard',type=Path);p.add_argument('--frozen',type=Path);p.add_argument('--threads',type=int,default=4);args=p.parse_args()
    q=args.stage=='replay';works=DEVELOPMENT+QUALIFICATION if q else DEVELOPMENT
    raw=args.guard.read_bytes();guard=json.loads(raw);require(guard['stage']=='development' and guard['minilmPins']==MINILM_PINS and guard['e5Pins']==MODEL_PINS and tuple(guard['originalPolicy'])==ORIGINAL,'Changed guard')
    gp=guard['selected']['neural'];require(gp is not None,'No selected guard')
    fr=None
    if q:
        require(args.frozen is not None,'Freeze development first');fraw=args.frozen.read_bytes();fr=json.loads(fraw);require(fr['stage']=='development' and fr['guardSha256']==digest(raw),'Wrong freeze')
    records={w:load_leaves(args.source,w) for w in works};views=all_views(records)
    strings=list(dict.fromkeys(t for w in works for g in views[w].values() for side in g for layer in side for t in layer));raw_strings=list(dict.fromkeys(t for w in works for g in views[w].values() for side in g for t in side[0]))
    e5,ea=cached(strings,args.e5,MODEL_PINS,encode,args.cache,args.threads);mini,ma=cached(raw_strings,args.minilm,MINILM_PINS,encode_minilm,args.cache,args.threads)
    seen={norm(t) for w in DEVELOPMENT for g in views[w].values() for side in g for t in side[0]} if q else set();table,_=lexical_table(args.source)
    original=list(make_cases(records,views,e5,QUALIFICATION if q else DEVELOPMENT,seen));stress=list(stressed_cases(original,records,views,e5,seen));cases=original+stress
    for c in cases:
        c['guard']=features(c,views,e5,mini,table);c['rescue']=rescue_features(c,views,e5,mini,gp);c['rescueTruth']={(i,j):adjudicate(c,(i,j),records) for i,j,*_ in c['rescue']}
    rows=None
    if q:policy=fr['selected']
    else:
        rows=[dict(policy=p,totals=report(cases,records,p)) for p in GRID];eligible=[r for r in rows if r['totals']['safe'] and r['totals']['newCorrect']]
        winner=max(eligible,key=lambda r:(r['totals']['uniqueCorrect'],r['totals']['newCorrect'],-r['policy'][0],r['policy'][1],-r['policy'][2],r['policy'][3],-r['policy'][4],r['policy'][5]=='both')) if eligible else None;policy=winner['policy'] if winner else None
    result=dict(stage=args.stage,guardSha256=digest(raw),guardPolicy=gp,e5Pins=MODEL_PINS,minilmPins=MINILM_PINS,selected=policy,grid=rows,readerPromotion=False,
                guardedOriginal=evaluate(original,gp),guardedStress=evaluate(stress,gp),original=report(original,records,policy,True),stress=report(stress,records,policy,True),encodings=dict(e5=ea,minilm=ma))
    if q:result['frozenSha256']=digest(fraw)
    print(json.dumps(result,indent=2,ensure_ascii=False))


if __name__=='__main__':main()
