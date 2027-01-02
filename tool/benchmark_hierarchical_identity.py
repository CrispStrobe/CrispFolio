"""Frozen hierarchical work/section retrieval and omission benchmark.

This is identity classification, not passage alignment. The policy sees
only scores/votes; registry identities are used only by the evaluator.
All texts and vectors stay local. No reader promotion even on qualification.
"""
import argparse
from itertools import product
import json
from pathlib import Path
import numpy as np

from benchmark_tatoeba_retrieval import MODEL, digest, json_bytes
from prepare_hierarchical_identity import PANELS, STRATA, WINDOWS
from semantic_hierarchical_retrieval import evidence, support, reciprocal_work_choices
from semantic_centered_comparability import apply as centered_apply

PINS = {
    "development": ("e466990b4e205b5a35d3bc0ff593362c8d0ece60aa80f2315afdc226e939249b",
                    "4b6fab7fdf38a32cf0b307ef7e84078430de3d8c2673c380320c2e9ea40867d1"),
    "qualification": ("061669ecb90e2a59cb7c34c20531cf5b54a1d7ec6ac1bfc9cb8e41f6b30c12f9",
                      "1ddb5675b13b8f4eb2053d60068397818b4076cefe3c9d1de92b672dad9c7221"),
}
PRIOR = dict(kind="coarse", residualFloor=.1, margin=.05,
             minimumGroups=2, minimumFraction=.5, minimumRawAnchors=1, combine="rescue")
SCENARIOS = ("full", "source-first-half", "target-last-half", "short-source")
RULE = ("Compare on the very same more densely sampled witnesses. Select only on "
        "the earlier examined Avicenna roster. Each candidate work retains ALL "
        "global window/parent competitors within its pair; strict reciprocal "
        "work choice uses the full candidate roster. Require zero wrong witness "
        "identities in ALL full/partial/short scenarios and ALL one-sided omitted "
        "work scenarios; maximize full recall, then partial recall, then omitted "
        "remaining true matches, then stable grid order. For qualification require "
        "all full identities and no lost previously accepted correct identities "
        "per scenario including omitted rosters, zero wrong choices, and development "
        "qualification. No reader change, no passage claims.")
FIELDS=("fullCorrect","partialCorrect","wrong","omittedCorrect","omittedWrong",
        "omittedAbsentAccepted","lostPriorCorrect","omittedLostPriorCorrect")


def load(split, root):
    m,u=PINS[split]
    mb=(root/"encoding.json").read_bytes()
    ub=(root/"units.json").read_bytes()
    if (digest(mb),digest(ub))!=(m,u):
        raise ValueError("Wrong pinned input")
    strings=[r["source"] for r in json.loads(mb)["pairs"]["windows"]["rows"]]
    if len(set(strings))!=len(strings):
        raise ValueError("Duplicate manifest")
    vr=(root/"vectors.jsonl").read_bytes()
    rows=[json.loads(line) for line in vr.splitlines()]
    header={"format":"crispfolio-semantic-diagnostic-v1","inputSha256":m,
        "modelSha256":MODEL,"prompt":"query: ","count":len(strings),
        "sequenceSha256":digest(json_bytes(strings))}
    if len(rows)!=len(strings)+1 or rows[0]!=header:
        raise ValueError("Incomplete/wrong vector cache")
    vec={}
    for i,r in enumerate(rows[1:]):
        v=np.asarray(r["vector"],dtype=np.float64)
        if r["index"]!=i or r["truncated"] is not False or v.shape!=(384,) or not np.isfinite(v).all() or abs(np.linalg.norm(v)-1)>1e-4:
            raise ValueError("Invalid/truncated vector")
        vec[strings[i]]=v
    groups=json.loads(ub)
    if list(groups)!=list(PANELS[split]):
        raise ValueError("Wrong witness roster")
    def side(rows):
        if len(rows)!=STRATA or any(len(g)!=WINDOWS for g in rows):
            raise ValueError("Wrong group census")
        return [np.stack([vec[w] for w in group]) for group in rows]
    return ({work:(side(sides["ar"]),side(sides["la"])) for work,sides in groups.items()},
        {"manifestSha256":m,"unitsSha256":u,"modelSha256":MODEL,
         "vectorSha256":digest(vr),"uniqueVectors":len(strings),"truncatedVectors":0})


