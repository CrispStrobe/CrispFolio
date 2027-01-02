"""Paired raw/normalized clause experiment with independent natural holdout.

Select only on the previous eight verse panels, including omission, ordering,
disjoint and unrelated-passage controls. Apply identical frozen policies to
nine unseen panels. Gold is passed only to evaluation, never the matcher.
"""
import argparse
from itertools import product
import json
from pathlib import Path
import numpy as np
import benchmark_paragraph_splits as old
import benchmark_boundary_bridge as bridge
from semantic_boundary_bridge import extend_bridges
from semantic_clause_boundary import (balanced,consensus_features,extend_consensus,
                                      span_matrix,clause_features,extend_clauses)
from prepare_clause_boundary_panels import load_bundle,AUDIT

ROOT=Path(__file__).parent.parent/"docs/benchmarks"
PREVIOUS=json.loads((ROOT/"boundary-bridge-development.json").read_text())["selected"]
RULE="Freeze raw/normalized consensus first, then short-span extensions, separately over the frozen raw prior and raw reciprocal baseline. Preserve each baseline. Each stage must add no wrong or absent edges in every development scenario; maximize correct gain then stable grid order. Clause gate requires the same prefix/suffix scale pair in both views, local contrast, opposite contrast, global competition, and common coarse anchors. Pre-register an additional conservative reciprocal consensus (two shared anchors, bracketed, raw loss <= .015, positive normalized margin >= .005) selected on the same development set. Qualification is one untouched source-audited panel set; no reader promotion."


def coarse(side):
    return [(r,v) for r,v,_,_ in side]


def subset(views,ii,jj,other=None):
    return {v:([views[v][0][i] for i in ii],
               [((frozenset("other:"+r for r in other[v][1][j][0]),*other[v][1][j][1:]) if other is not None else views[v][1][j]) for j in jj])
            for v in views}


