"""Freeze multiscale comparability on separate development controls.

Compare the #277 gate with a distributed fine-window rescue; score only
after policy selection on five untouched-by-this-protocol identities.
The old qualification is a replay, never selection evidence.
"""
import argparse
import json
from pathlib import Path
import numpy as np

from benchmark_paragraph_splits import load, pack, metrics, PINS as HISTORICAL_PINS
from benchmark_excerpt_comparability import DEV, cases, load_qualification
from benchmark_tatoeba_retrieval import MODEL, digest, json_bytes
from semantic_multiscale_comparability import evidence, fine_support, apply, policies
from prepare_multiscale_identity import PANELS

PINS = {
    "development": ("11d73b71d3061686973ceb89a09c6932fb7594dfdd3cd92bbbb61682bbd9c282",
                    "72fbcbe445050827cd50e95f23474227ce0dd492a978e7adbfdd66eb7093564e"),
    "qualification": ("56981c35d099f9024460b8d29c28404b4dccf4d3d27f17ace77cf204163b8436",
                      "83cd8f947b9c5b966c16fc6158e8e1f648ba1720e33346047be5ea779c650103"),
}
RULE = ("Select only on the previously examined structural panels and independent "
        "development identity controls. Require no lost correct, no added wrong links "
        "per structural case, all overlapping cases accepted and all disjoint cases "
        "vetoed, AND zero different-work accepts (including previous development "
        "controls). Maximize genuine work accepts, then prefer fewer rescues, then "
        "stable grid order. If no eligible candidate, return no policy. Development "
        "qualification additionally requires every same-work case accepted. "
        "New qualification or replay never selects parameters. Work identity only; "
        "passage and omission gold not implied. No reader promotion.")


def load_identity(split, root):
    m,u=PINS[split]
    mb=(root/"encoding.json").read_bytes()
    ub=(root/"units.json").read_bytes()
    if (digest(mb),digest(ub)) != (m,u):
        raise ValueError("Wrong pinned identity input")
    strings=[r["source"] for r in json.loads(mb)["pairs"]["windows"]["rows"]]
    if len(set(strings))!=len(strings):raise ValueError("Duplicate manifest strings")
    vr=(root/"vectors.jsonl").read_bytes()
    records=[json.loads(line) for line in vr.splitlines()]
    header={"format":"crispfolio-semantic-diagnostic-v1","inputSha256":m,
            "modelSha256":MODEL,"prompt":"query: ","count":len(strings),
            "sequenceSha256":digest(json_bytes(strings))}
    if len(records)!=len(strings)+1 or records[0]!=header:
        raise ValueError("Wrong or incomplete vector cache")
    vec={}
    for i,r in enumerate(records[1:]):
        v=np.asarray(r["vector"],dtype=np.float64)
        if r["index"]!=i or r["truncated"] is not False or v.shape!=(384,) or not np.isfinite(v).all() or abs(np.linalg.norm(v)-1)>1e-4:
            raise ValueError("Invalid or truncated vector")
        vec[strings[i]]=v
    data=json.loads(ub)
    if list(data)!=list(PANELS[split]):
        raise ValueError("Wrong work roster")
    def side(groups):
        return [(frozenset(),np.stack([vec[w] for w in group])) for group in groups]
    return ({work:(side(sides["ar"]),side(sides["la"])) for work,sides in data.items()},
            {"manifestSha256":m,"unitsSha256":u,"vectorSha256":digest(vr),
             "modelSha256":MODEL,"uniqueVectors":len(strings),"truncatedVectors":0})


def features(a,b):
    av,ag=pack(a);bv,bg=pack(b);raw=av@bv.T
    return evidence(raw,ag,bg),raw,ag,bg


def identity_cases(panels, prefix):
    return {f"{prefix}/{a}/{b}": (a==b,*features(x[0],y[1]))
            for a,x in panels.items() for b,y in panels.items()}


