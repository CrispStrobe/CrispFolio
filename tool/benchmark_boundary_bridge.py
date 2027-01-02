"""Frozen partial boundary bridge evaluation; historical and synthetic separate."""
import argparse
from itertools import product
import json
from pathlib import Path
import numpy as np
import benchmark_paragraph_splits as old
import benchmark_length_support as length
import benchmark_bracket_support as bracket
from semantic_bracket_support import bracket_features, extend_brackets
from semantic_boundary_bridge import boundary_vectors, bridge_features, extend_bridges
from prepare_natural_boundary_panels import load_panel, PANELS
from prepare_bible_boundary_panels import load_panel as load_bible, PANELS as BIBLE
from prepare_boundary_bridge_panels import load_bundle, FRESH, OLD_BIBLE

ROOT=Path(__file__).parent.parent/"docs/benchmarks"
BRACKET=json.loads((ROOT/"alcorpus-bracket-development.json").read_text())["selected"]
INITIAL_RULE="Three-edge order-sensitive local bridge; require both diagonal reciprocal anchors or one exact bracketed missing diagonal, distinct cross-boundary evidence versus the two original boundary choices, bounded global loss, positive opposite-direction contrast, and trimmed interior evidence for missing diagonal. Preserve frozen length and bracket links; select on previously scored works + window shifts, prioritizing total correct, then Plants II.6/7; every development scenario must add zero wrong/absent edges. Raw and normalized Arabic verse inputs are explicit separate comparators. No reader promotion."

RULE=INITIAL_RULE+" Second development grid excludes two-existing-diagonal bridges (initial 324-policy grid had no safe choice); require stronger opposite-direction contrast and test broader global-loss caps only in exact closed gaps."

def initial_policies():
    return [dict(anchorMargin=a,boundaryMargin=b,globalLoss=l,rawCosine=r,gapMargin=g)
            for a,b,l,r,g in product((0.,.002,.005),(0.,.005,.01,.02),(.006,.015,.03),(.78,.82,.86),(-.04,-.015,0.))]

def policies():
    return [dict(anchorMargin=a,boundaryMargin=b,globalLoss=l,rawCosine=r,gapMargin=g,
                 oppositeMargin=o,closedGapOnly=True)
            for a,b,l,r,g,o in product((0.,.002,.005),(0.,.005,.01),(.03,.06,.08),
                                      (.78,.82,.86),(-.04,-.015,0.),(0.,.015,.025,.035))]


