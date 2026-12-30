#!/usr/bin/env python3
"""Second, explicitly separate development/confirmation after failed initial transfer."""
import argparse
import json
from itertools import product
import numpy as np
from pathlib import Path
from benchmark_parallel_robustness import read_inputs, views, feature_candidates, metrics, policies, extend
from benchmark_tatoeba_retrieval import MODEL,digest,mutual

RULE=("Treat initial development and failed qualification as examined development. "
      "Reuse the initial grid and add explicit pairwise consensus repairs using trimmed, centered, "
      "window-scaled and centroid views. Same per-scenario gates: no loss of correct links, "
      "no increase of wrong or absent-direction links, positive aggregate gain. "
      "Choose highest gain, then greatest wrong-edge reduction, then stable grid order. Freeze before scoring two new works. "
      "No reader-default promotion.")


PAIRS=(("trimmed","centered"),("trimmed","window-scaled"),("centroid","centered"),
       ("centroid","trimmed"))
def all_policies():
    margins=lambda name:(.02,.04,.06,.10) if name=="centered" else (0.,.002,.005,.01)
    return policies()+[
        dict(mode="pairRepair",pair=list(pair),floor=floor,firstMargin=a,
             secondMargin=b,anchors=anchors,overlap=overlap)
        for pair in PAIRS
        for floor,a,b,anchors,overlap in product((.65,.72,.78,.84),
            margins(pair[0]),margins(pair[1]),(2,3),(.25,.5))]

def examined_cases(manifest,vectors):
    out=[]
    for panel in manifest["panels"]:
        for name,(a,b) in panel["cases"].items():
            raw,mats=views(a,b,vectors)
            base,original=feature_candidates(raw,mats)
            extra={}
            for pair in PAIRS:
                edges=mutual(mats[pair[0]])&mutual(mats[pair[1]])
                features=[]
                for i,j in sorted(edges):
                    margins=[]
                    for key in pair:
                        x=mats[key]
                        margins.append(float(min(x[i,j]-np.delete(x[i],j).max(),
                                                 x[i,j]-np.delete(x[:,j],i).max())))
                    features.append(((i,j),float(raw[i,j]),*margins))
                extra[pair]=features
            out.append((dict(panel=panel["id"],scenario=name),a,b,base,original,extra,
                        metrics(a,b,base)))
    return out

def apply_repair(base,original,extra,policy,pool):
    if policy is None or policy["mode"]!="pairRepair":
        return extend(base,original,policy,pool)
    rows=extra[tuple(policy["pair"])]
    eligible={e for e,raw,a,b in rows if raw>=policy["floor"] and
              a>policy["firstMargin"] and b>policy["secondMargin"]}
    if len(eligible)<policy["anchors"] or len(eligible)/pool<policy["overlap"]:
        return set(base)
    aa={i for i,j in eligible};bb={j for i,j in eligible}
    return eligible|{(i,j) for i,j in base if i not in aa and j not in bb}

def evaluate_refinement(rows,policy):
    results=[]
    for r,a,b,base,original,extra,old in rows:
        new=metrics(a,b,apply_repair(base,original,extra,policy,min(len(a),len(b))))
        delta={k:new[k]-old[k] for k in ("correct","wrong","absentSource","absentTarget")}
        results.append((new,delta))
    safe=all(d["correct"]>=0 and d["wrong"]<=0 and d["absentSource"]<=0 and
             d["absentTarget"]<=0 for _,d in results)
    return safe,sum(d["correct"] for _,d in results),sum(d["wrong"] for _,d in results),results

def verified_examined(directory,cache,receipt_path,split):
    raw=Path(receipt_path).read_bytes();receipt=json.loads(raw)
    m,v,audit=read_inputs(Path(directory),Path(cache))
    if m["split"]!=split or receipt["split"]!=split or audit!=receipt["audit"] or \
            receipt["maxWindowsPerUnit"]!=3 or m["maxWindowsPerUnit"]!=3:
        raise ValueError("Examined source/cache/receipt mismatch")
    return examined_cases(m,v),digest(raw),audit


def detail(rows,policy):
    safe,gain,wrong,result=evaluate_refinement(rows,policy)
    return dict(safe=safe,gain=gain,results=[
        dict(panel=r["panel"],scenario=r["scenario"],baseline=old,
             repaired=new,delta=delta)
        for (r,_,_,_,_,_,old),(new,delta) in zip(rows,result)])


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("mode",choices=("refine","confirm"))
    p.add_argument("directory",type=Path);p.add_argument("cache",type=Path)
    p.add_argument("--receipt",type=Path,required=True)
    p.add_argument("--examined",nargs=3,metavar=("DIRECTORY","CACHE","RECEIPT"))
    args=p.parse_args()
    if args.mode=="refine":
        if not args.examined:raise ValueError("Need both examined sets")
        dev,dsha,da=verified_examined(args.directory,args.cache,args.receipt,"development")
        qual,qsha,qa=verified_examined(*args.examined,"qualification")
        q=json.loads(Path(args.examined[2]).read_bytes())
        if q["developmentReceiptSha256"]!=dsha or q["qualified"]:
            raise ValueError("Not the failed first qualification")
        rows=dev+qual
        eligible=[]
        for policy in all_policies():
            safe,gain,wrong,_=evaluate_refinement(rows,policy)
            if safe and gain>0:eligible.append((gain,-wrong,policy))
        selected=max(eligible,key=lambda v:(v[0],v[1]))[2] if eligible else None
        report=dict(split="refinement",originalDevelopmentSha256=dsha,
                    originalQualificationSha256=qsha,examinedAudits=[da,qa],
                    eligiblePolicies=len(eligible),selected=selected,
                    **detail(rows,selected),qualified=False)
    else:
        raw=args.receipt.read_bytes();prior=json.loads(raw)
        if prior["split"]!="refinement" or prior["rule"]!=RULE or prior["selected"] not in all_policies():
            raise ValueError("Missing or invalid frozen refinement")
        m,v,audit=read_inputs(args.directory,args.cache)
        if m["split"]!="confirmation" or m["maxWindowsPerUnit"]!=3 or audit["modelSha256"]!=MODEL:
            raise ValueError("Wrong confirmation input")
        if audit["encodingSha256"] in {a["encodingSha256"] for a in prior["examinedAudits"]}:
            raise ValueError("Reused examined encoding")
        selected=prior["selected"]
        results=detail(examined_cases(m,v),selected)
        report=dict(split="confirmation",refinementSha256=digest(raw),audit=audit,
                    selected=selected,panels=[{k:v for k,v in x.items() if k!="cases"} for x in m["panels"]],
                    **results,qualified=bool(results["safe"] and results["gain"]>0))
    print(json.dumps(dict(schema="parallel-refinement-v1",rule=RULE,gridSize=len(all_policies()),**report),
                     ensure_ascii=False,indent=2))


if __name__=="__main__":
    main()
