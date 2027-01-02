#!/usr/bin/env python3
"""Frozen raw/centered length-policy transfer and corroborated split repairs.

The same absolute raw cosine supports both views; centered routing changes
only outside competitors. A new complete-block consensus permits weaker
raw directional margins/coverage only when centered evidence corroborates
the entire block. Select on examined panels, freeze on untouched works.
"""
import argparse
from itertools import product
import json
from pathlib import Path

import numpy as np

from benchmark_parallel_robustness import normalized, read_inputs
from benchmark_paragraph_splits import metrics, pack, scenarios, totals
from benchmark_tatoeba_retrieval import csls, digest
from semantic_length_support import (apply_gate, build_evidence, eligible_blocks,
                                     nonconflicting_extension, proposal)

RULE=("Fixed prior raw/centered/strict-consensus diagnostics. For novel full-block "
      "corroboration, preserve the prior raw extension, relax only raw directional "
      "vote scale/outside margin, require complete centered blocks and both anchor "
      "gates, abstain on conflicting additions. Select only on development, no "
      "per-case correct losses or new wrong/absent edges versus the raw extension "
      "or reciprocal baseline, positive gain over the raw extension. Freeze before "
      "qualification. No production promotion.")


def split_units(units, offset=0):
    """Split eligible units at the actual midpoint WINDOW boundary.

    The synthetic pieces inherit their original reference as a structural
    proxy; no claim that both contain equally much translated content.
    """
    out = []
    for i, (refs, v) in enumerate(units):
        if i % 3 == offset and len(v) >= 2:
            mid = len(v)//2
            out.extend([(refs,v[:mid]),(refs,v[mid:])])
        else:
            out.append((refs,v))
    return out


def split_scenarios(a,b):
    yield from scenarios(a,b)
    yield "sourceSplits", split_units(a), b
    yield "targetSplits", a, split_units(b,1)
    yield "sourceSplitsTargetOmission", split_units(a), [x for i,x in enumerate(b) if i%5!=0]
    yield "targetSplitsPermutation", a[::2]+a[1::2], split_units(b,1)


def routed_evidence(a,b):
    av,ag = pack(a)
    bv,bg = pack(b)
    raw = av@bv.T
    centered = normalized(av-av.mean(axis=0))@normalized(bv-bv.mean(axis=0)).T
    raw_ev=build_evidence(raw,ag,bg)
    center_ev=build_evidence(raw,ag,bg,routing=csls(centered))
    if raw_ev[0]!=center_ev[0]:
        raise ValueError("Routing changed the fixed baseline")
    return raw_ev,center_ev


def fixed_predictions(evidence,chosen):
    outputs={}
    base=evidence[0][0]
    gates={}
    for name,ev in zip(("raw","centered"),evidence):
        expanded,anchors,size=proposal(ev,chosen["policy"])
        outputs[name],_,gates[name]=apply_gate(base,expanded,anchors,size,chosen["gate"])
    return dict(baseline=base,raw=outputs["raw"],centered=outputs["centered"],
                consensus=outputs["raw"] & outputs["centered"]),gates


def hybrid_policies():
    return [dict(rawVoteScale=v,rawOutsideMargin=m,centerVoteScale=c)
            for v,m,c in product((.25,.5,.75,1.),(0.,.005,.01),(.5,.75,1.))]


def hybrid(evidence,fixed,gates,chosen,policy):
    if policy is None or not all(gates.values()):
        return fixed["raw"]
    re,ce=evidence
    rawpol=dict(chosen["policy"],voteScale=policy["rawVoteScale"],outsideMargin=policy["rawOutsideMargin"])
    centerpol=dict(chosen["policy"],voteScale=policy["centerVoteScale"])
    r=set(eligible_blocks(re[1],rawpol,re[-1]))
    c=set(eligible_blocks(ce[1],centerpol,ce[-1]))
    # An entire 1:2/2:1 block must be corroborated. Do not retain half
    # a split merely because the same edge appeared in a different block.
    current=fixed["raw"]
    additions=[]
    for block in r&c:
        if not block-current:
            continue
        aa={i for i,j in block};bb={j for i,j in block}
        if any((i in aa or j in bb) and (i,j) not in block for i,j in current):
            continue
        additions.append(block)
    return nonconflicting_extension(current,additions)


def safe_against(new,old):
    return new["correct"]>=old["correct"] and all(new[k]<=old[k]
        for k in ("false","absentSourceEdges","absentTargetEdges"))


def evaluate_hybrid(items,chosen,policy):
    result={}
    for name,a,b,ev,fixed,gates in items:
        result[name]=metrics(hybrid(ev,fixed,gates,chosen,policy),a,b)
    return result


