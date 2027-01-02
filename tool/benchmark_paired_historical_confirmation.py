"""Second independent confirmation, using stronger reciprocal window evidence.

The first four historical works are now EXAMINED development. Freeze anew
on all earlier verse panels and those historical panels. Confirm on THREE
different works selected and source-audited before any confirmation scores.
"""
import argparse
import json
from pathlib import Path

from benchmark_tatoeba_retrieval import digest, json_bytes
from benchmark_paired_historical import (ROOT,AUDIT,prior_policy,dev_panels,fresh_panels,
    scenarios,prepare_case,choose,report)
from semantic_paired_block import exact_pair_grid

CONFIRM_AUDIT=ROOT/"paired-historical-confirmation-source-audit.json"
FIRST=ROOT/"paired-historical-qualification.json"
RULE=("Separate exact reciprocal-window guard. Use 17 already examined verse "
      "panels plus the four failed historical holdout works as development. "
      "Require the same exact strict global fine-window reciprocal pair in "
      "both raw and normalized views, monotone pairs, bilateral distinct "
      "coverage for every constituent edge, and no new wrong/lost correct "
      "links per development case relative to raw reciprocal. Independently "
      "freeze primary grid and predeclared conservative closed-gap subset "
      "with two paired votes (capped by member size), touching split anchor. "
      "Three additional distinct source-audited historical works are an "
      "untouched confirmation cohort. No reader promotion.")


def select_all(cases):
    options=exact_pair_grid()
    strict=[p for p in options if p["geometry"]==["closed"] and p["pairVotes"]==2
            and p["touchSplit"] and p["pairCoverage"]==.5 and p["pairMargin"]==.005]
    return (options,strict)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("stage",choices=("development","confirmation"))
    parser.add_argument("root",type=Path,help="Prior verse root (development) or confirmation cache")
    parser.add_argument("--examined-historical",type=Path)
    parser.add_argument("--development-receipt",type=Path)
    parser.add_argument("--development-sha256")
    args=parser.parse_args()
    prior_broad,prior_strict,prior_sha=prior_policy()
    first=FIRST.read_bytes(); prior_failed=json.loads(first)
    if (prior_failed["stage"]!="qualification" or prior_failed["qualified"]["pairedBlock"]
            or prior_failed["historicalSourceAuditSha256"]!=digest(AUDIT.read_bytes())):
        raise ValueError("Unexpected first historical failure receipt")
    options,strict=select_all(None)
    common=dict(rule=RULE,gridSize=len(options),strictGridSize=len(strict),
        priorDevelopmentSha256=prior_sha,examinedHistoricalReceiptSha256=digest(first),
        examinedHistoricalAuditSha256=digest(AUDIT.read_bytes()),
        confirmationSourceAuditSha256=digest(CONFIRM_AUDIT.read_bytes()))
    if args.stage=="development":
        if not args.examined_historical or args.development_receipt or args.development_sha256:
            parser.error("Provide examined historical cache only in development")
        verse,va=dev_panels(args.root);historical,ha=fresh_panels(args.examined_historical)
        if ha!=prior_failed["audit"]:raise ValueError("Examined cache differs from first receipt")
        if set(verse)&set(historical):raise ValueError("Duplicate work")
        # No cross-cohort synthetic labels; use all cross-panel negatives
        # separately in each source collection, including all 4 historical.
        cases={k:prepare_case(v,prior_broad,prior_strict) for k,v in scenarios(verse)}
        cases.update({k:prepare_case(v,prior_broad,prior_strict) for k,v in scenarios(historical)})
        p,e,d=choose(cases,options);q,f,t=choose(cases,strict)
        # Reuse report by evaluating primary and strict independently as raw
        # extensions, rather than stacking a known unsafe previous policy.
        audit=dict(verse=va,examinedHistorical=ha);panel_ids=list(verse)+list(historical)
        extra=dict(primaryEligible=e,primaryDistinctOutcomes=d,conservativeEligible=f,
                   conservativeDistinctOutcomes=t)
    else:
        if not args.development_receipt or not args.development_sha256 or args.examined_historical:
            parser.error("Need exact frozen development receipt and SHA")
        raw=args.development_receipt.read_bytes()
        if digest(raw)!=args.development_sha256:raise ValueError("Frozen digest mismatch")
        dev=json.loads(raw)
        if (dev["stage"]!="development" or any(dev.get(k)!=v for k,v in common.items())
                or dev["selectedPrimary"] not in [None,*options]
                or dev["selectedConservative"] not in [None,*strict]
                or not dev["primary"]["exactSafety"]["pairedBlock"]
                or not dev["conservative"]["exactSafety"]["pairedBlock"]):
            raise ValueError("Wrong or unsafe frozen policy")
        p,q=dev["selectedPrimary"],dev["selectedConservative"]
        panels,audit=fresh_panels(args.root,CONFIRM_AUDIT)
        panel_ids=list(panels)
        if set(panel_ids)&set(dev["panelIds"]):raise ValueError("Confirmation work overlap")
        cases={k:prepare_case(v,prior_broad,prior_strict) for k,v in scenarios(panels)}
        extra=dict(developmentReceiptSha256=digest(raw))
    def simplify(policy):
        r=report(cases,policy,None)
        # Retain exact per-case rows and metrics for raw and candidate only.
        out={k:{m:r[k][m] for m in ("raw","pairedBlock")} for k in ("summary","exactDeltas","exactSafety")}
        out["caseFields"]=r["caseFields"]
        out["cases"]={name:[row[0],row[1],row[2]["raw"],row[2]["pairedBlock"],row[-2]]
                      for name,row in r["cases"].items()}
        out["caseLayout"]=["gold","splitGold","raw","pairedBlock","rawCandidateCount"]
        out["qualified"]=bool(args.stage=="confirmation" and r["exactSafety"]["pairedBlock"]
                               and r["exactDeltas"]["pairedBlock"]["addedCorrect"]>0)
        return out
    print(json_bytes(dict(stage=args.stage,**common,panelIds=panel_ids,audit=audit,
        selectedPrimary=p,selectedConservative=q,**extra,primary=simplify(p),
        conservative=simplify(q),readerPromotion=False)).decode())

if __name__=="__main__":main()
