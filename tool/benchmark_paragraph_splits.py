"""Frozen historical split extension on separate Arabic–Latin works.

Only the development receipt selects a policy. Qualification and replay
do not refit. References are supplied to metrics only, not the matcher.
"""
import argparse
import hashlib
import itertools
import json
from pathlib import Path
import numpy as np

from benchmark_tatoeba_retrieval import MODEL, digest, json_bytes
from semantic_split_support import candidate_features, extend

PINS={
 "development":("cbf2b479e8c771f1aaa3e1f27bbc27837335683e18e5f075c69ff8b6467aa24f","e0a821e2ee139a02bc57f5590e0010d8873521b2a38ff125e731875744f92405"),
 "qualification":("7307a6e124f776613e283304bc6e66b9e747e56765b043463e85bb44b0725dea","b86796eebd013b6b08e31dccbdd43895df1a312af08972360115eb6604604d2d"),
 "chapter-confirmation":("d343bb1968114dcb5dfac4aeb3b22bea22a011253eefb91901eb7c37185e5e88","764828c7d7d99362d3f43ee072d5e16f5bb4106f7d4fe09a0f6b8566e2c19b43"),
 "meteorology-confirmation":("e8ecf5704df5ec0a501262df9406de8d9c808a6d8d655b1c08640a646236df5c","f210258807d16f39c0987934b10e6b8ae3d6057229355478c3eb1f1574aed051"),
 "causis-replay":("5f8c8a8e96ca6866bc5811ee95f6dd26ec035736e9e15bc7abd5ab927cdc6b3a","3bd727a9fb9bb812bb65f77cb69a779ba4e84824064b607207d724680b0380ce"),
}
RULE=("Preserve reciprocal chapter/paragraph CSLS baseline; propose 1:1, 1:2 and 2:1 blocks using global window "
      "CSLS competition, every-member directional coverage, and distinct bidirectional evidence for each edge. "
      "Abstain on overlapping maximal candidates. Select on development only, requiring zero additional wrong-reference "
      "or absent-direction edges in every scenario. Maximize correct count, stable grid ties. "
      "Unmatched editorial IDs excluded; synthetic merges, omissions and permutations are not natural gold. "
      "No reader promotion, even on relative qualification.")


def grid():
    return [dict(rawFloor=f,outsideMargin=m,memberCoverage=c)
            for f,m,c in itertools.product((.65,.72,.78,.84),(.0,.005,.01,.02,.04),(.25,.5,.75,1.))]


def load(split, manifest, units, vectors):
    m,u=PINS[split]
    raw=Path(manifest).read_bytes(); ur=Path(units).read_bytes()
    if digest(raw)!=m or digest(ur)!=u: raise ValueError("Unverified panel")
    strings=[r["source"] for r in json.loads(raw)["pairs"]["windows"]["rows"]]
    if len(set(strings))!=len(strings): raise ValueError("Duplicate manifest strings")
    vr=Path(vectors).read_bytes();records=[json.loads(line) for line in vr.splitlines()]
    header={"format":"crispfolio-semantic-diagnostic-v1","inputSha256":m,"modelSha256":MODEL,
            "prompt":"query: ","count":len(strings),"sequenceSha256":digest(json_bytes(strings))}
    if len(records)!=len(strings)+1 or records[0]!=header: raise ValueError("Wrong vector identity")
    values={}
    for i,r in enumerate(records[1:]):
        v=np.asarray(r["vector"],dtype=np.float64)
        if r["index"]!=i or r["truncated"] is not False or v.shape!=(384,) or not np.isfinite(v).all() or abs(np.linalg.norm(v)-1)>1e-4:
            raise ValueError("Invalid or truncated vector")
        values[strings[i]]=v
    data=json.loads(ur)
    def side(lang):
        return [(frozenset([r["ref"] if r["ref"]!="4b" else "4"]),np.stack([values[w] for w in r["windows"]])) for r in data[lang]]
    return side("ar"),side("la"),{"manifestSha256":m,"unitsSha256":u,"modelSha256":MODEL,
      "vectorSha256":digest(vr),"uniqueVectors":len(strings),"truncatedVectors":0}


def merge_units(units,offset=0):
    out=[]
    i=0
    while i<len(units):
        if i>=offset and (i-offset)%3==0 and i+1<len(units):
            a,b=units[i:i+2];out.append((a[0]|b[0],np.vstack([a[1],b[1]])));i+=2
        else:
            out.append(units[i]);i+=1
    return out