def load_development(cache, additional):
    historic={}; audits={}; structural={}
    for name in DEV:
        fname="causis" if name=="causis-replay" else name
        d=cache/fname
        a,b,info=load(name,d/"encoding.json",d/("chapters.json" if fname=="causis" else "units.json"),
                      cache/(fname+"-vectors.jsonl"))
        historic[name]=(a,b);audits[name]=info
        for key,x,y in cases(a,b):
            ev,raw,ag,bg=features(x,y)
            base=metrics({(i,j) for i,j,_,_ in ev.coarse},x,y)
            structural[f"{name}/{key}"]=(base,ev,raw,ag,bg)
    extra,audits["independentSamplingDevelopment"]=load_identity("development",additional)
    identity=identity_cases(historic,"historic")
    identity.update(identity_cases(extra,"independent"))
    return structural,identity,audits


def cached_fine(all_cases):
    # The grid repeats only 20 fine score/margin settings.
    settings=sorted({(p["fineRawFloor"],p["fineMargin"]) for p in policies()})
    return {k:{(f,m):fine_support(row[1],f,m) for f,m in settings}
            for k,row in all_cases.items()}


def evaluate(policy, structural, identity, cache=None, *, details=False):
    key=(policy["fineRawFloor"],policy["fineMargin"])
    def decision(name,row):
        return apply(row[1],policy,precomputed=cache[name][key] if cache else None)
    overlap=disjoint=lost=added=0
    sr={}; ir={}
    for name,row in structural.items():
        b=row[0]
        d=decision(name,row)
        passed=d["passed"]
        legacy=d["legacyPassed"]
        overlap+=bool(b["gold"] and not passed)
        disjoint+=bool(not b["gold"] and passed)
        lost+=b["correct"]*bool(legacy and not passed)
        added+=b["false"]*bool(passed and not legacy)
        if details:sr[name]={"baseline":b,**d}
    for name,row in identity.items():
        ir[name]={"sameWork":row[0],**decision(name,row)}
    summary={
        "missedOverlappingScenarios":overlap, "acceptedDisjointScenarios":disjoint,
        "lostCorrectVersusLegacy":lost,"addedFalseVersusLegacy":added,
        "sameWorkCases":sum(r["sameWork"] for r in ir.values()),
        "sameWorkAccepted":sum(r["sameWork"] and r["passed"] for r in ir.values()),
        "differentWorkCases":sum(not r["sameWork"] for r in ir.values()),
        "differentWorkAccepted":sum(not r["sameWork"] and r["passed"] for r in ir.values()),
        "legacySameWorkAccepted":sum(r["sameWork"] and r["legacyPassed"] for r in ir.values()),
        "legacyDifferentWorkAccepted":sum(not r["sameWork"] and r["legacyPassed"] for r in ir.values()),
        "rescuedIdentityCases":sum(r["rescueAccepted"] for r in ir.values()),
    }
    return summary,sr,ir if details else {}


def safe(s):
    return not any(s[k] for k in ("missedOverlappingScenarios","acceptedDisjointScenarios",
        "lostCorrectVersusLegacy","addedFalseVersusLegacy","differentWorkAccepted"))


def select(rows):
    eligible=[r for r in rows if safe(r["summary"])]
    chosen=max(eligible,key=lambda r:(r["summary"]["sameWorkAccepted"],-r["summary"]["rescuedIdentityCases"]),default=None)
    return chosen,len(eligible)


FIELDS=("missedOverlappingScenarios","acceptedDisjointScenarios",
    "lostCorrectVersusLegacy","addedFalseVersusLegacy","sameWorkCases",
    "sameWorkAccepted","differentWorkCases","differentWorkAccepted",
    "legacySameWorkAccepted","legacyDifferentWorkAccepted","rescuedIdentityCases")


def compact(rows):
    if [r["policy"] for r in rows]!=policies():
        raise ValueError("Wrong candidate order")
    return [[r["summary"][f] for f in FIELDS] for r in rows]


def expand(grid):
    if len(grid)!=len(policies()) or any(len(row)!=len(FIELDS) or
            any(type(n) is not int or n<0 for n in row) for row in grid):
        raise ValueError("Invalid candidate census")
    return [{"policy":p,"summary":dict(zip(FIELDS,r))} for p,r in zip(policies(),grid)]


