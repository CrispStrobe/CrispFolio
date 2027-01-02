"""Dense-window and pair-centred comparability with a frozen relative gate.

Development explicitly reuses the earlier identity qualification. Fresh
work identities are distinct. Historical chapter membership is only a
structural proxy; the Avicenna chapter replay is not a new annotation.
"""
import argparse
import json
from pathlib import Path
import numpy as np

from benchmark_paragraph_splits import load, pack, metrics, PINS as HISTORICAL_PINS
from benchmark_excerpt_comparability import DEV, cases, load_qualification, PINS as OLD_QUAL_PINS
from benchmark_length_support import load_panel, PINS as LENGTH_PINS
from benchmark_tatoeba_retrieval import MODEL,digest,json_bytes
from prepare_dense_identity import PANELS, STRATA, WINDOWS
from semantic_centered_comparability import evidence,coverage,apply,policies
from semantic_multiscale_comparability import evidence as previous_evidence

PINS={
    "development": ("2926f40707ccbb51545f1a013968a5ceb656aa779cdd8410381de48dcea1d269",
                    "3a514ca7d395a1a7c9d6f933d4179aca1ce060fafc6d55f2036be492b8a1bea2"),
    "qualification": ("9b228c11c933bb6032532d5e778eb4f1d017f9abfd6565baf17a0249fe7526cc",
                      "962d77135699f2c33f390591b37de82e9fac8f791745a290a986f14f39650a18"),
}
RULE=("Previously examined structural panels and previous identity qualification "
      "as new dense-sampling development. Require no lost correct and no added "
      "wrong structural edges per case; retain every prior accepted genuine "
      "identity and accept no newly wrong identity. All overlapping structural "
      "scenarios must pass, all disjoint must veto. Maximize genuine work "
      "accepts, then minimize wrong work accepts, then stable grid order. "
      "Full development qualification requires every identity correct and zero "
      "wrong; no default promotion. Freeze before fresh same-topic identities "
      "and previously examined but selection-independent Avicenna structural replay.")


def load_identity(split,root):
    m,u=PINS[split]
    mb=(root/"encoding.json").read_bytes();ub=(root/"units.json").read_bytes()
    if (digest(mb),digest(ub))!=(m,u):raise ValueError("Wrong pinned input")
    strings=[r["source"] for r in json.loads(mb)["pairs"]["windows"]["rows"]]
    if len(set(strings))!=len(strings):raise ValueError("Duplicate manifest")
    vr=(root/"vectors.jsonl").read_bytes()
    rows=[json.loads(line) for line in vr.splitlines()]
    header={"format":"crispfolio-semantic-diagnostic-v1","inputSha256":m,
        "modelSha256":MODEL,"prompt":"query: ","count":len(strings),
        "sequenceSha256":digest(json_bytes(strings))}
    if len(rows)!=len(strings)+1 or rows[0]!=header:raise ValueError("Incomplete/wrong vector cache")
    vec={}
    for i,r in enumerate(rows[1:]):
        v=np.asarray(r["vector"],dtype=np.float64)
        if r["index"]!=i or r["truncated"] is not False or v.shape!=(384,) or not np.isfinite(v).all() or abs(np.linalg.norm(v)-1)>1e-4:
            raise ValueError("Invalid/truncated vector")
        vec[strings[i]]=v
    groups=json.loads(ub)
    if list(groups)!=list(PANELS[split]):raise ValueError("Wrong work roster")
    def side(rows):
        if len(rows)!=STRATA or any(len(g)!=WINDOWS for g in rows):
            raise ValueError("Incorrect stratum census")
        return [(frozenset(),np.stack([vec[w] for w in group])) for group in rows]
    return ({work:(side(sides["ar"]),side(sides["la"])) for work,sides in groups.items()},
        {"manifestSha256":m,"unitsSha256":u,"modelSha256":MODEL,
         "vectorSha256":digest(vr),"uniqueVectors":len(strings),"truncatedVectors":0})


def features(a,b):
    av,ag=pack(a);bv,bg=pack(b)
    ev=evidence(av,bv,ag,bg)
    return ev,av,bv,ag,bg


def identity_cases(panels,prefix):
    return {f"{prefix}/{a}/{b}":(a==b,*features(x[0],y[1]))
            for a,x in panels.items() for b,y in panels.items()}