def scenarios(panels):
    out={}
    for name,views in panels.items():
        na,nb=map(len,views["raw"]);a=list(range(na));b=list(range(nb))
        spec=dict(intact=(a,b),targetOmissions=(a,b[1:]),sourceOmissions=(a[1:],b),
            internalTarget=(a,[x for x in b if x%3!=1]),internalSource=([x for x in a if x%3!=1],b),
            disjoint=(a[:na//2],b[-(nb//2):]),disjointReverse=(a[-(na//2):],b[:nb//2]),
            reversedTarget=(a,b[::-1]),permutedTarget=(a,b[::2]+b[1::2]),permutedSource=(a[::2]+a[1::2],b))
        out.update({name+"/"+k:subset(views,ii,jj) for k,(ii,jj) in spec.items()})
    names=list(panels)
    for k,name in enumerate(names):
        other=names[(k+1)%len(names)]
        out[name+"/unrelated-"+other]=subset(panels[name],range(len(panels[name]["raw"][0])),range(len(panels[other]["raw"][1])),panels[other])
    return out


def prepare(views):
    mats={};bases={};priors={};spans={}
    for view,(a,b) in views.items():
        aa,bb=coarse(a),coarse(b)
        x=bridge.prepare(aa,bb)
        bases[view]=x[2];priors[view]=extend_bridges(x[2],x[3],x[4],PREVIOUS)
        mats[view]=balanced([v for _,v in aa],[v for _,v in bb])
        spans[view]=span_matrix([(h,t) for _,_,h,t in a],[(h,t) for _,_,h,t in b])
    a,b=map(coarse,views["raw"])
    common,cf=consensus_features(mats["raw"],mats["norm"],priors["raw"])
    _,rf=consensus_features(mats["raw"],mats["norm"],bases["raw"])
    sf=clause_features(mats["raw"],mats["norm"],spans["raw"],spans["norm"],common)
    return a,b,bases,priors,cf,sf,rf


def consensus_grid():
    return [dict(normMargin=m,rawLoss=l,rawCosine=c,anchors=a,bracket=b)
            for m,l,c,a,b in product((.0,.005,.015,.03),(.005,.015,.03,.06),(.72,.78,.84),(1,2,3),(True,False))]


def clause_grid():
    return [dict(rawCosine=rc,normCosine=nc,rawMargin=rm,normMargin=nm,
                 rawLoss=rl,normLoss=nl,rawOpposite=ro,normOpposite=no,geometry=g)
            for (rc,nc),rm,nm,(rl,nl),(ro,no),g in product(((.70,.75),(.75,.80),(.80,.84)),
                 (-.025,-.005,0.),(0.,.005,.015),((.02,.01),(.05,.025),(.08,.05)),
                 ((-.02,.005),(-.005,.015),(0.,.025)),
                 (["double"],["double","closed"],["double","closed","terminal"],["double","closed","terminal","weak"]))]


def score(cases,edges):
    return {k:old.metrics(edges[k],v[0],v[1]) for k,v in cases.items()}


def consensus(cases,policy,reciprocal=False):
    return {k:extend_consensus(v[2 if reciprocal else 3]["raw"],v[6 if reciprocal else 4],policy) for k,v in cases.items()}


def clauses(cases,previous,policy):
    return {k:extend_clauses(previous[k],v[5],policy) for k,v in cases.items()}


def select(cases,base,options,predict):
    before=score(cases,base);best=old.totals(before)["correct"];chosen=None;eligible=0
    # Cache individual scenario results, since many thresholds return the
    # same handful of links. Gold is evaluated after inference.
    cache={}
    for policy in options:
        edges=predict(policy);key=tuple(frozenset(v) for v in edges.values())
        if key not in cache:
            rows=score(cases,edges);cache[key]=(old.safe(rows,before),old.totals(rows)["correct"])
        safe,total=cache[key]
        if safe:
            eligible+=1
            if total>best:chosen,best=policy,total
    return chosen,eligible,len(cache)


def cross_counts(cases,predictions):
    out={}
    for k,(a,b,*_) in cases.items():
        if not k.endswith("/intact"):continue
        gold={(i,j) for i,(r,_) in enumerate(a) for j,(s,_) in enumerate(b)
              if any(x.startswith("cross") for x in r&s)}
        if gold:out[k]={"gold":len(gold),**{name:len(edges[k]&gold) for name,edges in predictions.items()}}
    return out


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("stage",choices=("dev","fresh"));p.add_argument("root",type=Path);p.add_argument("--development-receipt",type=Path);args=p.parse_args()
    panels,audit=load_bundle(args.root,args.stage)
    cases={k:prepare(v) for k,v in scenarios(panels).items()}
    options=consensus_grid();sp=clause_grid()
    strict=[p for p in options if p["anchors"]>=2 and p["bracket"] and p["rawLoss"]<=.015 and p["normMargin"]>=.005]
    pred={view+label:{k:v[i][view] for k,v in cases.items()}
          for view in ("raw","norm") for label,i in (("Reciprocal",2),("Previous",3))}
    result=dict(stage=args.stage,rule=RULE,audit=audit,sourceAuditSha256=old.digest(AUDIT.read_bytes()),
                previousPolicy=PREVIOUS,consensusGridSize=len(options),clauseGridSize=len(sp),strictGridSize=len(strict))
    if args.stage=="dev":
        if args.development_receipt:raise ValueError("Unexpected development receipt")
        cp,ce,cd=select(cases,pred["rawPrevious"],options,lambda p:consensus(cases,p))
        pred["consensus"]=consensus(cases,cp)
        bp,be,bd=select(cases,pred["consensus"],sp,lambda p:clauses(cases,pred["consensus"],p))
        rp,re,rd=select(cases,pred["rawReciprocal"],options,lambda p:consensus(cases,p,True))
        pred["reciprocalConsensus"]=consensus(cases,rp,True)
        tp,te,td=select(cases,pred["rawReciprocal"],strict,lambda p:consensus(cases,p,True))
        rb,rbe,rbd=select(cases,pred["reciprocalConsensus"],sp,lambda p:clauses(cases,pred["reciprocalConsensus"],p))
        result.update(consensusSelected=cp,clauseSelected=bp,consensusEligible=ce,clauseEligible=be,
                      consensusDistinctOutcomes=cd,clauseDistinctOutcomes=bd,
                      reciprocalConsensusSelected=rp,reciprocalClauseSelected=rb,
                      reciprocalConsensusEligible=re,reciprocalClauseEligible=rbe,
                      reciprocalConsensusDistinctOutcomes=rd,reciprocalClauseDistinctOutcomes=rbd,
                      strictSelected=tp,strictEligible=te,strictDistinctOutcomes=td)
    else:
        if not args.development_receipt:raise ValueError("Frozen development receipt required")
        d=args.development_receipt.read_bytes();dev=json.loads(d)
        if (dev["stage"]!="dev" or dev["rule"]!=RULE or dev["sourceAuditSha256"]!=result["sourceAuditSha256"]
            or dev["previousPolicy"]!=PREVIOUS or dev["consensusGridSize"]!=len(options) or dev["clauseGridSize"]!=len(sp)
            or dev["consensusSelected"] is not None and dev["consensusSelected"] not in options
            or dev["clauseSelected"] is not None and dev["clauseSelected"] not in sp
            or dev["reciprocalConsensusSelected"] is not None and dev["reciprocalConsensusSelected"] not in options
            or dev["reciprocalClauseSelected"] is not None and dev["reciprocalClauseSelected"] not in sp
            or dev["strictGridSize"]!=len(strict) or dev["strictSelected"] is not None and dev["strictSelected"] not in strict):
            raise ValueError("Wrong development policy")
        cp,bp=dev["consensusSelected"],dev["clauseSelected"]
        rp,rb=dev["reciprocalConsensusSelected"],dev["reciprocalClauseSelected"]
        tp=dev["strictSelected"]
        result.update(consensusSelected=cp,clauseSelected=bp,reciprocalConsensusSelected=rp,
                      reciprocalClauseSelected=rb,strictSelected=tp,developmentReceiptSha256=old.digest(d))
        pred["consensus"]=consensus(cases,cp)
        pred["reciprocalConsensus"]=consensus(cases,rp,True)
    pred["clause"]=clauses(cases,pred["consensus"],bp)
    pred["reciprocalClause"]=clauses(cases,pred["reciprocalConsensus"],rb)
    pred["strictConsensus"]=consensus(cases,tp,True)
    rows={name:score(cases,edges) for name,edges in pred.items()}
    result.update(scenarios=len(cases),totals={n:old.totals(r) for n,r in rows.items()},
        consensusSafety=old.safe(rows["consensus"],rows["rawPrevious"]),
        clauseSafety=old.safe(rows["clause"],rows["consensus"]),
        relativeReciprocalSafety=old.safe(rows["clause"],rows["rawReciprocal"]),
        reciprocalConsensusSafety=old.safe(rows["reciprocalConsensus"],rows["rawReciprocal"]),
        reciprocalClauseSafety=old.safe(rows["reciprocalClause"],rows["reciprocalConsensus"]),
        strictSafety=old.safe(rows["strictConsensus"],rows["rawReciprocal"]),
        normalizedSafety=old.safe(rows["normPrevious"],rows["rawPrevious"]),
        intactCrossEdges=cross_counts(cases,pred),rows=rows,readerPromotion=False)
    print(json.dumps(result,indent=2))


if __name__=="__main__":main()
