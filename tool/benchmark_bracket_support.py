"""Freeze a bracket extension on previously evaluated panels; replay fresh panels separately."""
import argparse
import itertools
import json
from pathlib import Path
import benchmark_length_support as length
import benchmark_paragraph_splits as old
from semantic_bracket_support import bracket_features, extend_brackets

DEV=(*length.DEV,length.QUAL)
PREVIOUS=dict(policy=dict(rawFloor=.70,outsideMargin=.01,voteScale=1.,minDistinct=1,footprintCorrection=False),
              gate=dict(minimumAnchors=2,minimumFraction=0.,unitMargin=0.))
RULE="Closed consecutive reciprocal-anchor gap, exact 1:2 or 2:1 only; no crossed anchors. Require distinct winner coverage, joint gain, local flank contrast, bounded global loss and absolute cosine. Preserve the frozen length-aware policy. Development selects only zero-extra-false policies in each scenario, prioritizing Liber de causis IV then total correct. Freeze before new panels; no production promotion."


def policies():
    return [dict(anchorMargin=a,voteFraction=v,unionGain=g,flankMargin=f,globalLoss=l,rawMean=r)
            for a,v,g,f,l,r in itertools.product((0.,.002,.005),(.15,.25,.35),(.001,.003,.005), (0.,.005,.01),(.006,.01,.02),(.80,.84,.86))]


def prepare(a,b):
    av,ag=old.pack(a);bv,bg=old.pack(b);raw=av@bv.T
    e=length.build_evidence(raw,ag,bg)
    out,anchors,size=length.proposal(e,PREVIOUS["policy"])
    previous,_,_=length.apply_gate(e[0],out,anchors,size,PREVIOUS["gate"])
    features=bracket_features(raw,ag,bg,e[0],e[3])
    return a,b,e[0],previous,features