def structural_cases(a,b,prefix):
    out={}
    for name,x,y in cases(a,b):
        ev,av,bv,ag,bg=features(x,y)
        original=previous_evidence(av@bv.T,ag,bg)
        base=metrics({(i,j) for i,j,_,_ in original.coarse},x,y)
        out[f"{prefix}/{name}"]=(base,ev,av,bv,ag,bg)
    return out


def development(root,historic,prior):
    audits={};structural={};panels={}
    for name in DEV:
        filename="causis" if name=="causis-replay" else name
        d=historic/filename
        a,b,info=load(name,d/"encoding.json",d/("chapters.json" if filename=="causis" else "units.json"),
                      historic/(filename+"-vectors.jsonl"))
        panels[name]=(a,b);audits[name]=info
        structural.update(structural_cases(a,b,name))
    latin,_,audit=load_qualification(prior/"qualification/encoding.json",
            prior/"qualification/units.json",prior/"qualification-vectors.jsonl")
    audits["suetoniusReplay"]=audit
    structural.update(structural_cases(*latin,"suetoniusReplay"))
    dense,audits["denseDevelopment"]=load_identity("development",root)
    identity=identity_cases(panels,"historic")
    identity.update(identity_cases(dense,"dense"))
    return structural,identity,audits


FIELDS=("missedOverlap","passedDisjoint","lostStructuralCorrect","addedStructuralFalse",
        "sameWorkCases","sameWorkAccepted","differentWorkCases","differentWorkAccepted",
        "priorSameWorkAccepted","priorDifferentWorkAccepted","lostPriorGenuine","newFalseWork")


def cached(rows):
    settings=sorted({(p["kind"],p["residualFloor"],p["margin"]) for p in policies()})
    return {name:{k:coverage(row[1],*k) for k in settings} for name,row in rows.items()}


def evaluate(policy,structural,identity,cache=None,details=False):
    key=(policy["kind"],policy["residualFloor"],policy["margin"])
    def dec(n,r):return apply(r[1],policy,cached=cache[n][key] if cache else None)
    s={k:0 for k in FIELDS};sr={};ir={}
    for name,row in structural.items():
        b=row[0];d=dec(name,row)
        passed,prior=d["passed"],d["priorPassed"]
        s["missedOverlap"]+=bool(b["gold"] and not passed)
        s["passedDisjoint"]+=bool(not b["gold"] and passed)
        s["lostStructuralCorrect"]+=b["correct"]*bool(prior and not passed)
        s["addedStructuralFalse"]+=b["false"]*bool(passed and not prior)
        if details:sr[name]={"baseline":b,**d}
    for name,row in identity.items():
        positive=row[0];d=dec(name,row)
        passed,prior=d["passed"],d["priorPassed"]
        s["sameWorkCases"]+=positive;s["differentWorkCases"]+=not positive
        s["sameWorkAccepted"]+=positive and passed;s["differentWorkAccepted"]+=not positive and passed
        s["priorSameWorkAccepted"]+=positive and prior;s["priorDifferentWorkAccepted"]+=not positive and prior
        s["lostPriorGenuine"]+=positive and prior and not passed
        s["newFalseWork"]+=not positive and passed and not prior
        if details:ir[name]={"sameWork":positive,**d}
    return s,sr,ir


def safe(s):
    return not any(s[f] for f in ("missedOverlap","passedDisjoint","lostStructuralCorrect",
        "addedStructuralFalse","lostPriorGenuine","newFalseWork"))


def qualified(s):
    return safe(s) and s["sameWorkAccepted"]==s["sameWorkCases"] and s["differentWorkAccepted"]==0


def select(rows):
    eligible=[r for r in rows if safe(r["summary"])]
    chosen=max(eligible,key=lambda r:(r["summary"]["sameWorkAccepted"],
        -r["summary"]["differentWorkAccepted"]),default=None)
    return chosen,len(eligible)


