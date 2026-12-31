"""Length-aware support: develop on three already examined chapter works,
then freeze a shared policy and gate before an untouched Avicenna panel.
"""
import argparse
import itertools
import json
from pathlib import Path

import benchmark_paragraph_splits as old
from semantic_length_support import build_evidence, proposal, apply_gate

DEV=("chapter-confirmation","meteorology-confirmation","causis-replay")
QUAL="avic-generation"
PINS={s:old.PINS[s] for s in DEV}
PINS[QUAL]=("974710f42694c0b7c5c6d07c9ee2ae51a14dc30a9d91f21bf02fab86cfef6a66","926e0ed8a69a99768e90dfe4dfe6fcc3f94dbb34898f8c5c0929a4a44823ff20")
RULE=("Preserve reciprocal balanced-window unit-CSLS. Distinct directional window evidence per edge and "
      "ceil(scale*sqrt(windowCount)) votes per member, capped at its window count. "
      "Optional footprint correction requires votes beyond the opposing group share of the window pool. "
      "Gate additional links on supported baseline anchors plus separately computed unit-level directional margin "
      "(same embeddings, different scale). All three examined chapter works are development; select one shared "
      "policy/gate with no increases in wrong or absent-direction links per scenario (including reverse-disjoint and cross-work development negatives), maximize correct then "
      "stable grid order. Freeze before untouched Avicenna scores. No production promotion.")


def policies():
    return [dict(rawFloor=f,outsideMargin=m,voteScale=s,minDistinct=d,footprintCorrection=c)
            for f,m,s,d,c in itertools.product((.70,.78,.84),(.0,.01,.025),(.5,1.,1.5,2.),(1,2),(False,True))]


def gates():
    return [dict(minimumAnchors=n,minimumFraction=f,unitMargin=m)
            for n,f,m in itertools.product((1,2,3),(.0,.15,.3),(.0,.01,.025))]


def load_panel(split, directory):
    old.PINS[split]=PINS[split]
    root=Path(directory)
    unitfile=root/("chapters.json" if split=="causis-replay" else "units.json")
    return old.load(split,root/"encoding.json",unitfile,root.parent/(root.name+"-vectors.jsonl"))


def prepare(split, root):
    a,b,audit=load_panel(split,root)
    cases={}
    extra=[("disjointReverse",a[-(len(a)//2):],b[:len(b)//2])]
    for n,aa,bb in list(old.scenarios(a,b,split=="causis-replay"))+extra:
        av,ag=old.pack(aa);bv,bg=old.pack(bb)
        cases[split+"/"+n]=(aa,bb,build_evidence(av@bv.T,ag,bg))
    return cases,audit


def cross_work(first,second):
    # Namespace labels solely for the evaluator. Both pools are genuine
    # historical prose, not artificially random vectors.
    a=[(frozenset("a:"+x for x in refs),v) for refs,v in first]
    b=[(frozenset("b:"+x for x in refs),v) for refs,v in second]
    av,ag=old.pack(a);bv,bg=old.pack(b)
    return a,b,build_evidence(av@bv.T,ag,bg)


def summarize(rows):return old.totals(rows)


def base_score(cases):
    return {n:old.metrics(e[0],a,b) for n,(a,b,e) in cases.items()}


def proposed(cases,pol):
    return {n:proposal(e,pol) for n,(_,_,e) in cases.items()}


def gated_score(cases, proposals, gate, cached_metrics=None):
    rows={}; evidence={}
    for n,(a,b,e) in cases.items():
        expanded,anchors,size=proposals[n]
        edges,count,passed=apply_gate(e[0],expanded,anchors,size,gate)
        rows[n]=old.metrics(edges,a,b) if cached_metrics is None else cached_metrics[n][int(passed)]
        evidence[n]={"supportedAnchors":count,"minimumPoolUnits":size,"gatePassed":passed,
                     "unfilteredAdditionalEdges":len(expanded-e[0])}
        if n=="causis-replay/intact":
            # Evaluation only; the candidate functions never receive refs.
            evidence[n]["chapterIVEdges"]=sum("4" in a[i][0] and "4" in b[j][0] for i,j in edges)
    return rows,evidence


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("mode",choices=("development","qualification"))
    p.add_argument("root",type=Path)
    p.add_argument("--development-receipt",type=Path)
    args=p.parse_args()
    ps,gs=policies(),gates()
    choice=None;eligible=0
    cases={};audits={}
    def load_cases(names):
        for split in names:
            directory=args.root/("causis" if split=="causis-replay" else split)
            rows,audit=prepare(split,directory)
            cases.update(rows);audits[split]=audit
    if args.mode=="development":
        if args.development_receipt:raise ValueError("Unexpected qualification receipt")
        load_cases(DEV)
        a,b,_=cases[DEV[0]+"/intact"];c,d,_=cases[DEV[1]+"/intact"]
        cases["cross-work/abu-to-meteorology"]=cross_work(a,d)
        cases["cross-work/meteorology-to-abu"]=cross_work(c,b)
        base=base_score(cases);best=summarize(base)["correct"]
        for pol in ps:
            proposals=proposed(cases,pol)
            cached={n:(base[n],old.metrics(proposals[n][0],a,b)) for n,(a,b,_) in cases.items()}
            for gate in gs:
                scored,_=gated_score(cases,proposals,gate,cached)
                if old.safe(scored,base):
                    eligible+=1
                    correct=summarize(scored)["correct"]
                    if correct>best:
                        choice={"policy":pol,"gate":gate};best=correct
        frozen={"selected":choice,"eligiblePolicies":eligible}
    else:
        if args.development_receipt is None:raise ValueError("Missing frozen development receipt")
        raw=args.development_receipt.read_bytes();dev=json.loads(raw)
        if (dev["mode"]!="development" or dev["rule"]!=RULE or dev["gridSize"]!=len(ps)*len(gs)
            or set(dev["audits"])!=set(DEV) or any(dev["audits"][s]["manifestSha256"]!=PINS[s][0]
              or dev["audits"][s]["unitsSha256"]!=PINS[s][1] or dev["audits"][s]["modelSha256"]!=old.MODEL for s in DEV)):
            raise ValueError("Invalid frozen receipt")
        choice=dev["selected"]
        if choice is not None and (choice["policy"] not in ps or choice["gate"] not in gs):
            raise ValueError("Unknown frozen selection")
        frozen={"selected":choice,"developmentReceiptSha256":old.digest(raw)}
        load_cases((QUAL,));base=base_score(cases)
    if choice is None:out,evidence=base,{}
    else:out,evidence=gated_score(cases,proposed(cases,choice["policy"]),choice["gate"])
    bs,ss=summarize(base),summarize(out)
    print(json.dumps({"mode":args.mode,"rule":RULE,"gridSize":len(ps)*len(gs),"audits":audits,**frozen,
      "baseline":bs,"selectedSummary":ss,"safetyPassed":old.safe(out,base),"strictRecallGain":ss["correct"]>bs["correct"],
      "qualifies":args.mode=="qualification" and old.safe(out,base) and ss["correct"]>bs["correct"],
      "readerPromotion":False,
      "scenarios":{n:{"baseline":base[n],"selected":out[n],"evidence":evidence.get(n)} for n in cases}},indent=2))


if __name__=="__main__":main()
