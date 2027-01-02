"""Frozen paired-block transfer from examined verse panels to four new works.

Source-audited structural references are evaluation only. Preserve reciprocal
or strict paired-consensus baseline; select only on previously examined
panels with synthetic splits/merges, omissions, permutations, and negatives.
Require exact zero added wrong links and zero lost correct links per case.
"""
import argparse
import json
from pathlib import Path
from itertools import product

import numpy as np

from benchmark_tatoeba_retrieval import MODEL, csls, mutual, digest, json_bytes
from benchmark_paragraph_splits import metrics, totals
from semantic_clause_boundary import balanced, consensus_features, extend_consensus
from semantic_paired_block import features, extend, grid
from prepare_paired_historical_panels import AUDIT
from benchmark_short_boundary_consensus import load_vectors

ROOT=Path(__file__).parent.parent/"docs"/"benchmarks"
CLAUSE=ROOT/"clause-boundary-development.json"
CLAUSE_AUDIT=ROOT/"clause-boundary-source-audit.json"
RULE=("Fixed prior broad and strict paired consensus; new raw/normalized "
      "complete 1:1, 1:2, 2:1 block agreement uses directional distinct "
      "window votes, full-pool competition and near shared ordered anchors. "
      "Preserve raw or prior strict baseline. Select on all previously scored "
      "17 verse panels only, including synthetic merges, omissions, "
      "permutation and all directed cross-panel negatives. Each development "
      "case must add zero wrong links and lose zero correct links relative "
      "to the predecessor AND raw reciprocal. Maximize incremental correct "
      "gain, stable grid ties. Freeze once, score four unseen historical "
      "works at structural level. No word/span gold or reader promotion.")


def prior_policy():
    raw=CLAUSE.read_bytes(); data=json.loads(raw)
    if (data["stage"]!="dev" or data["sourceAuditSha256"]!=digest(CLAUSE_AUDIT.read_bytes())
            or data["audit"]["modelSha256"]!=MODEL):
        raise ValueError("Unverified prior developed policy")
    return data["reciprocalConsensusSelected"],data["strictSelected"],digest(raw)


def dev_panels(root):
    from prepare_clause_boundary_panels import load_bundle
    out={};audits={}
    for stage in ("dev","fresh"):
        panels,audit=load_bundle(root,stage)
        if set(out)&set(panels):raise ValueError("Duplicate prior panel")
        out.update({name:{v:tuple([(r,a) for r,a,*_ in side] for side in sides)
                         for v,sides in views.items()} for name,views in panels.items()})
        audits[stage]=audit
    if len(out)!=17:raise ValueError("Unexpected development roster")
    return out,audits


def fresh_panels(root, audit_path=AUDIT):
    audit=json.loads(audit_path.read_text())
    manifest=(root/"encoding.json").read_bytes()
    units=(root/"units.json").read_bytes()
    if digest(manifest)!=audit["manifestSha256"] or digest(units)!=audit["unitsSha256"]:
        raise ValueError("Historical inputs don't match the pre-encoding audit")
    rows=json.loads(manifest)["pairs"]["windows"]["rows"]
    strings=[r["source"] for r in rows]
    if (len(strings)!=audit["uniqueWindows"] or len(set(strings))!=len(strings)
            or any(r["source"]!=r["target"] for r in rows)):
        raise ValueError("Invalid manifest identity")
    values,vector_sha=load_vectors(root/"vectors.jsonl",manifest,strings)
    data=json.loads(units)
    if set(data)!=set(audit["panels"]):raise ValueError("Unexpected panel roster")
    panels={}
    for name,sides in data.items():
        expected=[x[0] for x in audit["panels"][name]["referenceEdges"]]
        for lang in ("ar","la"):
            if [r["ref"] for r in sides[lang]]!=expected:
                raise ValueError("Unexpected structural references")
        panels[name]={v:tuple([(frozenset({r["ref"]}),np.stack([values[w] for w in r[v]]))
                                for r in sides[lang]] for lang in ("ar","la"))
                      for v in ("raw","norm")}
    return panels,dict(manifestSha256=digest(manifest),unitsSha256=digest(units),
        vectorSha256=vector_sha,modelSha256=MODEL,uniqueVectors=len(strings),
        truncatedVectors=0,sourceAuditSha256=digest(audit_path.read_bytes()))


def index(side, selector):
    """Combine contiguous input groups but retain independent memberships."""
    return [(frozenset().union(*(side[i][0] for i in ix)),
             np.vstack([side[i][1] for i in ix])) for ix in selector]


def one_by_one(ids):return [(i,) for i in ids]


def merged(ids,offset):
    out=[];k=0
    while k<len(ids):
        if k>=offset and (k-offset)%3==0 and k+1<len(ids) and ids[k+1]==ids[k]+1:
            out.append((ids[k],ids[k+1]));k+=2
        else:out.append((ids[k],));k+=1
    return out


