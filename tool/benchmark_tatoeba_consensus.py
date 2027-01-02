"""Independent confirmation of two-prompt residual evidence on Tatoeba.

Only development vectors enter policy selection; confirmation uses fresh
sentence IDs disjoint from both previous panels. Existing baseline edges
are retained. Wrong-reference counts are not human-adjudicated negatives.
"""
import argparse
import json
from pathlib import Path
import numpy as np
from benchmark_tatoeba_retrieval import MODEL, INPUTS, load, digest, csls, mutual, scenarios, metrics, summarize, safe

RULE = ("Retain query/query reciprocal CSLS k10 baseline exactly; add one round of residual "
        "reciprocal links supported by two E5 prompt views. Choose on original development only, "
        "subject to ZERO added wrong-reference or absent-direction edges in each scenario and language. "
        "Maximize extra correct count with stable grid ties. Confirmation uses new disjoint rows; "
        "no refit, no production promotion and no claim baseline false positives are removed.")


def grid():
    return [{"rawFloor": f, "margin": m, "maxOriginalRank": r, "mode": mode}
            for f in (.72,.76,.80,.84,.88,.92)
            for m in (0.,.005,.01,.02,.04)
            for r in (2,3,5)
            for mode in ("bothResidual","passageFull","passageResidual")]


def fusion_grid():
    return [{"mode":"fusion","queryWeight":w,"rawFloor":f,"margin":m}
            for w in (0.,.25,.5,.75,1.) for f in (-1.,.65,.72,.76,.80,.84,.88)
            for m in (0.,.005,.01,.02,.04)]


def cases(query, passage):
    if query.keys()!=passage.keys():
        raise ValueError("Different prompt panels")
    result={}
    for l,a in query.items():
        b=passage[l]
        if a.shape!=b.shape:
            raise ValueError("Different prompt matrix shapes")
        for name,ii,jj in scenarios(a.shape[0]):
            q,p=a[np.ix_(ii,jj)],b[np.ix_(ii,jj)]
            qs,ps=csls(q),csls(p)
            base=mutual(qs)
            result[f"{l}/{name}"]=(q,p,qs,ps,base,ii,jj)
    return result


def extension(q,p,qs,ps,base,policy):
    if policy["mode"]=="fusion":
        w=policy["queryWeight"]
        combined=w*qs+(1-w)*ps
        raw=w*q+(1-w)*p
        return {e for e in mutual(combined,policy["margin"]) if raw[e]>=policy["rawFloor"]}
    used_i,used_j={i for i,j in base},{j for i,j in base}
    ii=[i for i in range(q.shape[0]) if i not in used_i]
    jj=[j for j in range(q.shape[1]) if j not in used_j]
    if min(len(ii),len(jj))<2:
        return base
    m=policy["margin"]
    def residual(matrix):
        return {(ii[i],jj[j]) for i,j in mutual(matrix[np.ix_(ii,jj)],m)}
    if policy["mode"]=="bothResidual":
        possible=residual(qs)&residual(ps)
    elif policy["mode"]=="passageFull":
        possible={(i,j) for i,j in mutual(ps,m) if i in ii and j in jj}
    elif policy["mode"]=="passageResidual":
        possible=residual(ps)
    else:
        raise ValueError("Unknown consensus mode")
    result=set(base)
    for i,j in possible:
        rank=max(int((v[i,:]>=v[i,j]).sum()) for v in (qs,ps))
        rank=max(rank,*(int((v[:,j]>=v[i,j]).sum()) for v in (qs,ps)))
        if min(q[i,j],p[i,j])>=policy["rawFloor"] and rank<=policy["maxOriginalRank"]:
            result.add((i,j))
    return result


def score(rows,policy):
    return {k:metrics(base if policy is None else extension(q,p,qs,ps,base,policy),ii,jj)
            for k,(q,p,qs,ps,base,ii,jj) in rows.items()}


def choose(rows,baseline,options):
    chosen=None; best=None; eligible=0
    for p in options:
        result=score(rows,p)
        if not safe(result,baseline,relative_only=True):
            continue
        eligible+=1
        m=summarize(result)
        if best is None or m["correct"]>best:
            chosen,best=p,m["correct"]
    return chosen,eligible


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("split",choices=("development","confirmation"))
    p.add_argument("input")
    p.add_argument("query_vectors")
    p.add_argument("passage_vectors")
    p.add_argument("--development-receipt")
    p.add_argument("--fusion",action="store_true",help="Separate two-prompt fusion diagnostic")
    args=p.parse_args()
    options=fusion_grid() if args.fusion else grid()
    rule=("Separate weighted query/passage CSLS fusion diagnostic. Reciprocal top-one with strict margin and weighted raw cosine floor. "
          "Development-only selection; no case may increase wrong-reference or absent-direction edges over query baseline. "
          "Maximize correct edges with stable ties. No qualification refit or production promotion." if args.fusion else RULE)
    q,qa=load(args.split,args.input,args.query_vectors)
    pv,pa=load(args.split,args.input,args.passage_vectors,prompt="passage: ")
    rows=cases(q,pv);baseline=score(rows,None)
    if args.split=="development":
        if args.development_receipt:
            raise ValueError("Development cannot read a confirmation receipt")
        policy,n=choose(rows,baseline,options)
        frozen={"gridSize":len(options),"eligiblePolicies":n,"selected":policy}
    else:
        if not args.development_receipt:
            raise ValueError("Missing frozen development receipt")
        raw=Path(args.development_receipt).read_bytes();dev=json.loads(raw)
        if (dev["split"]!="development" or dev["rule"]!=rule or dev["modelSha256"]!=MODEL
            or dev["inputSha256"]!=INPUTS["development"] or dev["gridSize"]!=len(options)):
            raise ValueError("Wrong development receipt")
        policy=dev["selected"]
        if policy is not None and policy not in options:
            raise ValueError("Policy outside grid")
        frozen={"selected":policy,"developmentReceiptSha256":digest(raw)}
    selected=score(rows,policy);bs,ss=summarize(baseline),summarize(selected)
    out={"split":args.split,"rule":rule,"modelSha256":MODEL,**qa,
         "passageVectorSha256":pa["vectorSha256"],"passageUniqueVectors":pa["uniqueVectors"],**frozen,
         "baseline":bs,"selectedSummary":ss,"safetyPassed":safe(selected,baseline,relative_only=True),
         "strictRecallGain":ss["correct"]>bs["correct"],
         "qualifies":False,"scenarios":{k:{"baseline":baseline[k],"selected":selected[k]} for k in rows}}
    print(json.dumps(out,indent=2,allow_nan=False))


if __name__=="__main__":
    main()
