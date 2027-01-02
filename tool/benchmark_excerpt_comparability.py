"""Frozen document-veto comparison, with independent structural and work controls."""
import argparse
import json
from pathlib import Path
import numpy as np

from benchmark_paragraph_splits import PINS as DEV_PINS, load, merge_units, metrics, pack, totals
from benchmark_tatoeba_retrieval import MODEL, digest, json_bytes
from semantic_excerpt_comparability import balanced_unit_scores, anchor_evidence, apply_veto, policies
from semantic_split_support import candidate_features, extend

DEV = ("causis-replay","chapter-confirmation","meteorology-confirmation")
PINS = ("b613bf3442f176b549ced6ed3643a671f098e634c9fdc4f1096d31370db90464",
        "f988377627f10d9b6277dae69b9b375a9435470c153d21da6f46a74249899200")
EXTENSION = dict(rawFloor=.84,outsideMargin=.01,memberCoverage=.5)
RULE = ("Three previously examined Arabic-Latin works as development. Veto uses only two-sided "
        "strict reciprocal CSLS anchor count/fraction by balanced raw score and runner-up margin. "
        "Select among 450 fixed gates. Require all overlapping scenarios pass without lost baseline "
        "correct edges, all structurally disjoint scenarios and different-work controls vetoed. "
        "Prefer maximal retained correct, then fewer wrong, then stable grid order. If no eligible gate, "
        "diagnostic fallback among gates retaining >=90% baseline correct and all intact cases: "
        "minimize disjoint accepted edges, then different-work accepts, maximize correct, then fewer "
        "wrong, stable grid. Freeze before fresh qualification; fallback never qualified. Compare "
        "retained baseline and unchanged prior split extension under the same veto; no default change.")