def pack(rows):
    groups=[];at=0
    for v in rows:
        groups.append(list(range(at,at+len(v))));at+=len(v)
    return np.vstack(rows),groups


def prepare(panels):
    sides=list(panels.values())
    scenarios={
        "full":([a for a,b in sides],[b for a,b in sides]),
        "source-first-half":([a[:STRATA//2] for a,b in sides],[b for a,b in sides]),
        "target-last-half":([a for a,b in sides],[b[-STRATA//2:] for a,b in sides]),
        "short-source":([a[:3] for a,b in sides],[b for a,b in sides]),
    }
    out={}
    for name,(aa,bb) in scenarios.items():
        out[name]=[]
        for a in aa:
            x,xg=pack(a)
            out[name].append([])
            for b in bb:
                y,yg=pack(b)
                out[name][-1].append(evidence(x,y,xg,yg,max_cells=4096))
    return out


def policies():
    return [dict(kind=kind, rawFloor=f, margin=m, minimumGroups=2,
                 minimumFraction=r, workMargin=w)
            for kind,f,m,r,w in product(("fine","both","intersection","fine-weighted","both-weighted","intersection-weighted"),
                (.60,.65,.70,.75,.80),(0.,.005,.01,.02),
                (2/24,3/24,4/24,6/24,8/24),(0.,.02,.04,.08))]


def candidate_features(rows,kind,f,m):
    v,s=zip(*(support(e,f,m,kind) for row in rows for e in row))
    return np.array(s).reshape(len(rows),-1),np.array(v).reshape(len(rows),-1)


def choices(scores,votes,p):
    return reciprocal_work_choices(scores,votes,
        minimum_groups=p["minimumGroups"], minimum_fraction=p["minimumFraction"],
        work_margin=p["workMargin"])


def roster(scores,votes,p):
    """Full and freshly recomputed omitted-source/target rosters."""
    n,m=scores.shape
    full=choices(scores,votes,p)
    omitted={}
    for side,size in (("source",n),("target",m)):
        for i in range(size):
            a=[j for j in range(n) if side!="source" or j!=i]
            b=[j for j in range(m) if side!="target" or j!=i]
            sub=np.ix_(a,b)
            omitted[(side,i)]={(a[x],b[y]) for x,y in choices(scores[sub],votes[sub],p)}
    return full,omitted


def baseline(rows):
    full={(i,j) for i,row in enumerate(rows) for j,e in enumerate(row)
          if centered_apply(e.centered,PRIOR)["passed"]}
    omissions={}
    for side in ("source","target"):
        for i in range(len(rows)):
            omissions[(side,i)]={(a,b) for a,b in full
                                 if (a if side=="source" else b)!=i}
    return full,omissions


def summarize(accepted,prior):
    s={f:0 for f in FIELDS}
    for name,(full,omitted) in accepted.items():
        s["fullCorrect" if name=="full" else "partialCorrect"]+=sum(i==j for i,j in full)
        s["wrong"]+=sum(i!=j for i,j in full)
        s["lostPriorCorrect"]+=sum(i==j and (i,j) not in full for i,j in prior[name][0])
        for (side,i),edges in omitted.items():
            s["omittedCorrect"]+=sum(a==b for a,b in edges)
            s["omittedWrong"]+=sum(a!=b for a,b in edges)
            s["omittedLostPriorCorrect"]+=sum(a==b and (a,b) not in edges
                                                for a,b in prior[name][1][(side,i)])
            s["omittedAbsentAccepted"]+=bool(any((b if side=="source" else a)==i
                                                  for a,b in edges))
    return s


def safe(s):
    return not any(s[f] for f in ("wrong","omittedWrong","omittedAbsentAccepted"))


def qualified(s):
    return safe(s) and s["fullCorrect"]==4 and not s["lostPriorCorrect"] and not s["omittedLostPriorCorrect"]


def select(grid):
    good=[(i,s) for i,s in enumerate(grid) if safe(s)]
    return max(good,key=lambda r:(r[1]["fullCorrect"],r[1]["partialCorrect"],
                                  r[1]["omittedCorrect"]),default=(None,None)),len(good)


def frozen(raw):
    d=json.loads(raw)
    if (d["mode"]!="development" or d["rule"]!=RULE or d["gridFields"]!=list(FIELDS)
        or d["modelSha256"]!=MODEL or d["readerPromotion"] is not False
        or (d["audit"]["manifestSha256"],d["audit"]["unitsSha256"])!=PINS["development"]
        or d["audit"]["modelSha256"]!=MODEL or d["audit"]["uniqueVectors"]!=576
        or d["audit"]["truncatedVectors"]!=0):
        raise ValueError("Wrong development receipt")
    ps=policies()
    grid=d["grid"]
    bounds=(4,12,48,96,384,32,16,96)
    if len(grid)!=len(ps) or any(len(row)!=len(FIELDS) or
        any(type(x) is not int or not 0<=x<=cap for x,cap in zip(row,bounds)) for row in grid):
        raise ValueError("Invalid grid")
    rows=[dict(zip(FIELDS,r)) for r in grid]
    (i,s),n=select(rows)
    p=ps[i] if i is not None else None
    if (d["selected"]!=p or d["summary"]!=s or d["safePolicies"]!=n
        or d["developmentQualified"]!=bool(s and qualified(s))):
        raise ValueError("Invalid frozen selection")
    return p,d["developmentQualified"]


def details(rows, names):
    def pairs(edges):
        return [[names[i],names[j]] for i,j in sorted(edges)]
    return {name:{"pairs":pairs(full),
        "omissions":{side+"/"+names[i]:pairs(edges) for (side,i),edges in omitted.items()}}
            for name,(full,omitted) in rows.items()}


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("mode",choices=PANELS)
    p.add_argument("root",type=Path)
    p.add_argument("--development-receipt",type=Path)
    a=p.parse_args()
    # Read a frozen policy BEFORE loading any qualification vectors.
    if a.mode=="qualification":
        if a.development_receipt is None:raise ValueError("Missing development receipt")
        raw=a.development_receipt.read_bytes()
        selected,devqual=frozen(raw)
        extra={"developmentReceiptSha256":digest(raw)}
    else:
        if a.development_receipt is not None:raise ValueError("Unexpected development receipt")
    panels,audit=load(a.mode,a.root)
    features=prepare(panels)
    prior={name:baseline(rows) for name,rows in features.items()}
    ps=policies()
    def evaluate(p):
        key=p["kind"],p["rawFloor"],p["margin"]
        if key not in cache:
            cache[key]={name:candidate_features(rows,*key) for name,rows in features.items()}
        return {name:roster(s,v,p) for name,(s,v) in cache[key].items()}
    cache={}
    if a.mode=="development":
        grid=[summarize(evaluate(p),prior) for p in ps]
        (i,s),n=select(grid)
        selected=ps[i] if i is not None else None
        devqual=bool(s and qualified(s))
        extra={"gridFields":list(FIELDS),"grid":[[s[f] for f in FIELDS] for s in grid],
               "safePolicies":n}
    rows=evaluate(selected) if selected else None
    summary=summarize(rows,prior) if rows else None
    print(json.dumps({"mode":a.mode,"rule":RULE,"modelSha256":MODEL,
        "audit":audit,"selected":selected,"developmentQualified":devqual,
        "baselineSummary":summarize(prior,prior),"summary":summary,
        "baselineCases":details(prior,list(panels)),
        "cases":details(rows,list(panels)) if rows else None,
        "qualificationGate":bool(devqual and summary and qualified(summary)),
        "readerPromotion":False,**extra},indent=1))


if __name__=="__main__":
    main()