def rows_for(a,b,name,*,natural=False):
    scenarios=list(old.scenarios(a,b,natural))
    scenarios.append(("disjointReverse",a[-(len(a)//2):],b[:len(b)//2]))
    # Preserve real segmentation as-is; shuffle without synthetic merging.
    if natural:scenarios.append(("reversedTarget",a,list(reversed(b))))
    return {name+"/"+n:prepare(x,y) for n,x,y in scenarios}


def score(cases,policy):
    rows={}
    for n,(a,b,base,prev,features) in cases.items():
        edges=prev if policy is None else extend_brackets(base,prev,features,policy)
        rows[n]=old.metrics(edges,a,b)
        if n=="causis-replay/intact":
            rows[n]["chapterIVEdges"]=sum("4" in a[i][0] and "4" in b[j][0] for i,j in edges)
    return rows


def summary(rows):return old.totals({n:{k:v for k,v in row.items() if k!="chapterIVEdges"} for n,row in rows.items()})


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("mode",choices=("development","qualification"));p.add_argument("root",type=Path)
    p.add_argument("--development-receipt",type=Path);args=p.parse_args()
    cases={};audits={}
    if args.mode=="development":
        for name in DEV:
            a,b,audit=length.load_panel(name,args.root/("causis" if name=="causis-replay" else name))
            cases.update(rows_for(a,b,name,natural=name=="causis-replay"));audits[name]=audit
        for first,second in ((DEV[0],DEV[1]),(DEV[1],DEV[0])):
            a=cases[first+"/intact"][0];b=cases[second+"/intact"][1]
            # Make disjoint references explicit, not artificially random vectors.
            b=[(frozenset("other:"+r for r in refs),v) for refs,v in b]
            cases["cross-work/"+first+"-"+second]=prepare(a,b)
        base=score(cases,None);choice=None;eligible=0
        best=(base["causis-replay/intact"]["chapterIVEdges"],summary(base)["correct"])
        for policy in policies():
            out=score(cases,policy)
            if old.safe(out,base):
                eligible+=1;key=(out["causis-replay/intact"]["chapterIVEdges"],summary(out)["correct"])
                if key>best:choice,best=policy,key
        frozen=dict(selected=choice,eligiblePolicies=eligible)
    else:
        if not args.development_receipt:raise ValueError("Missing frozen development receipt")
        from prepare_natural_boundary_panels import load_panel, PANELS
        from prepare_bible_boundary_panels import load_panel as load_bible, PANELS as BIBLE
        receipt=args.development_receipt.read_bytes();dev=json.loads(receipt)
        if dev["rule"]!=RULE or dev["mode"]!="development" or dev["previous"]!=PREVIOUS or dev["selected"] not in policies() or set(dev["audits"])!=set(DEV):
            raise ValueError("Invalid frozen selection")
        if not dev["safetyPassed"] or dev["readerPromotion"] or dev["gridSize"]!=len(policies()) or any(
                dev["audits"][n]["manifestSha256"]!=length.PINS[n][0] or
                dev["audits"][n]["unitsSha256"]!=length.PINS[n][1] or
                dev["audits"][n]["modelSha256"]!=old.MODEL for n in DEV):
            raise ValueError("Unverified development receipt")
        choice=dev["selected"];frozen=dict(selected=choice,developmentReceiptSha256=old.digest(receipt))
        for name in PANELS:
            a,b,audit=load_panel(args.root,name)
            cases.update(rows_for(a,b,name,natural=PANELS[name]["natural"]));audits[name]=audit
        for name in BIBLE:
            a,b,audit=load_bible(args.root,name)
            cases.update(rows_for(a,b,name,natural=True));audits[name]=audit
        for first,second in (("zahel-elections","albat-stars"),("albat-stars","zahel-elections"),
                             ("bible-job16","bible-num20"),("bible-num20","bible-job16")):
            a=cases[first+"/intact"][0];b=cases[second+"/intact"][1]
            b=[(frozenset("other:"+r for r in refs),v) for refs,v in b]
            cases["cross-work/"+first+"-"+second]=prepare(a,b)
        base=score(cases,None)
    out=score(cases,choice);raw={n:old.metrics(e,a,b) for n,(a,b,e,_,_) in cases.items()}
    # Separate comparator: isolate the added rule from earlier experimental
    # length-aware links, which may themselves fail on a new distribution.
    bracket_only={n:old.metrics(e if choice is None else extend_brackets(e,e,f,choice),a,b)
                  for n,(a,b,e,_,f) in cases.items()}
    panels={}
    for name in audits:
        ns=[n for n in cases if n.startswith(name+"/")]
        def sub(rows):return {n:rows[n] for n in ns}
        panels[name]=dict(reciprocalBaseline=summary(sub(raw)),previous=summary(sub(base)),
            selected=summary(sub(out)),bracketOnly=summary(sub(bracket_only)),
            relativeSafety=old.safe(sub(out),sub(base)),absoluteRelativeSafety=old.safe(sub(out),sub(raw)),
            bracketOnlySafety=old.safe(sub(bracket_only),sub(raw)),
            incrementalRecallGain=summary(sub(out))["correct"]>summary(sub(base))["correct"])
    print(json.dumps(dict(mode=args.mode,rule=RULE,previous=PREVIOUS,gridSize=len(policies()),audits=audits,**frozen,
      reciprocalBaseline=summary(raw),previousSummary=summary(base),selectedSummary=summary(out),
      safetyPassed=old.safe(out,base) and old.safe(out,raw),strictRecallGain=summary(out)["correct"]>summary(base)["correct"],
      bracketOnlySummary=summary(bracket_only),bracketOnlySafety=old.safe(bracket_only,raw),panels=panels,
      readerPromotion=False,scenarios={n:dict(reciprocalBaseline=raw[n],previous=base[n],selected=out[n],bracketOnly=bracket_only[n],
        bracketCandidates=len(cases[n][-1])) for n in cases}),indent=2))


if __name__=="__main__":main()