def frozen(raw):
    d=json.loads(raw)
    if d["mode"]!="development" or d["rule"]!=RULE or d["modelSha256"]!=MODEL or tuple(d["gridFields"])!=FIELDS or d["readerPromotion"] is not False:
        raise ValueError("Wrong development receipt")
    expected={**{name:HISTORICAL_PINS[name] for name in DEV},
              "suetoniusReplay":OLD_QUAL_PINS,"denseDevelopment":PINS["development"]}
    if set(d["audits"])!=set(expected):raise ValueError("Wrong dev inputs")
    for n,pins in expected.items():
        a=d["audits"][n]
        if (a["manifestSha256"],a["unitsSha256"])!=pins or a["modelSha256"]!=MODEL:
            raise ValueError("Wrong provenance")
    grid=d["grid"];ps=policies()
    if len(grid)!=len(ps) or any(len(r)!=len(FIELDS) or any(type(x) is not int or x<0 for x in r) for r in grid):
        raise ValueError("Wrong candidate census")
    rows=[{"policy":p,"summary":dict(zip(FIELDS,r))} for p,r in zip(ps,grid)]
    if any(r["summary"]["sameWorkCases"]!=8 or r["summary"]["differentWorkCases"]!=26 for r in rows):
        raise ValueError("Wrong identity census")
    for row in rows:
        s=row["summary"]
        for key,bound in (("sameWorkAccepted",8),("priorSameWorkAccepted",8),
                          ("differentWorkAccepted",26),("priorDifferentWorkAccepted",26),
                          ("lostPriorGenuine",8),("newFalseWork",26)):
            if s[key]>bound:raise ValueError("Impossible identity counts")
    chosen,n=select(rows)
    if not chosen or d["summary"]!=chosen["summary"] or d["selected"]!=chosen["policy"] or d["safePolicies"]!=n or d["developmentQualified"]!=qualified(chosen["summary"]):
        raise ValueError("Invalid frozen selection")
    return d["selected"],d["developmentQualified"]


def fixture(path,p,rows):
    # Local numerical fixture, never committed.
    from semantic_centered_comparability import residuals
    from semantic_excerpt_comparability import balanced_unit_scores
    out=[];residual_examples=[]
    for item,ev,a,b,ag,bg in rows.values():
        ar,br=residuals(a,ag),residuals(b,bg)
        raw=a@b.T;center=ar@br.T
        ap=[j for j,g in enumerate(ag) for _ in g]
        bp=[j for j,g in enumerate(bg) for _ in g]
        out.append({"raw":raw.tolist(),"rawCoarse":balanced_unit_scores(raw,ag,bg).tolist(),
            "centered":center.tolist(),"centeredCoarse":balanced_unit_scores(center,ag,bg).tolist(),
            "a":ap,"b":bp,"expected":apply(ev,p)})
        if isinstance(item,bool) and len(residual_examples)<4:
            residual_examples.extend([{"vectors":a.tolist(),"parents":ap,
                "parentCount":len(ag),"expected":ar.tolist()},
                {"vectors":b.tolist(),"parents":bp,"parentCount":len(bg),
                 "expected":br.tolist()}])
    path.write_bytes(json_bytes({"policy":p,"cases":out,"residualExamples":residual_examples}))


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("mode",choices=("development","qualification"))
    p.add_argument("root",type=Path);p.add_argument("--historical-cache",type=Path,required=True)
    p.add_argument("--prior-excerpt",type=Path);p.add_argument("--development-receipt",type=Path)
    p.add_argument("--fixture",type=Path)
    a=p.parse_args()
    if a.mode=="development":
        structural,identity,audits=development(a.root,a.historical_cache,a.prior_excerpt)
        c=cached({**structural,**identity})
        rows=[{"policy":p,"summary":evaluate(p,structural,identity,c)[0]} for p in policies()]
        chosen,n=select(rows);selected=chosen["policy"] if chosen else None
        devqual=bool(chosen and qualified(chosen["summary"]))
        info={"gridFields":FIELDS,"grid":[[r["summary"][f] for f in FIELDS] for r in rows],
              "safePolicies":n}
    else:
        raw=a.development_receipt.read_bytes();selected,devqual=frozen(raw)
        dense,audit=load_identity("qualification",a.root)
        identity=identity_cases(dense,"fresh")
        aa,bb,avicaudit=load_panel("avic-generation",a.historical_cache/"avic-generation")
        structural=structural_cases(aa,bb,"avic-generation-replay")
        audits={"denseQualification":audit,"avic-generation-replay":avicaudit}
        info={"developmentReceiptSha256":digest(raw)}
    if selected:
        s,sr,ir=evaluate(selected,structural,identity,details=True)
        info.update(summary=s,structuralCases=sr,identityCases=ir,
            qualificationGate=devqual and qualified(s))
        if a.fixture:fixture(a.fixture,selected,{**structural,**identity})
    print(json.dumps({"mode":a.mode,"rule":RULE,"modelSha256":MODEL,
                      "selected":selected,"developmentQualified":devqual,
                      "audits":audits,**info,"readerPromotion":False},indent=1))


if __name__=="__main__":main()