def subset(views,ii,jj,other=None):
    a=views;b=views if other is None else other
    out={}
    for v in ("raw","norm"):
        x=index(a[v][0],ii);y=index(b[v][1],jj)
        if other is not None:
            y=[(frozenset("other:"+r for r in refs),vectors) for refs,vectors in y]
        out[v]=(x,y)
    return out


def scenarios(panels):
    for name,views in panels.items():
        n,m=map(len,views["raw"]);a=list(range(n));b=list(range(m))
        x,y=one_by_one(a),one_by_one(b)
        for label,ii,jj in (
            ("intact",x,y),("sourceInitialOmission",x[1:],y),
            ("targetInitialOmission",x,y[1:]),("sourceTerminalOmission",x[:-1],y),
            ("targetTerminalOmission",x,y[:-1]),
            ("internalSource",one_by_one(i for i in a if i%3!=1),y),
            ("internalTarget",x,one_by_one(j for j in b if j%3!=1)),
            ("bothStaggered",one_by_one(i for i in a if i%3!=1),one_by_one(j for j in b if j%3!=2)),
            ("disjointForward",x[:n//2],y[-(m//2):]),
            ("disjointReverse",x[-(n//2):],y[:m//2]),
            ("reverseTarget",x,y[::-1]),("permuteSource",x[::2]+x[1::2],y),
            ("sourceMerges",merged(a,0),y),("targetMerges",x,merged(b,1)),
            ("sourceMergeTargetOmission",merged(a,0),one_by_one(j for j in b if j%3!=2)),
            ("targetMergeSourceOmission",one_by_one(i for i in a if i%3!=1),merged(b,0)),
        ):
            if min(len(ii),len(jj))>=2:
                yield name+"/"+label,subset(views,ii,jj)
    for name in panels:
        for other in panels:
            if name==other:continue
            yield "cross/"+name+"/"+other,subset(panels[name],
                one_by_one(range(len(panels[name]["raw"][0]))),
                one_by_one(range(len(panels[other]["raw"][1]))),panels[other])


def prepare_case(views,policy,strict):
    ra,rb=views["raw"];na,nb=views["norm"]
    for raw,norm in ((ra,na),(rb,nb)):
        if [r for r,_ in raw]!=[r for r,_ in norm]:
            raise ValueError("Reference membership mismatch between views")
    rawa,rawb,norma,normb=([v for _,v in side] for side in (ra,rb,na,nb))
    r,n=balanced(rawa,rawb),balanced(norma,normb)
    base=mutual(csls(r));norm=mutual(csls(n))
    common,cf=consensus_features(r,n,base)
    broad=extend_consensus(base,cf,policy);tight=extend_consensus(base,cf,strict)
    raw_features=features(rawa,rawb,norma,normb,base,common)
    stack_features=features(rawa,rawb,norma,normb,tight,common)
    gold={(i,j) for i,(r,_) in enumerate(ra) for j,(s,_) in enumerate(rb) if r&s}
    return dict(a=ra,b=rb,gold=gold,raw=base,norm=norm,broad=broad,strict=tight,
                rawFeatures=raw_features,stackFeatures=stack_features)


def edge_delta(before,after,gold):
    return dict(addedCorrect=len((after-before)&gold),addedWrong=len((after-before)-gold),
                lostCorrect=len((before-after)&gold),removedWrong=len((before-after)-gold))


def safe(delta):return delta["addedWrong"]==delta["lostCorrect"]==0


def prediction(case,policy,stack=False):
    return extend(case["strict" if stack else "raw"],case["stackFeatures" if stack else "rawFeatures"],policy)


def choose(cases,options,stack=False):
    before="strict" if stack else "raw"
    best=0;selected=None;safe_count=0;outcomes={}
    for policy in options:
        edges={name:prediction(case,policy,stack) for name,case in cases.items()}
        key=tuple(frozenset(v) for v in edges.values())
        if key not in outcomes:
            increments=[edge_delta(case[before],edges[name],case["gold"]) for name,case in cases.items()]
            total=[edge_delta(case["raw"],edges[name],case["gold"]) for name,case in cases.items()]
            outcomes[key]=(all(safe(d) for d in increments+total),
                           sum(d["addedCorrect"] for d in increments))
        passed,gain=outcomes[key]
        if passed:
            safe_count+=1
            if gain>best:best,selected=gain,policy
    return selected,safe_count,len(outcomes)


METHODS=("raw","norm","broad","strict","pairedBlock","strictPlusBlock")
# Compact case rows: exact additions/removals relative to raw reciprocal,
# and separate incremental comparison to strict for the stacked variant.
FIELDS=("correct","false","absentSourceEdges","absentTargetEdges","splitCorrectEdges",
        "addedCorrect","addedWrong","lostCorrect","removedWrong")


def report(cases,selected_raw,selected_stack):
    per={};aggregate={k:{} for k in METHODS};deltas={k:[] for k in METHODS}
    incremental=[]
    for name,c in cases.items():
        predictions={k:c[k] for k in METHODS[:4]}
        predictions["pairedBlock"]=prediction(c,selected_raw)
        predictions["strictPlusBlock"]=prediction(c,selected_stack,True)
        rows={}
        for k,edges in predictions.items():
            m=metrics(edges,c["a"],c["b"]);aggregate[k][name]=m
            delta=edge_delta(c["raw"],edges,c["gold"]);deltas[k].append(delta)
            rows[k]=[m[x] if x in m else delta[x] for x in FIELDS]
        inc=edge_delta(c["strict"],predictions["strictPlusBlock"],c["gold"])
        incremental.append(inc)
        per[name]=[len(c["gold"]),aggregate["raw"][name]["splitGoldEdges"],
                   rows,[inc[x] for x in ("addedCorrect","addedWrong","lostCorrect","removedWrong")],
                   len(c["rawFeatures"]),len(c["stackFeatures"])]
    def summarize(ds):return {k:sum(d[k] for d in ds) for k in ds[0]}
    return dict(summary={k:totals(v) for k,v in aggregate.items()},
                exactDeltas={k:summarize(v) for k,v in deltas.items()},
                exactSafety={k:all(safe(d) for d in v) for k,v in deltas.items()},
                stackIncremental=summarize(incremental),
                stackIncrementalSafety=all(safe(d) for d in incremental),
                caseFields=list(FIELDS),
                caseLayout=["gold","splitGold","methods","stackIncrementalDelta","rawCandidateCount","stackCandidateCount"],
                stackDeltaFields=["addedCorrect","addedWrong","lostCorrect","removedWrong"],cases=per)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stage",choices=("development","qualification"))
    parser.add_argument("root",type=Path)
    parser.add_argument("--development-receipt",type=Path)
    parser.add_argument("--development-sha256",help="Exact frozen development receipt digest")
    args=parser.parse_args()
    broad,strict,prior_sha=prior_policy();options=grid()
    common=dict(rule=RULE,gridSize=len(options),priorDevelopmentSha256=prior_sha,
                priorBroad=broad,priorStrict=strict,
                historicalSourceAuditSha256=digest(AUDIT.read_bytes()))
    if args.stage=="development":
        if args.development_receipt or args.development_sha256:parser.error("Unexpected development receipt")
        panels,audit=dev_panels(args.root)
        cases={name:prepare_case(v,broad,strict) for name,v in scenarios(panels)}
        p,e,d=choose(cases,options);q,f,t=choose(cases,options,True)
        extra=dict(rawEligible=e,rawDistinctOutcomes=d,stackEligible=f,stackDistinctOutcomes=t)
    else:
        if not args.development_receipt or not args.development_sha256:
            parser.error("Missing frozen development receipt or exact SHA-256")
        frozen=args.development_receipt.read_bytes()
        if digest(frozen)!=args.development_sha256:
            raise ValueError("Frozen development digest mismatch")
        dev=json.loads(frozen)
        if (dev["stage"]!="development" or any(dev.get(k)!=v for k,v in common.items())
                or dev["selectedRaw"] not in [None,*options] or dev["selectedStack"] not in [None,*options]
                or not dev["exactSafety"]["pairedBlock"]
                or (dev["selectedStack"] is not None and
                    (not dev["exactSafety"]["strictPlusBlock"] or not dev["stackIncrementalSafety"]))):
            raise ValueError("Wrong or unsafe frozen development receipt")
        p,q=dev["selectedRaw"],dev["selectedStack"]
        panels,audit=fresh_panels(args.root)
        cases={name:prepare_case(v,broad,strict) for name,v in scenarios(panels)}
        extra=dict(developmentReceiptSha256=digest(frozen))
    result=report(cases,p,q)
    qualified={k:args.stage=="qualification" and result["exactSafety"][k]
                 and result["exactDeltas"][k]["addedCorrect"]>0 for k in METHODS[2:]}
    qualified["strictPlusBlockIncremental"]=bool(args.stage=="qualification"
        and result["exactSafety"]["strictPlusBlock"] and result["stackIncrementalSafety"]
        and result["stackIncremental"]["addedCorrect"]>0)
    print(json_bytes(dict(stage=args.stage,**common,audit=audit,panelIds=list(panels),
                         selectedRaw=p,selectedStack=q,**extra,**result,
                         qualified=qualified,readerPromotion=False)).decode())


if __name__=="__main__":
    main()