def shifted(side,offset,direction):
    """Move one/two contiguous windows across disjoint adjacent boundaries.

    Only used for units with single known gold memberships; the receiver
    takes both IDs, and the donor retains at least one original window.
    The matcher never sees those memberships.
    """
    if direction not in ("earlier","later"):raise ValueError("Invalid direction")
    if any(len(r)!=1 for r,_ in side):raise ValueError("Not a 1:1 development witness")
    out=list(side)
    for i in range(offset,len(out)-1,3):
        ar,a=out[i];br,b=out[i+1]
        if direction=="earlier" and len(b)>=2:
            k=min(2,max(1,len(b)//3))
            out[i]=(ar|br,np.vstack((a,b[:k])))
            out[i+1]=(br,b[k:])
        elif direction=="later" and len(a)>=2:
            k=min(2,max(1,len(a)//3))
            out[i]=(ar,a[:-k])
            out[i+1]=(ar|br,np.vstack((a[-k:],b)))
    return out


def prepare(a,b,aux=None):
    av,ag=old.pack(a);bv,bg=old.pack(b);raw=av@bv.T
    e=length.build_evidence(raw,ag,bg)
    out,anchors,size=length.proposal(e,bracket.PREVIOUS["policy"])
    prior,_,_=length.apply_gate(e[0],out,anchors,size,bracket.PREVIOUS["gate"])
    previous=extend_brackets(e[0],prior,bracket_features(raw,ag,bg,e[0],e[3]),BRACKET)
    if aux:
        va=np.vstack([aux[0][id(v)] for _,v in a]);vb=np.vstack([aux[1][id(v)] for _,v in b])
    else:
        va=boundary_vectors([v for _,v in a]);vb=boundary_vectors([v for _,v in b])
    features=bridge_features(raw,ag,bg,e[0],e[3],va@vb.T)
    return a,b,e[0],previous,features


def rows_for(a,b,name,natural=False,aux=None):
    cases=list(old.scenarios(a,b,natural))
    cases.extend([("disjointReverse",a[-(len(a)//2):],b[:len(b)//2])])
    if natural:cases.append(("reversedTarget",a,list(reversed(b))))
    return {name+"/"+n:prepare(x,y,aux) for n,x,y in cases}


def shifts_for(a,b,name):
    out={}
    for direction in ("earlier","later"):
        for offset in (0,1):
            aa=shifted(a,offset,direction);bb=shifted(b,offset,direction)
            sidecases=[("source",aa,b),("target",a,bb),
                       ("sourceOmission",aa,[u for i,u in enumerate(b) if i%4!=0]),
                       ("targetOmission",[u for i,u in enumerate(a) if i%4!=0],bb),
                       ("sourceReversed",aa,list(reversed(b))),("targetReversed",list(reversed(a)),bb)]
            for label,x,y in sidecases:
                out[name+"/shift-"+direction+"-"+str(offset)+"-"+label]=prepare(x,y)
    return out


def cross(a,b):
    # For intentionally disjoint works only, namespace evaluator labels.
    return prepare(a,[(frozenset("other:"+r for r in refs),v) for refs,v in b])


def gold_edges(a,b):
    return {(i,j) for i,(r,_) in enumerate(a) for j,(s,_) in enumerate(b) if r&s}


def score(cases,policy,cache=None):
    rows={}
    for n,(a,b,base,prev,f) in cases.items():
        edges=prev if policy is None else extend_bridges(base,prev,f,policy)
        key=frozenset(edges)
        if cache is None:rows[n]=old.metrics(edges,a,b)
        else:
            memo=cache.setdefault(n,{})
            if key not in memo:memo[key]=old.metrics(edges,a,b)
            rows[n]=memo[key]
    return rows


def plant_score(case,policy):
    a,b,base,prev,f=case
    edges=prev if policy is None else extend_bridges(base,prev,f,policy)
    # Solely evaluation: known chapter VI/VII membership is never scored
    # by ID in candidate generation.
    gold={(5,5),(6,5),(6,6)}
    if not gold<=gold_edges(a,b):raise ValueError("Changed development boundary")
    return len(edges&gold)


def obtain_development(root):
    cases={};audits={};originals={}
    for name in bracket.DEV:
        a,b,audit=length.load_panel(name,root/("causis" if name=="causis-replay" else name))
        originals[name]=(a,b);audits[name]=audit
        cases.update(rows_for(a,b,name,name=="causis-replay"))
    extra,verified=load_bundle(root,"dev");audits["bridge-dev"]=verified
    for name in PANELS:
        a,b,audit=load_panel(root,name);originals[name]=(a,b);audits[name]=audit
        aux=None
        if name=="plants-ii":
            h,k=extra["plants-edge"]
            aux=({id(v):q for (_,v),(_,q) in zip(a,h)},{id(v):q for (_,v),(_,q) in zip(b,k)})
        cases.update(rows_for(a,b,name,PANELS[name]["natural"],aux))
    for name in BIBLE:
        a,b,audit=load_bible(root,name);originals[name]=(a,b);audits[name]=audit
        cases.update(rows_for(a,b,name,True))
        x,y=extra[name+"-norm"];cases.update(rows_for(x,y,name+"-norm",True))
    # Synthetic boundary shifts use five already examined exactly 1:1
    # historical chapter pools, not the fresh qualification works.
    for name in ("chapter-confirmation","meteorology-confirmation","avic-generation","zahel-elections","albat-stars"):
        a,b=originals[name];cases.update(shifts_for(a,b,name))
    for x,y in (("chapter-confirmation","meteorology-confirmation"),("meteorology-confirmation","chapter-confirmation"),
                ("zahel-elections","albat-stars"),("albat-stars","zahel-elections"),
                ("bible-job16","bible-num20"),("bible-num20","bible-job16")):
        cases["cross-work/"+x+"-"+y]=cross(originals[x][0],originals[y][1])
    return cases,audits


def obtain_fresh(root):
    panels,verified=load_bundle(root,"fresh")
    cases={}
    for name in FRESH:
        for variant in (name,name+"-norm"):
            a,b=panels[variant];cases.update(rows_for(a,b,variant,True))
    for x,y in (("mat20","act24"),("act24","mat20"),("rom3","2co10"),("2co10","rom3")):
        for suffix in ("","-norm"):
            cases["cross-work/"+x+"-"+y+suffix]=cross(panels[x+suffix][0],panels[y+suffix][1])
    return cases,{"bridge-fresh":verified}


def report(cases,selected):
    baseline={n:old.metrics(e,a,b) for n,(a,b,e,_,_) in cases.items()}
    prev=score(cases,None);out=score(cases,selected)
    normalized={}
    # Compare like-for-like raw and normalized verse scenarios, without
    # implying a normalized score is the same policy on the same input.
    for n in cases:
        panel,sep,scenario=n.partition("/")
        if panel=="cross-work" and n.endswith("-norm"):raw=n[:-5]
        elif panel.endswith("-norm"):raw=panel[:-5]+sep+scenario
        else:continue
        if raw in cases:normalized[raw]=n
    rn={raw:baseline[raw] for raw in normalized}
    nn={raw:baseline[norm] for raw,norm in normalized.items()}
    rp={raw:out[raw] for raw in normalized}
    np_={raw:out[norm] for raw,norm in normalized.items()}
    def summary(rows):return old.totals(rows) if rows else {}
    crosses={}
    for n,(a,b,base,previous,f) in cases.items():
        if not n.endswith("/intact"):continue
        gold={(i,j) for i,(r,_) in enumerate(a) for j,(s,_) in enumerate(b) if "cross" in r and "cross" in s}
        if gold:
            edges=previous if selected is None else extend_bridges(base,previous,f,selected)
            crosses[n]=dict(gold=len(gold),reciprocal=len(gold&base),previous=len(gold&previous),selected=len(gold&edges))
    return dict(reciprocalBaseline=summary(baseline),previous=summary(prev),selectedSummary=summary(out),
        safetyPassed=old.safe(out,prev),reciprocalRelativeSafety=old.safe(out,baseline),
        strictRecallGain=summary(out)["correct"]>summary(prev)["correct"],
        normalization=dict(rawReciprocal=summary(rn),normalizedReciprocal=summary(nn),rawSelected=summary(rp),
            normalizedSelected=summary(np_),reciprocalSafety=old.safe(nn,rn),selectedSafety=old.safe(np_,rp)),
        **({"intactCrossEdges":crosses} if crosses else {}),
        scenarios={n:dict(reciprocalBaseline=baseline[n],previous=prev[n],selected=out[n],
                         bridgeCandidates=len(cases[n][-1])) for n in cases})


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("mode",choices=("development","qualification"));p.add_argument("root",type=Path)
    p.add_argument("--development-receipt",type=Path);p.add_argument("--initial-grid",action="store_true");args=p.parse_args()
    options=initial_policies() if args.initial_grid else policies();rule=INITIAL_RULE if args.initial_grid else RULE
    choice=None;extras={}
    if args.mode=="development":
        cases,audits=obtain_development(args.root);base=score(cases,None);eligible=0
        target=cases["plants-ii/intact"];best=(old.totals(base)["correct"],plant_score(target,None))
        cache={}
        for pol in options:
            out=score(cases,pol,cache)
            if old.safe(out,base):
                eligible+=1;key=(old.totals(out)["correct"],plant_score(target,pol))
                if key>best:choice,best=pol,key
        extras=dict(eligiblePolicies=eligible,plantBoundaryBefore=plant_score(target,None),plantBoundaryAfter=plant_score(target,choice))
    else:
        if not args.development_receipt:raise ValueError("Missing development receipt")
        data=args.development_receipt.read_bytes();dev=json.loads(data)
        if dev["mode"]!="development" or dev["rule"]!=rule or dev["gridSize"]!=len(options) or not dev["safetyPassed"] or dev["selected"] not in [None,*options]:
            raise ValueError("Invalid frozen selection")
        choice=dev["selected"];cases,audits=obtain_fresh(args.root)
        extras=dict(developmentReceiptSha256=old.digest(data))
    print(json.dumps(dict(mode=args.mode,rule=rule,gridSize=len(options),selected=choice,audits=audits,
                          **extras,**report(cases,choice),readerPromotion=False),indent=2))


if __name__=="__main__":main()
