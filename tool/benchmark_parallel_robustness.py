#!/usr/bin/env python3
"""Compare passage pooling and baseline-preserving residual evidence; offline aggregate receipts."""
import argparse
from itertools import product
import json
from pathlib import Path
import numpy as np
from benchmark_tatoeba_retrieval import csls, mutual, digest, json_bytes, MODEL

BASE = "30d86626b15209ccabd0ff286153b32cfa3e7509e787a8e7d85d031275722abf"
METHODS = ("balanced", "centroid", "trimmed", "window-scaled", "centered", "blend")
RULE = ("Development only: compare baseline-preserving extensions and robust two-view "
        "repair, with raw floor, margins, and overlap census; require no loss of correct "
        "edges or increase in wrong/absent edges in any scenario, strict aggregate gain. "
        "Freeze on development and apply to untouched works. If no qualifying policy, "
        "keep baseline; no reader promotion.")


def read_inputs(directory, vector_path, model=MODEL):
    raw = (directory/"encoding.json").read_bytes()
    manifest_raw=(directory/"manifest.json").read_bytes()
    manifest=json.loads(manifest_raw)
    if manifest["schema"]!="parallel-robustness-v1" or digest(raw)!=manifest["encodingSha256"]:
        raise ValueError("Invalid manifest/encoding binding")
    strings=list(dict.fromkeys(r[k] for r in json.loads(raw)["pairs"]["windows"]["rows"]
                               for k in ("source","target")))
    cache=Path(vector_path).read_bytes()
    records=[json.loads(line) for line in cache.splitlines()]
    identity=dict(format="crispfolio-semantic-diagnostic-v1",inputSha256=digest(raw),
                  modelSha256=model,prompt="query: ",count=len(strings),
                  sequenceSha256=digest(json_bytes(strings)))
    dimension=384 if model==MODEL else 768
    if not records or records[0]!=identity or len(records)!=len(strings)+1:
        raise ValueError("Invalid cache identity")
    vectors=[]
    for i,r in enumerate(records[1:]):
        v=np.asarray(r["vector"],dtype=np.float64)
        if r["index"]!=i or r["truncated"] is not False or v.shape!=(dimension,) or \
                not np.isfinite(v).all() or abs(np.linalg.norm(v)-1)>1e-4:
            raise ValueError("Invalid vector")
        vectors.append(v)
    audit=dict(manifestSha256=digest(manifest_raw), encodingSha256=digest(raw),
               vectorSha256=digest(cache), modelSha256=model, vectors=len(vectors),
               dimension=dimension, truncated=0,
               modelRepository="cstr/multilingual-e5-small-GGUF" if model==MODEL else "cstr/multilingual-e5-base-GGUF",
               modelRevision="178420da727e544c2689e89b6648b205ad176eda" if model==MODEL else "da4250447f282af221d862c22984cfdcab15c637",
               modelLicence="MIT")
    return manifest,np.stack(vectors),audit


def normalized(values):
    norm=np.linalg.norm(values,axis=1,keepdims=True)
    return np.divide(values,norm,out=np.zeros_like(values),where=norm>1e-12)


def flatten(units,vectors):
    indexes=[]; groups=[]
    for u in units:
        ids=u["windows"]
        if not ids or any(type(i)!=int or not 0<=i<len(vectors) for i in ids):
            raise ValueError("Invalid window indexes")
        groups.append(np.arange(len(indexes),len(indexes)+len(ids)))
        indexes.extend(ids)
    return vectors[indexes],groups