def frozen(raw):
    d=json.loads(raw)
    if d.get("mode")!="development" or d.get("rule")!=RULE or d.get("modelSha256")!=MODEL:
        raise ValueError("Wrong development receipt")
    if tuple(d["gridFields"])!=FIELDS:
        raise ValueError("Wrong frozen grid fields")
    expected={**{name:HISTORICAL_PINS[name] for name in DEV},
              "independentSamplingDevelopment":PINS["development"]}
    if set(d["audits"])!=set(expected):
        raise ValueError("Wrong development inputs")
    for name,pins in expected.items():
        a=d["audits"][name]
        if (a["manifestSha256"],a["unitsSha256"])!=pins or a["modelSha256"]!=MODEL:
            raise ValueError("Wrong development provenance")
    rows=expand(d["grid"])
    if any(r["summary"]["sameWorkCases"]!=7 or r["summary"]["differentWorkCases"]!=18 or
           r["summary"]["sameWorkAccepted"]>7 or r["summary"]["differentWorkAccepted"]>18 for r in rows):
        raise ValueError("Wrong identity-control census")
    chosen,n=select(rows)
    if chosen is None or d["selected"]!=chosen["policy"] or n!=d["safePolicies"]:
        raise ValueError("Wrong or unavailable frozen selection")
    qualified=chosen["summary"]["sameWorkAccepted"]==chosen["summary"]["sameWorkCases"]
    if d["developmentQualified"]!=qualified:
        raise ValueError("Wrong development qualification")
    return d["selected"],qualified


def fixture(path,policy,cases):
    from semantic_excerpt_comparability import balanced_unit_scores
    out=[]
    for _,ev,raw,ag,bg in cases.values():
        out.append({"raw":raw.tolist(),"coarse":balanced_unit_scores(raw,ag,bg).tolist(),
            "a":[j for j,g in enumerate(ag) for _ in g],
            "b":[j for j,g in enumerate(bg) for _ in g],
            "expected":apply(ev,policy)})
    path.write_bytes(json_bytes({"policy":policy,"cases":out}))


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("mode",choices=("development","qualification","replay"))
    p.add_argument("root",type=Path);p.add_argument("--historical-cache",type=Path)
    p.add_argument("--development-receipt",type=Path)
    p.add_argument("--previous-qualification",type=Path)
    p.add_argument("--dart-fixture",type=Path)
    a=p.parse_args()
    if a.mode=="development":
        structural,identity,audits=load_development(a.historical_cache,a.root)
        cache=cached_fine({**structural,**identity})
        rows=[{"policy":policy,"summary":evaluate(policy,structural,identity,cache)[0]} for policy in policies()]
        chosen,n=select(rows)
        policy=chosen["policy"] if chosen else None
        qualified=bool(chosen and chosen["summary"]["sameWorkAccepted"]==chosen["summary"]["sameWorkCases"])
        result={"selected":policy,"gridFields":FIELDS,"grid":compact(rows),"safePolicies":n,"developmentQualified":qualified}
    else:
        raw=a.development_receipt.read_bytes()
        policy,qualified=frozen(raw)
        structural={}
        if a.mode=="qualification":
            panels,audit=load_identity("qualification",a.root)
            audits={"qualification":audit};identity=identity_cases(panels,"qualification")
        else:
            d=a.previous_qualification
            latin,panels,audit=load_qualification(d/"qualification/encoding.json",d/"qualification/units.json",d/"qualification-vectors.jsonl")
            audits={"priorQualificationReplay":audit}
            for name,x,y in cases(*latin):
                ev,r,ag,bg=features(x,y)
                b=metrics({(i,j) for i,j,_,_ in ev.coarse},x,y)
                structural[name]=(b,ev,r,ag,bg)
            identity=identity_cases(panels,"replay")
        result={"selected":policy,"developmentQualified":qualified,
                "developmentReceiptSha256":digest(raw)}
    if policy is not None:
        s,sr,ir=evaluate(policy,structural,identity,details=True)
        result.update(summary=s,structuralCases=sr,identityCases=ir,
                      gateQualified=qualified and safe(s) and s["sameWorkAccepted"]==s["sameWorkCases"])
        if a.dart_fixture:fixture(a.dart_fixture,policy,{**structural,**identity})
    print(json.dumps({"mode":a.mode,"rule":RULE,"modelSha256":MODEL,"audits":audits,
                      **result,"readerPromotion":False},indent=2))


if __name__=="__main__":main()