def cases(a,b):
    # All omissions operate on unit positions. Labels are confined to metrics.
    yield "intact",a,b
    yield "targetOmissions",a,[x for i,x in enumerate(b) if i%5!=0]
    yield "sourceOmissions",[x for i,x in enumerate(a) if i%5!=0],b
    yield "bothStaggered",[x for i,x in enumerate(a) if i%5!=0],[x for i,x in enumerate(b) if i%5!=2]
    yield "sourceMerges",merge_units(a),b
    yield "targetMerges",a,merge_units(b,1)
    yield "reverse",a,list(reversed(b))
    yield "permutation",a[::2]+a[1::2],b[1::2]+b[::2]
    yield "prefixSuffix",a[:len(a)-len(a)//4],b[len(b)//4:]
    yield "suffixPrefix",a[len(a)//4:],b[:len(b)-len(b)//4]
    yield "disjointPrefixSuffix",a[:len(a)//3],b[-(len(b)//3):]
    yield "disjointSuffixPrefix",a[-(len(a)//3):],b[:len(b)//3]
    yield "disjointEvenOdd",a[::2],b[1::2]
    yield "disjointOddEven",a[1::2],b[::2]


def evidence(a,b):
    av,ag=pack(a);bv,bg=pack(b);raw=av@bv.T
    return anchor_evidence(balanced_unit_scores(raw,ag,bg)),raw,ag,bg


def prepare_edges(a,b):
    output={}
    for name,aa,bb in cases(a,b):
        ev,raw,ag,bg=evidence(aa,bb)
        base={(i,j) for i,j,_,_ in ev.anchors}
        output[name]=(ev,base,metrics(base,aa,bb),aa,bb,raw,ag,bg)
    return output


def prepare_work_cases(panels):
    result={}
    for a,x in panels.items():
        for b,y in panels.items():
            ev,raw,ag,bg=evidence(x[0],y[1])
            result[f"{a}/{b}"]=(ev,a==b,balanced_unit_scores(raw,ag,bg))
    return result


def evaluate(policy, edge_cases, work_cases, *, extension=False):
    base_rows={}; veto_rows={}; extended_rows={}; gates={}; docs={}
    for name,(ev,base,bm,a,b,raw,ag,bg) in edge_cases.items():
        retained,info=apply_veto(ev,policy,base)
        base_rows[name]=bm;veto_rows[name]=metrics(retained,a,b)
        gates[name]=info
        if extension:
            if info["passed"]:
                original,features=candidate_features(raw,ag,bg)
                if original!=base:raise ValueError("Baseline mismatch")
                retained=extend(original,features,EXTENSION)
            extended_rows[name]=metrics(retained,a,b)
    for name,(ev,positive,_) in work_cases.items():
        _,info=apply_veto(ev,policy,set())
        docs[name]={"sameWork":positive,**info}
    return base_rows,veto_rows,extended_rows,gates,docs


def summary(base,veto,gates,docs):
    bs,vs=totals(base),totals(veto)
    overlapping=[n for n in base if base[n]["gold"]>0]
    disjoint=[n for n in base if not base[n]["gold"]]
    return {"baseline":bs,"gated":vs,
            "overlappingScenarios":len(overlapping),"retainedOverlappingScenarios":sum(gates[n]["passed"] for n in overlapping),
            "disjointScenarios":len(disjoint),"passedDisjointScenarios":sum(gates[n]["passed"] for n in disjoint),
            "disjointAcceptedEdges":sum(veto[n]["false"] for n in disjoint),
            "lostCorrect":bs["correct"]-vs["correct"],
            "perScenarioNoCorrectLoss":all(veto[n]["correct"]>=base[n]["correct"] for n in overlapping),
            "intactPassed":all(gates[n]["passed"] for n in base if n.endswith("/intact") or n=="intact"),
            "sameWorkCases":sum(x["sameWork"] for x in docs.values()),
            "sameWorkAccepted":sum(x["sameWork"] and x["passed"] for x in docs.values()),
            "differentWorkCases":sum(not x["sameWork"] for x in docs.values()),
            "differentWorkAccepted":sum(not x["sameWork"] and x["passed"] for x in docs.values())}


def structural_eligible(s):
    return (s["perScenarioNoCorrectLoss"] and s["retainedOverlappingScenarios"]==s["overlappingScenarios"]
            and not s["passedDisjointScenarios"])


def identity_eligible(s):
    return s["sameWorkAccepted"]==s["sameWorkCases"] and not s["differentWorkAccepted"]


def eligible(s):
    return structural_eligible(s) and identity_eligible(s)


def select(edge_cases,work_cases):
    options=[];best=None;fallback=None
    for p in policies():
        b,v,_,g,d=evaluate(p,edge_cases,work_cases)
        s=summary(b,v,g,d);qual=eligible(s)
        entry={"policy":p,"summary":s,"eligible":qual}
        options.append(entry)
        rank=(s["gated"]["correct"],-s["gated"]["false"])
        if qual and (best is None or rank>best[0]):best=(rank,entry)
        valid=(s["intactPassed"] and s["sameWorkAccepted"]==s["sameWorkCases"] and
                10*s["gated"]["correct"]>=9*s["baseline"]["correct"])
        key=(-s["disjointAcceptedEdges"],-s["differentWorkAccepted"],
             s["gated"]["correct"],-s["gated"]["false"])
        if valid and (fallback is None or key>fallback[0]):fallback=(key,entry)
    selected=best or fallback
    return (selected[1]["policy"] if selected else None),best is not None,options


def validate_frozen(dev):
    """Validate identities and recompute the declared choice from grid summaries."""
    opts=policies()
    if (dev.get("mode")!="development" or dev.get("rule")!=RULE
            or dev.get("gridSize")!=len(opts) or dev.get("modelSha256")!=MODEL
            or dev.get("selected") not in opts or set(dev.get("audits",{}))!=set(DEV)):
        raise ValueError("Invalid frozen receipt")
    for name in DEV:
        a=dev["audits"][name]
        if (a["manifestSha256"],a["unitsSha256"])!=DEV_PINS[name] or a["modelSha256"]!=MODEL:
            raise ValueError("Wrong development inputs")
    rows=dev["candidateSummaries"]
    if [r["policy"] for r in rows]!=opts:
        raise ValueError("Wrong development grid")
    qualified=[r for r in rows if eligible(r["summary"])]
    if any(r["eligible"]!=eligible(r["summary"]) for r in rows) or dev["eligibleGates"]!=len(qualified):
        raise ValueError("Wrong gate eligibility")
    if qualified:
        selected=max(qualified,key=lambda r:(r["summary"]["gated"]["correct"],-r["summary"]["gated"]["false"]))
    else:
        def usable(r):
            s=r["summary"]
            return s["intactPassed"] and s["sameWorkAccepted"]==s["sameWorkCases"] and 10*s["gated"]["correct"]>=9*s["baseline"]["correct"]
        def key(r):
            s=r["summary"]
            return (-s["disjointAcceptedEdges"],-s["differentWorkAccepted"],s["gated"]["correct"],-s["gated"]["false"])
        selected=max((r for r in rows if usable(r)),key=key,default=None)
    if selected is None or dev["selected"]!=selected["policy"] or dev["developmentGateQualified"]!=bool(qualified):
        raise ValueError("Frozen choice disagrees with development rule")
    return dev["selected"]


def load_qualification(manifest,units,vectors,*,latin_only=False):
    raw=Path(manifest).read_bytes();ur=Path(units).read_bytes()
    if (digest(raw),digest(ur))!=PINS:raise ValueError("Wrong qualification input")
    strings=[r["source"] for r in json.loads(raw)["pairs"]["windows"]["rows"]]
    data=json.loads(ur)
    latin_strings=list(dict.fromkeys(w for side in data["latin"].values() for u in side for w in u["windows"]))
    vr=Path(vectors).read_bytes()
    if latin_only:
        # The manifest puts Latin first. Verify that exact prefix, never use
        # any later (possibly incomplete) Arabic vectors in this result.
        if strings[:len(latin_strings)]!=latin_strings:
            raise ValueError("Latin vectors are not the exact manifest prefix")
        lines=vr.splitlines(keepends=True)
        if len(lines)<len(latin_strings)+1 or not lines[len(latin_strings)].endswith(b"\n"):
            raise ValueError("Incomplete Latin prefix")
        vr=b"".join(lines[:len(latin_strings)+1])
    records=[json.loads(line) for line in vr.splitlines()]
    header={"format":"crispfolio-semantic-diagnostic-v1","inputSha256":PINS[0],"modelSha256":MODEL,
            "prompt":"query: ","count":len(strings),"sequenceSha256":digest(json_bytes(strings))}
    expected=len(latin_strings) if latin_only else len(strings)
    if len(set(strings))!=len(strings) or len(records)!=expected+1 or records[0]!=header:
        raise ValueError("Invalid manifest/cache identity")
    values={}
    for i,r in enumerate(records[1:]):
        v=np.asarray(r["vector"],dtype=np.float64)
        if r["index"]!=i or r["truncated"] is not False or v.shape!=(384,) or not np.isfinite(v).all() or abs(np.linalg.norm(v)-1)>1e-4:
            raise ValueError("Invalid qualification vector")
        values[strings[i]]=v
    def side(rows):
        return [(frozenset([r["ref"]]),np.stack([values[w] for w in r["windows"]])) for r in rows]
    latin=(side(data["latin"]["la"]),side(data["latin"]["en"]))
    arabic={} if latin_only else {k:(side(x["ar"]),side(x["la"])) for k,x in data["arabic"].items()}
    return latin,arabic,{"manifestSha256":PINS[0],"unitsSha256":PINS[1],"vectorSha256":digest(vr),"uniqueVectors":expected,"manifestVectors":len(strings),"scope":"latin-prefix" if latin_only else "full","modelSha256":MODEL,"truncatedVectors":0}


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("mode",choices=("development","qualification","qualification-latin"))
    p.add_argument("--panel",nargs=3,action="append",required=True);p.add_argument("--development-receipt");p.add_argument("--dart-fixture",type=Path)
    args=p.parse_args()
    if args.mode=="development":
        if len(args.panel)!=3 or args.development_receipt:raise ValueError("Need three development inputs")
        panels={};audits={};edge_cases={}
        for name,paths in zip(DEV,args.panel):
            a,b,audit=load(name,*paths);panels[name]=(a,b);audits[name]=audit
            edge_cases.update({f"{name}/{k}":v for k,v in prepare_edges(a,b).items()})
        work_cases=prepare_work_cases(panels);chosen,qualified,options=select(edge_cases,work_cases)
        frozen={"selected":chosen,"developmentGateQualified":qualified,"gridSize":len(options),
                "eligibleGates":sum(x["eligible"] for x in options),
                "candidateSummaries":options}
    else:
        if len(args.panel)!=1 or not args.development_receipt:raise ValueError("Need frozen development receipt")
        raw=Path(args.development_receipt).read_bytes();dev=json.loads(raw)
        chosen=validate_frozen(dev)
        a,arabic,audit=load_qualification(*args.panel[0],latin_only=args.mode=="qualification-latin");audits={"qualification":audit}
        edge_cases=prepare_edges(*a);work_cases=prepare_work_cases(arabic)
        frozen={"selected":chosen,"developmentGateQualified":dev["developmentGateQualified"],"developmentReceiptSha256":digest(raw)}
    if chosen is None:
        print(json.dumps({"mode":args.mode,"rule":RULE,"modelSha256":MODEL,"audits":audits,**frozen},indent=2))
        return
    b,v,e,g,d=evaluate(chosen,edge_cases,work_cases,extension=True)
    if args.dart_fixture is not None:
        # Temporary local numeric fixture only, not a published receipt.
        numeric=[(ev,balanced_unit_scores(raw,ag,bg)) for ev,_,_,_,_,raw,ag,bg in edge_cases.values()]
        numeric.extend((ev,mat) for ev,_,mat in work_cases.values())
        rows=[]
        for ev,mat in numeric:
            links,info=apply_veto(ev,chosen,{(i,j) for i,j,_,_ in ev.anchors})
            rows.append({"matrix":mat.tolist(),"expected":info,"links":[list(pair) for pair in sorted(links)]})
        args.dart_fixture.write_bytes(json_bytes({"policy":chosen,"cases":rows}))
    s=summary(b,v,g,d);extension_safe=all(e[n][k]<=b[n][k] for n in b for k in ("false","absentSourceEdges","absentTargetEdges"))
    print(json.dumps({"mode":args.mode,"rule":RULE,"modelSha256":MODEL,"audits":audits,**frozen,
                      "summary":s,"extensionSummary":totals(e),"extensionRelativeSafety":extension_safe,
                      **({"gateQualified":eligible(s)} if args.mode=="development" else {
                          "structuralGateQualified":structural_eligible(s),
                          "workIdentityGateQualified":None if args.mode=="qualification-latin" else identity_eligible(s),
                          "gateQualified":args.mode!="qualification-latin" and eligible(s) and frozen["developmentGateQualified"],
                          "extensionStrictRecallGain":totals(e)["correct"]>totals(b)["correct"],
                      }),"readerPromotion":False,
                      "scenarios":{k:{"baseline":b[k],"veto":v[k],"extension":e[k],"gate":g[k]} for k in b},
                      "workIdentityControls":d},indent=2))


if __name__=="__main__":main()