def balanced(raw,ag,bg,trim=False):
    def pool(x):
        if not trim:
            return x.mean()
        # Retain strongest two thirds of directional support, allowing
        # translation additions/partially overlapping units.
        return np.sort(x)[-((2*len(x)+2)//3):].mean()
    return np.array([[(pool(raw[np.ix_(a,b)].max(axis=1))+
                       pool(raw[np.ix_(a,b)].max(axis=0)))/2
                      for b in bg] for a in ag])


def views(source,target,vectors):
    a,ag=flatten(source,vectors);b,bg=flatten(target,vectors)
    if min(len(ag),len(bg))<2:
        raise ValueError("Need at least two units in both pools")
    raw=a@b.T
    simple=balanced(raw,ag,bg)
    ac=normalized(np.stack([a[g].mean(axis=0) for g in ag]))
    bc=normalized(np.stack([b[g].mean(axis=0) for g in bg]))
    centroid=ac@bc.T
    # Mean-centering is per current candidate pool, no labels.
    centered=normalized(a-a.mean(axis=0))@normalized(b-b.mean(axis=0)).T
    return simple, {
        "balanced":csls(simple),
        "centroid":csls(centroid),
        "trimmed":csls(balanced(raw,ag,bg,trim=True)),
        "window-scaled":csls(balanced(csls(raw),ag,bg)),
        "centered":csls(balanced(centered,ag,bg)),
        "blend":(csls(simple)+csls(centroid))/2,
    }


def metrics(source,target,edges):
    gold={(i,j) for i,a in enumerate(source) for j,b in enumerate(target) if a["ref"]==b["ref"]}
    gsrc={i for i,j in gold};gtgt={j for i,j in gold}
    correct=len(gold&edges)
    return dict(gold=len(gold),correct=correct,accepted=len(edges),wrong=len(edges)-correct,
                absentSource=sum(i not in gsrc for i,j in edges),
                absentTarget=sum(j not in gtgt for i,j in edges))


def feature_candidates(raw,matrices):
    base=mutual(matrices["balanced"])
    used_a={i for i,j in base};used_b={j for i,j in base}
    m=matrices["balanced"]
    alt={name:mutual(mat) for name,mat in matrices.items() if name not in ("balanced","blend")}
    # Blend shares its parent scores, so it never supplies a separate vote.
    available=set().union(*alt.values())
    candidates=[]
    for i,j in sorted(available):
        if i in used_a or j in used_b:
            continue
        margins=[]
        for name,edges in alt.items():
            if (i,j) not in edges:continue
            s=matrices[name]
            margins.append(min(s[i,j]-np.delete(s[i],j).max(),s[i,j]-np.delete(s[:,j],i).max()))
        rank=max(1+np.sum(m[i]>m[i,j]),1+np.sum(m[:,j]>m[i,j]))
        candidates.append(((i,j),float(raw[i,j]),int(rank),tuple(sorted(margins,reverse=True))))
    robust=[]
    for i,j in sorted(alt["window-scaled"]&alt["centered"]):
        margins=[]
        for name in ("window-scaled","centered"):
            s=matrices[name]
            margins.append(float(min(s[i,j]-np.delete(s[i],j).max(),
                                     s[i,j]-np.delete(s[:,j],i).max())))
        robust.append(((i,j),float(raw[i,j]),*margins))
    return base,(candidates,robust)


def extend(base,features,policy,pool):
    if policy is None:return set(base)
    candidates,robust=features
    if policy["mode"]=="repair":
        eligible={edge for edge,raw,wmargin,cmargin in robust if raw>=policy["floor"]
                  and wmargin>policy["windowMargin"] and cmargin>policy["centerMargin"]}
        if len(eligible)<policy["anchors"] or len(eligible)/pool<policy["overlap"]:
            return set(base)
        a={i for i,j in eligible};b={j for i,j in eligible}
        return eligible|{(i,j) for i,j in base if i not in a and j not in b}
    if len(base)<policy["anchors"] or len(base)/pool<policy["overlap"]:
        return set(base)
    eligible=[e for e,raw,rank,margins in candidates
              if raw>=policy["floor"] and rank<=policy["rank"] and
              len(margins)>=policy["votes"] and margins[policy["votes"]-1]>policy["margin"]]
    return set(base)|{(i,j) for i,j in eligible
                       if sum(a==i or b==j for a,b in eligible)==1}


def policies():
    return [dict(mode="extend",floor=floor,rank=rank,votes=votes,margin=margin,anchors=anchors,overlap=overlap)
            for floor,rank,votes,margin,anchors,overlap in product(
                (.65,.72,.78,.84),(2,3,5),(2,3,4),(0.,.005,.015),(2,3),(.25,.5))]+[
        dict(mode="repair",floor=floor,windowMargin=wm,centerMargin=cm,anchors=anchors,overlap=overlap)
        for floor,wm,cm,anchors,overlap in product(
            (.65,.72,.78,.84),(0.,.002,.005,.01),(.02,.04,.06,.10),(2,3),(.25,.5))]


def cases(manifest,vectors):
    out=[]
    for panel in manifest["panels"]:
        for name,(a,b) in panel["cases"].items():
            raw,mats=views(a,b,vectors)
            base,candidates=feature_candidates(raw,mats)
            results={k:metrics(a,b,mutual(m)) for k,m in mats.items()}
            row=dict(panel=panel["id"],scenario=name,sourceUnits=len(a),targetUnits=len(b),
                     methods=results)
            if name=="intact":
                # Reference ranks and predictions, never contents or vectors.
                row["baselineLinks"]=[[a[i]["ref"],b[j]["ref"]] for i,j in sorted(base)]
                row["goldRanks"]=[dict(ref=u["ref"],
                    rank=int(1+np.sum(mats["balanced"][i]>mats["balanced"][i,j])))
                    for i,u in enumerate(a) for j,v in enumerate(b) if u["ref"]==v["ref"]]
            out.append((row,a,b,base,candidates))
    return out


def evaluate(rows,policy):
    results=[]
    for row,a,b,base,features in rows:
        result=metrics(a,b,extend(base,features,policy,min(len(a),len(b))))
        old=row["methods"]["balanced"]
        delta={k:result[k]-old[k] for k in ("correct","wrong","absentSource","absentTarget")}
        results.append((result,delta))
    safe=all(d["correct"]>=0 and d["wrong"]<=0 and d["absentSource"]<=0 and d["absentTarget"]<=0 for _,d in results)
    gain=sum(d["correct"] for _,d in results)
    return safe,gain,results


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory",type=Path)
    parser.add_argument("vectors",type=Path)
    parser.add_argument("--development-receipt",type=Path)
    parser.add_argument("--base",action="store_true")
    args=parser.parse_args()
    manifest,vectors,audit=read_inputs(args.directory,args.vectors,BASE if args.base else MODEL)
    rows=cases(manifest,vectors)
    split=manifest["split"]
    selected=None;frozen=None;count=0
    if split=="development" and not args.base:
        candidates=[]
        for p in policies():
            safe,gain,_=evaluate(rows,p)
            if safe and gain>0:candidates.append((gain,p))
        count=len(candidates)
        if candidates:
            selected=max(candidates,key=lambda x:x[0])[1]
    elif split=="qualification" and not args.base:
        if not args.development_receipt:raise ValueError("Missing development receipt")
        raw=args.development_receipt.read_bytes();dev=json.loads(raw)
        if dev["split"]!="development" or dev["rule"]!=RULE or dev["audit"]["modelSha256"]!=MODEL or dev.get("maxWindowsPerUnit")!=manifest.get("maxWindowsPerUnit"):
            raise ValueError("Wrong development receipt")
        if ({p["id"] for p in dev["panels"]} & {p["id"] for p in manifest["panels"]}
                or audit["encodingSha256"] == dev["audit"]["encodingSha256"]):
            raise ValueError("Reused development panel or encoding")
        selected=dev["selected"]
        if selected is not None and selected not in policies():raise ValueError("Wrong policy")
        frozen=digest(raw)
    elif not ((split=="base-memory") or (split in ("full-poet","full-Mem","full-Poet-eng") and not args.base)):
        raise ValueError("Invalid split/model")
    safe,gain,details=evaluate(rows,selected)
    for (row,*_),(new,delta) in zip(rows,details):
        row["extension"]=new
        row["delta"]=delta
    print(json.dumps(dict(schema="parallel-robustness-receipt-v1",split=split,audit=audit,
                          rule=RULE,windowWidth=manifest["windowWidth"],maxWindowsPerUnit=manifest.get("maxWindowsPerUnit"),
                          gridSize=len(policies()),eligiblePolicies=count,
                          selected=selected,developmentReceiptSha256=frozen,
                          safe=safe,gain=gain,qualified=bool(split=="qualification" and selected and safe and gain>0),
                          panels=[{k:v for k,v in p.items() if k!="cases"} for p in manifest["panels"]],
                          results=[r for r,*_ in rows]),ensure_ascii=False,indent=2))


if __name__=="__main__":
    main()