def selection(items,chosen,base,raw):
    best=totals(raw)["correct"]
    eligible=0
    selected=None
    for p in hybrid_policies():
        result=evaluate_hybrid(items,chosen,p)
        if all(safe_against(r,base[k]) and safe_against(r,raw[k]) for k,r in result.items()):
            num=totals(result)["correct"]
            if num>totals(raw)["correct"]:
                eligible+=1
                if num>best:
                    best,selected=num,p
    return selected,eligible


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory",type=Path)
    parser.add_argument("cache",type=Path)
    parser.add_argument("--length-receipt",type=Path,required=True)
    parser.add_argument("--development-receipt",type=Path)
    args = parser.parse_args()
    manifest,vectors,audit=read_inputs(args.directory,args.cache)
    if manifest["maxWindowsPerUnit"] is not None:
        raise ValueError("Need full windows")
    raw=args.length_receipt.read_bytes()
    receipt=json.loads(raw)
    chosen=receipt["selected"]
    if (receipt["mode"]!="development" or not receipt["safetyPassed"] or not chosen or
            chosen["policy"]!={"rawFloor":.7,"outsideMargin":.01,"voteScale":1.,
                               "minDistinct":1,"footprintCorrection":False} or
            chosen["gate"]!={"minimumAnchors":2,"minimumFraction":0.,"unitMargin":0.}):
        raise ValueError("Wrong previously frozen length policy")
    cases={}
    items=[]
    for panel in manifest["panels"]:
        def side(units):
            return [(frozenset([u["ref"]]),vectors[u["windows"]]) for u in units]
        if "intact" in panel["cases"]:
            aa,bb=map(side,panel["cases"]["intact"])
            # Independent sentence pairs are evaluated by the one-to-one
            # benchmark, not fabricated into long passage boundary cases.
            if "independent" in panel["labelKind"]:
                continue
            candidates=split_scenarios(aa,bb)
        else:
            aa,bb=map(side,panel["cases"]["cross-work"])
            candidates=[("cross-work",aa,bb)]
        for name,a,b in candidates:
            name=panel["id"]+"/"+name
            ev=routed_evidence(a,b)
            fixed,gates=fixed_predictions(ev,chosen)
            items.append((name,a,b,ev,fixed,gates))
            cases[name]={key:metrics(edges,a,b) for key,edges in fixed.items()}
    keys=("baseline","raw","centered","consensus","hybrid")
    base={k:r["baseline"] for k,r in cases.items()}
    old={k:r["raw"] for k,r in cases.items()}
    split=manifest["split"]
    frozen=None
    ids=sorted({p["id"] for p in manifest["panels"]})
    if split=="development":
        selected,eligible=selection(items,chosen,base,old)
    elif split=="qualification":
        if not args.development_receipt:
            raise ValueError("Need a frozen development receipt")
        devraw=args.development_receipt.read_bytes()
        dev=json.loads(devraw)
        if (dev["split"]!="development" or dev["rule"]!=RULE or
                dev["lengthReceiptSha256"]!=digest(raw) or
                dev["audit"]["modelSha256"]!=audit["modelSha256"] or
                dev["audit"]["encodingSha256"]==audit["encodingSha256"] or
                set(ids)&set(dev["panelIds"]) or
                (dev["selected"] is not None and dev["selected"] not in hybrid_policies())):
            raise ValueError("Wrong frozen development receipt")
        selected,eligible,frozen=dev["selected"],None,digest(devraw)
    else:
        raise ValueError("Wrong split")
    h=evaluate_hybrid(items,chosen,selected)
    for k,out in h.items():
        cases[k]["hybrid"]=out
    summary={key:totals({name:r[key] for name,r in cases.items()}) for key in keys}
    baseline=summary["baseline"]
    safe={key:all(safe_against(r[key],r["baseline"]) for r in cases.values()) for key in keys}
    incremental=all(safe_against(r["hybrid"],r["raw"]) for r in cases.values())
    print(json.dumps(dict(schema="parallel-window-splits-v1",split=split,rule=RULE,
                          audit=audit,panelIds=ids,lengthReceiptSha256=digest(raw),policy=chosen,
                          gridSize=len(hybrid_policies()),eligiblePolicies=eligible,selected=selected,
                          developmentReceiptSha256=frozen,summary=summary,safe=safe,
                          strictGain={key:summary[key]["correct"]>baseline["correct"] for key in keys},
                          hybridIncrementalSafety=incremental,
                          hybridQualified=bool(split=="qualification" and selected and safe["hybrid"] and incremental and
                                               summary["hybrid"]["correct"]>summary["raw"]["correct"]),
                          readerPromotion=False,cases=cases),indent=2))


if __name__=="__main__":
    main()
