"""Refinement after the first held-out panel failed: freeze overlap gate on
both examined works, then score two new independent chapter panels.
"""
import argparse
import itertools
import json
from pathlib import Path
import numpy as np

from benchmark_paragraph_splits import (PINS,RULE,MODEL,load,scenarios,pack,metrics,totals,safe,digest)
from semantic_split_support import candidate_features,guarded_extension

GATE_RULE=("Keep the original frozen size-aware policy unchanged. After the failed On Plants evaluation, "
           "treat Alcabitius and On Plants as development for this separate refinement. "
           "Require a minimum count and fraction of independent pre-existing reciprocal baseline links "
           "with the same bidirectional window-support policy before adding any links. "
           "Select one gate shared across both works, no added wrong-reference or absent-direction links "
           "in any development scenario; maximize correct, stable grid ties. Freeze before both new "
           "chapter-work confirmations; no refit or reader default change.")


def grid():
    return [{"minimumAnchors":n,"minimumAnchorFraction":f}
            for n,f in itertools.product((1,2,3,4),(.05,.1,.15,.2,.3,.4))]


def prepare(a,b):
    cases={}
    for n,aa,bb in scenarios(a,b):
        av,ag=pack(aa);bv,bg=pack(bb)
        base,features,anchors=candidate_features(av@bv.T,ag,bg,include_anchors=True)
        cases[n]=(aa,bb,base,features,anchors)
    return cases


def score(cases,policy,gate):
    rows={}; evidence={}
    for n,(a,b,base,features,anchors) in cases.items():
        edges,anchor_count,passed=guarded_extension(base,features,anchors,policy,gate,len(a),len(b))
        rows[n]=metrics(edges,a,b)
        evidence[n]={"supportedAnchors":anchor_count,"minimumPoolUnits":min(len(a),len(b)),"gatePassed":passed}
    return rows,evidence


def base_score(cases):
    return {n:metrics(base,a,b) for n,(a,b,base,_,_) in cases.items()}


def load_spec(split, paths):
    a,b,audit=load(split,*paths)
    return prepare(a,b),audit


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("mode",choices=("development","chapter-confirmation","meteorology-confirmation"))
    p.add_argument("manifest");p.add_argument("units");p.add_argument("vectors")
    p.add_argument("--second",nargs=3)
    p.add_argument("--original-receipt",required=True)
    p.add_argument("--gate-receipt")
    args=p.parse_args()
    raw=Path(args.original_receipt).read_bytes();orig=json.loads(raw)
    if (orig["split"]!="development" or orig["rule"]!=RULE or orig["manifestSha256"]!=PINS["development"][0]
        or orig["modelSha256"]!=MODEL or orig["selected"] is None):
        raise ValueError("Invalid original receipt")
    policy=orig["selected"]
    opts=grid()
    if args.mode=="development":
        if not args.second or args.gate_receipt: raise ValueError("Need both examined development panels")
        groups={};audits={}
        for split,paths in (("development",(args.manifest,args.units,args.vectors)),("qualification",args.second)):
            cases,audit=load_spec(split,paths);audits[split]=audit
            groups.update({f"{split}/{k}":v for k,v in cases.items()})
        base=base_score(groups);best=totals(base)["correct"];chosen=None;n=0
        for gate in opts:
            out,_=score(groups,policy,gate)
            if safe(out,base):
                n+=1
                correct=totals(out)["correct"]
                if correct>best: chosen,best=gate,correct
        frozen={"selectedGate":chosen,"eligibleGates":n}
    else:
        if args.second or not args.gate_receipt: raise ValueError("Need frozen gate receipt only")
        frozen_raw=Path(args.gate_receipt).read_bytes();dev=json.loads(frozen_raw)
        if (dev["mode"]!="development" or dev["rule"]!=GATE_RULE or dev["originalReceiptSha256"]!=digest(raw)
            or dev["gridSize"]!=len(opts) or dev["splitPolicy"]!=policy
            or any(dev["audits"][s]["manifestSha256"]!=PINS[s][0] for s in ("development","qualification"))):
            raise ValueError("Invalid gate receipt")
        chosen=dev["selectedGate"]
        if chosen is not None and chosen not in opts: raise ValueError("Unknown frozen gate")
        groups,audit=load_spec(args.mode,(args.manifest,args.units,args.vectors))
        audits={args.mode:audit};base=base_score(groups)
        frozen={"selectedGate":chosen,"gateReceiptSha256":digest(frozen_raw)}
    out,evidence=(base,{}) if chosen is None else score(groups,policy,chosen)
    bs,ss=totals(base),totals(out)
    print(json.dumps({"mode":args.mode,"rule":GATE_RULE,"originalReceiptSha256":digest(raw),
                      "splitPolicy":policy,"gridSize":len(opts),"audits":audits,**frozen,
                      "baseline":bs,"selectedSummary":ss,"safetyPassed":safe(out,base),
                      "strictRecallGain":ss["correct"]>bs["correct"],
                      "qualifies":args.mode!="development" and safe(out,base) and ss["correct"]>bs["correct"],
                      "readerPromotion":False,
                      "scenarios":{k:{"baseline":base[k],"selected":out[k],
                                      "overlapEvidence":evidence.get(k)} for k in groups}},indent=2))


if __name__=="__main__":
    main()
