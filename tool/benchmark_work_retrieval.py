"""Freeze catalogue-relative retrieval, using the separate multiscale panels.

Ranking is among known candidate works. It must not be used to assert overlap
within a pair; missing candidate controls are synthetic, not natural gold.
"""
import argparse
import json
from pathlib import Path
import numpy as np
from benchmark_multiscale_comparability import (load_development,load_identity,
    identity_cases, PINS)
from benchmark_excerpt_comparability import load_qualification
from benchmark_tatoeba_retrieval import MODEL,digest
from semantic_work_retrieval import scores, anchors, policies, SCORE_KINDS

RULE=("Select on historical and separate development rosters only. For each "
      "roster test intact, each one-target omission, each one-source omission, "
      "and every disjoint pair of source and target subsets with >=2 candidates "
      "where possible. Require zero false in every case; maximize correct on "
      "intact rosters then all cases, stable grid ties. A zero-recall policy "
      "is not qualified. Full development recall required for qualification. "
      "Never use catalogue identity as passage alignment or overlap evidence.")


def matrices(identity):
    groups={}
    for key,row in identity.items():
        name,a,b=key.split("/")
        groups.setdefault(name,{})[a,b]=scores(row[2])
    result={}
    for name,pairs in groups.items():
        works=list(dict.fromkeys(a for a,b in pairs))
        result[name]=(works,{s:np.array([[pairs[a,b][s] for b in works] for a in works]) for s in SCORE_KINDS})
    return result


def scenarios(n):
    from itertools import combinations
    full=list(range(n))
    yield "intact",full,full
    for i in full:
        rest=[x for x in full if x!=i]
        yield f"sourceOmission-{i}",rest,full
        yield f"targetOmission-{i}",full,rest
    for size in range(2,n-1):
        for aa in combinations(full,size):
            bb=[i for i in full if i not in aa]
            yield "disjoint-"+",".join(map(str,aa)),list(aa),bb


def prepare(identity):
    result={}
    for name,(works,mats) in matrices(identity).items():
        for label,a,b in scenarios(len(works)):
            ev={(s,m):anchors(mat[np.ix_(a,b)],m)
                for s,mat in mats.items() for m in ("direct","csls")}
            result[f"{name}/{label}"]=(works,a,b,ev)
    return result


def evaluate(policy,cases,detail=False):
    totals={"intactGold":0,"intactCorrect":0,"gold":0,"correct":0,"false":0,
            "falseOmission":0,"falseDisjoint":0}
    out={}
    for name,(works,a,b,ev) in cases.items():
        accepted={(a[i],b[j]) for i,j,r,g in ev[policy["score"],policy["method"]]
                  if r>=policy["rawFloor"] and g>policy["margin"]}
        correct=sum(i==j for i,j in accepted)
        gold=len(set(a)&set(b)); wrong=len(accepted)-correct
        totals["gold"]+=gold;totals["correct"]+=correct;totals["false"]+=wrong
        if name.endswith("/intact"):
            totals["intactCorrect"]+=correct;totals["intactGold"]+=gold
        elif "/disjoint-" in name:totals["falseDisjoint"]+=wrong
        else:totals["falseOmission"]+=wrong
        if detail:out[name]={"gold":gold,"correct":correct,"false":wrong,
            "accepted":[[works[i],works[j]] for i,j in sorted(accepted)]}
    return totals,out


def select(rows):
    eligible=[r for r in rows if r["summary"]["false"]==0]
    return max(eligible,key=lambda r:(r["summary"]["intactCorrect"],r["summary"]["correct"]),default=None),len(eligible)


def frozen(raw):
    d=json.loads(raw)
    if d["mode"]!="development" or d["rule"]!=RULE or d["modelSha256"]!=MODEL:
        raise ValueError("Wrong retrieval development receipt")
    if [r["policy"] for r in d["grid"]]!=policies():
        raise ValueError("Wrong retrieval grid")
    selected,n=select(d["grid"])
    if not selected or d["selected"]!=selected["policy"] or d["safePolicies"]!=n:
        raise ValueError("Wrong frozen retrieval policy")
    s=selected["summary"]
    if d["developmentQualified"]!=(s["intactCorrect"]==s["intactGold"] and s["intactGold"]>0):
        raise ValueError("Wrong qualification flag")
    audit=d["audits"]["independentSamplingDevelopment"]
    if (audit["manifestSha256"],audit["unitsSha256"])!=PINS["development"]:raise ValueError("Wrong sample")
    return d["selected"],d["developmentQualified"]


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("mode",choices=("development","qualification","replay"))
    p.add_argument("root",type=Path);p.add_argument("--historical-cache",type=Path)
    p.add_argument("--development-receipt",type=Path);p.add_argument("--previous-qualification",type=Path)
    a=p.parse_args()
    if a.mode=="development":
        _,identity,audits=load_development(a.historical_cache,a.root)
        cases=prepare(identity)
        rows=[{"policy":p,"summary":evaluate(p,cases)[0]} for p in policies()]
        chosen,n=select(rows);selected=chosen["policy"] if chosen else None
        s=chosen["summary"] if chosen else {}
        qualified=bool(chosen and s["intactGold"]>0 and s["intactGold"]==s["intactCorrect"])
        info={"grid":rows,"safePolicies":n}
    else:
        raw=a.development_receipt.read_bytes();selected,qualified=frozen(raw)
        if a.mode=="qualification":
            panels,audit=load_identity("qualification",a.root)
        else:
            d=a.previous_qualification
            _,panels,audit=load_qualification(d/"qualification/encoding.json",d/"qualification/units.json",d/"qualification-vectors.jsonl")
        audits={a.mode:audit}
        cases=prepare(identity_cases(panels,a.mode))
        info={"developmentReceiptSha256":digest(raw)}
    if selected:
        totals,detail=evaluate(selected,cases,True)
        info.update(summary=totals,scenarios=detail,
            gateQualified=qualified and totals["intactGold"]==totals["intactCorrect"] and totals["false"]==0)
    print(json.dumps({"mode":a.mode,"rule":RULE,"modelSha256":MODEL,
                      "audits":audits,"selected":selected,"developmentQualified":qualified,
                      **info,"readerPromotion":False},indent=2))


if __name__=="__main__":main()