def scenarios(a,b,replay=False):
    yield "intact",a,b
    yield "targetOmissions",a,[x for i,x in enumerate(b) if i%5!=0]
    yield "sourceOmissions",[x for i,x in enumerate(a) if i%5!=0],b
    yield "disjoint",a[:len(a)//2],b[-(len(b)//2):]
    if replay: return
    yield "sourceMerges",merge_units(a),b
    yield "targetMerges",a,merge_units(b,1)
    yield "sourceMergeTargetOmission",merge_units(a),[x for i,x in enumerate(b) if i%5!=0]
    yield "targetMergeSourceOmission",[x for i,x in enumerate(a) if i%5!=0],merge_units(b,1)
    yield "sourceMergeReversedTarget",merge_units(a),list(reversed(b))
    yield "targetMergePermutation",list(a[::2])+list(a[1::2]),merge_units(b,1)


def pack(side):
    groups=[];at=0
    for _,v in side:
        groups.append(list(range(at,at+len(v))));at+=len(v)
    return np.vstack([v for _,v in side]),groups


def metrics(edges,a,b):
    gold={(i,j) for i,(r,_) in enumerate(a) for j,(s,_) in enumerate(b) if r&s}
    sa={i for i,j in gold};sb={j for i,j in gold}
    correct=len(edges&gold)
    return {"gold":len(gold),"correct":correct,"false":len(edges)-correct,
            "absentSourceEdges":sum(i not in sa for i,j in edges),
            "absentTargetEdges":sum(j not in sb for i,j in edges),
            "splitGoldEdges":sum(sum(x==i for x,y in gold)>1 or sum(y==j for x,y in gold)>1 for i,j in gold),
            "splitCorrectEdges":sum(sum(x==i for x,y in gold)>1 or sum(y==j for x,y in gold)>1 for i,j in edges&gold)}


def prepare(a,b,replay=False):
    cases={}
    for n,aa,bb in scenarios(a,b,replay):
        av,ag=pack(aa);bv,bg=pack(bb)
        base,features=candidate_features(av@bv.T,ag,bg)
        cases[n]=(aa,bb,base,features)
    return cases


def score(cases, policy):
    return {n:metrics(base if policy is None else extend(base,features,policy),a,b)
            for n,(a,b,base,features) in cases.items()}


def totals(rows):
    return {k:sum(r[k] for r in rows.values()) for k in next(iter(rows.values()))}


def safe(rows,base):
    return all(r[k]<=base[n][k] for n,r in rows.items()
               for k in ("false","absentSourceEdges","absentTargetEdges"))


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("split",choices=("development","qualification","causis-replay"))
    p.add_argument("manifest");p.add_argument("units");p.add_argument("vectors")
    p.add_argument("--development-receipt")
    args=p.parse_args()
    a,b,audit=load(args.split,args.manifest,args.units,args.vectors)
    cases=prepare(a,b,args.split=="causis-replay");base=score(cases,None)
    options=grid()
    if args.split=="development":
        if args.development_receipt: raise ValueError("Unexpected development receipt")
        chosen=None;best=totals(base)["correct"];eligible=0
        for pol in options:
            out=score(cases,pol)
            if safe(out,base):
                eligible+=1
                correct=totals(out)["correct"]
                if correct>best: chosen,best=pol,correct
        frozen={"selected":chosen,"eligiblePolicies":eligible}
    else:
        raw=Path(args.development_receipt).read_bytes();dev=json.loads(raw)
        if (dev["split"]!="development" or dev["rule"]!=RULE or dev["manifestSha256"]!=PINS["development"][0]
            or dev["unitsSha256"]!=PINS["development"][1] or dev["modelSha256"]!=MODEL or dev["gridSize"]!=len(options)):
            raise ValueError("Wrong frozen receipt")
        chosen=dev["selected"]
        if chosen is not None and chosen not in options: raise ValueError("Unknown frozen policy")
        frozen={"selected":chosen,"developmentReceiptSha256":digest(raw)}
    out=score(cases,chosen);bs,ss=totals(base),totals(out)
    print(json.dumps({"split":args.split,"rule":RULE,**audit,"gridSize":len(options),**frozen,
                      "baseline":bs,"selectedSummary":ss,"safetyPassed":safe(out,base),
                      "strictRecallGain":ss["correct"]>bs["correct"],
                      "qualifies":args.split=="qualification" and safe(out,base) and ss["correct"]>bs["correct"],
                      "readerPromotion":False,
                      "scenarios":{n:{"baseline":base[n],"selected":out[n]} for n in cases}},indent=2))


if __name__=="__main__":
    main()
