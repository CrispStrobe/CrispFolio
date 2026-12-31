"""Frozen two-language sentence-retrieval diagnostic (requires NumPy).

The published paired lines supply positive reference IDs, not exhaustive
semantic labels. Missing-target cases are simulated candidate deletions.
No external model calls, raw texts, vectors, or production thresholds.
"""
import argparse
import hashlib
import json
from pathlib import Path
import numpy as np
from scipy.optimize import linear_sum_assignment

MODEL = "0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8"
INPUTS = {"development": "0f197368b38114fb6f94ec4e50b7c5c949829855e07d7664fa355a4d3ac1ba31",
          "qualification": "6c12b651bd6afee590b1fcadb708d8a754779607627e45769e3fd0abf3de4412",
          "confirmation": "c6e4f1a32e58b01a1b22d8c7f198b3359868d9fe77847f7693457cde44df7619",
          "encoder-qualification": "d65cfffe6f4ead5ee37c73ba203f07379335144119782dbbb2a4b945fe66bd5e"}
RULE = ("Same fixed policy in both languages; each development scenario must have no more wrong-reference "
        "edges or absent-direction edges than reciprocal CSLS k10, and at least 90% precision when "
        "overlap exists. Maximize total correct edges, then minimize false edges, stable grid ties. "
        "No test refit; promotion requires strict overall recall gain and per-scenario safety on qualification. "
        "The score is not calibrated confidence; no reader default change.")


def digest(raw):
    return hashlib.sha256(raw).hexdigest()


def json_bytes(obj):
    return json.dumps(obj, ensure_ascii=False, separators=(",", ":")).encode()


def load(split, data_path, vector_path, *, prompt="query: ", embeddings=False, model=MODEL, dimension=384):
    raw = Path(data_path).read_bytes()
    if digest(raw) != INPUTS[split]:
        raise ValueError("Wrong prepared input")
    data = json.loads(raw)
    if data["split"] != split:
        raise ValueError("Wrong split")
    texts = list(dict.fromkeys(r[s] for panel in data["pairs"].values() for r in panel["rows"] for s in ("source", "target")))
    raw_vectors = Path(vector_path).read_bytes()
    records = [json.loads(line) for line in raw_vectors.splitlines()]
    identity = {"format": "crispfolio-semantic-diagnostic-v1", "inputSha256": INPUTS[split],
                "modelSha256": model, "prompt": prompt, "count": len(texts),
                "sequenceSha256": digest(json_bytes(texts))}
    if not records or records[0] != identity or len(records) != len(texts)+1:
        raise ValueError("Wrong vector identity or count")
    vectors = {}
    for i, row in enumerate(records[1:]):
        v = np.asarray(row["vector"], dtype=np.float64)
        if row["index"] != i or row["truncated"] is not False or v.shape != (dimension,) or not np.isfinite(v).all() or abs(np.linalg.norm(v)-1) > 1e-4:
            raise ValueError("Invalid, truncated, or non-unit vector")
        vectors[texts[i]] = v
    tables = {}
    for lang, panel in data["pairs"].items():
        rows = panel["rows"]
        a, b = [np.stack([vectors[r[s]] for r in rows]) for s in ("source", "target")]
        tables[lang] = (a,b) if embeddings else a @ b.T
    audit = {"inputSha256": digest(raw), "vectorSha256": digest(raw_vectors), "uniqueVectors": len(texts),
             "truncatedVectors": 0, "source": data["source"], "revision": data["revision"], "licence": data["licence"],
             "sampleIds": {lang: [r["id"] for r in p["rows"]] for lang,p in data["pairs"].items()},
             "eligibleUnique": {lang: p["eligibleUnique"] for lang,p in data["pairs"].items()}}
    return tables, audit


def csls(matrix, k=10):
    a = np.sort(matrix, axis=1)[:, -min(k,matrix.shape[1]):].mean(axis=1)
    b = np.sort(matrix, axis=0)[-min(k,matrix.shape[0]):, :].mean(axis=0)
    return 2*matrix-a[:,None]-b[None,:]


def mutual(matrix, margin=0):
    if min(matrix.shape) < 2:
        return set()
    a, b = matrix.argmax(axis=1), matrix.argmax(axis=0)
    a_gap = np.diff(np.sort(matrix,axis=1)[:,-2:],axis=1)[:,0]
    b_gap = np.diff(np.sort(matrix,axis=0)[-2:,:],axis=0)[0,:]
    return {(i,int(j)) for i,j in enumerate(a) if b[j] == i and a_gap[i] > margin and b_gap[j] > margin}


def policies():
    # Base-preserving and absolute-filtered residual repair, one round only.
    return [{"baseFloor": base, "residualFloor": floor, "margin": margin, "rankCap": cap}
            for base in (-1.0, .72, .76, .80, .84)
            for floor in (.72,.76,.80,.84,.88,.92)
            for margin in (.005,.01,.02,.04)
            for cap in (2,3,5)]


def assignment_grid():
    return [{"method": "assignment", "rawFloor": raw, "scaledFloor": scaled,
             "rankCap": cap, "minimumRegret": regret}
            for raw in (.65,.72,.76,.80,.84,.88)
            for scaled in (-.03,-.01,0.,.01,.025,.05)
            for cap in (2,3,5,10)
            for regret in (0.,.005,.01,.02)]


def assignment_candidates(raw, scaled, policy):
    n,m=raw.shape
    if n*(m+n)>1_000_000 or n>1000:
        raise ValueError("Assignment diagnostic budget exceeded")
    # Pessimistic ranks on original candidates; even tied values count.
    # Sorted binary searches avoid a cubic broadcast comparison tensor.
    def ranks(matrix):
        return np.stack([len(row)-np.searchsorted(np.sort(row),row,side="left") for row in matrix])
    ranks_a=ranks(scaled)
    ranks_b=ranks(scaled.T).T
    mask=(raw >= policy["rawFloor"]) & (scaled > policy["scaledFloor"]) & (ranks_a <= policy["rankCap"]) & (ranks_b <= policy["rankCap"])
    reward=np.zeros((n,m+n),dtype=np.float64)
    reward[:,:m]=np.where(mask,scaled-policy["scaledFloor"],0.)
    def optimum(weights):
        a,b=linear_sum_assignment(weights,maximize=True)
        return float(weights[a,b].sum()), {(int(i),int(j)) for i,j in zip(a,b) if j<m and weights[i,j]>0.}
    value,edges=optimum(reward)
    supported=set()
    for i,j in edges:
        withheld=reward.copy(); withheld[i,j]=0.
        alternative,_=optimum(withheld)
        # Forbidding a positive edge (setting to zero) is equivalent to
        # allowing a free dummy; no positive claim is forced. Ties abstain.
        if value-alternative > policy["minimumRegret"]+1e-12:
            supported.add((i,j))
    return supported


def predict(raw, scaled, baseline, policy):
    if policy is None:
        return baseline
    if policy.get("method") == "assignment":
        return assignment_candidates(raw, scaled, policy)
    accepted = {e for e in baseline if raw[e] >= policy["baseFloor"]}
    used_i, used_j = {i for i,j in accepted}, {j for i,j in accepted}
    ii = [i for i in range(raw.shape[0]) if i not in used_i]
    jj = [j for j in range(raw.shape[1]) if j not in used_j]
    if min(len(ii),len(jj)) < 2:
        return accepted
    residual = scaled[np.ix_(ii,jj)]  # original full-pool CSLS (no renormalization)
    for x,y in mutual(residual, policy["margin"]):
        i,j = ii[x],jj[y]
        # Worst rank includes tied scores; no optimistic tie breaking.
        rank = max(int((scaled[i,:] >= scaled[i,j]).sum()), int((scaled[:,j] >= scaled[i,j]).sum()))
        if raw[i,j] >= policy["residualFloor"] and rank <= policy["rankCap"]:
            accepted.add((i,j))
    return accepted


def scenarios(n):
    all_ids = list(range(n))
    yield "intact", all_ids, all_ids
    yield "targetOmissions", all_ids, [i for i in all_ids if i%5 != 0]
    yield "sourceOmissions", [i for i in all_ids if i%5 != 0], all_ids
    yield "bothStaggered", [i for i in all_ids if i%5 != 0], [i for i in all_ids if i%5 != 2]
    yield "disjointForward", all_ids[:n//2], all_ids[n//2:]
    yield "disjointReverse", all_ids[n//2:], all_ids[:n//2]


def metrics(edges, ii, jj):
    source, target = set(ii),set(jj)
    pairs = {(ii[i],jj[j]) for i,j in edges}
    correct = sum(i==j for i,j in pairs)
    absent_a = sum(i not in target for i,j in pairs)
    absent_b = sum(j not in source for i,j in pairs)
    gold = len(source & target)
    return {"gold":gold,"correct":correct,"accepted":len(pairs),"false":len(pairs)-correct,
            "absentSourceEdges":absent_a,"absentTargetEdges":absent_b,
            "absentSourceUnits":len(source-target),"absentTargetUnits":len(target-source),
            "recall":correct/gold if gold else None,"precision":correct/len(pairs) if pairs else None}


def prepare_cases(tables):
    cases = {}
    for lang, raw in tables.items():
        for name, ii,jj in scenarios(raw.shape[0]):
            sub = raw[np.ix_(ii,jj)]
            scaled = csls(sub)
            base = mutual(scaled)
            cases[f"{lang}/{name}"] = (sub,scaled,base,ii,jj)
    return cases


def score(cases, policy):
    return {key:metrics(predict(raw,scaled,base,policy),ii,jj) for key,(raw,scaled,base,ii,jj) in cases.items()}


def summarize(rows):
    out = {k:sum(r[k] for r in rows.values()) for k in ("gold","correct","accepted","false","absentSourceEdges","absentTargetEdges")}
    out["recall"] = out["correct"]/out["gold"] if out["gold"] else None
    out["precision"] = out["correct"]/out["accepted"] if out["accepted"] else None
    return out


def safe(rows, baseline, *, relative_only=False):
    return all(all(r[k] <= baseline[name][k] for k in ("false","absentSourceEdges","absentTargetEdges"))
               and (relative_only or r["gold"] == 0 or r["precision"] is not None and r["precision"] >= .9)
               for name,r in rows.items())


def run_dev(cases, grid=None, *, relative_only=False):
    baseline = score(cases,None)
    chosen, best = None, None
    eligible = 0
    for p in policies() if grid is None else grid:
        rows = score(cases,p)
        if not safe(rows,baseline,relative_only=relative_only):
            continue
        eligible += 1
        m = summarize(rows)
        objective = (m["correct"],-m["false"])
        if best is None or objective > best:
            best, chosen = objective,p
    return baseline,chosen,eligible


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("split",choices=("development", "qualification"))
    p.add_argument("input")
    p.add_argument("vectors")
    p.add_argument("--development-receipt")
    mode=p.add_mutually_exclusive_group()
    mode.add_argument("--assignment", action="store_true", help="Separate optional assignment policy grid")
    mode.add_argument("--strict-extension", action="store_true", help="Baseline-preserving zero-additional-error diagnostic")
    args=p.parse_args()
    grid=assignment_grid() if args.assignment else [g for g in policies() if g["baseFloor"] == -1.] if args.strict_extension else policies()
    rule=RULE + (" Separate assignment grid: original pool rank and score floors, free dummy targets, strict exact alternative-objective regret; no residual policy tuning." if args.assignment else "")
    if args.strict_extension:
        rule=("Separate baseline-preserving extension diagnostic: retain all reciprocal CSLS k10 links; add at most one round of residual links. "
              "Maximize extra correct development edges subject to ZERO additional wrong-reference and absent-direction edges in every scenario. "
              "No absolute precision gate (cannot improve existing baseline errors); never a production promotion. No qualification refit.")
    tables,audit=load(args.split,args.input,args.vectors)
    cases=prepare_cases(tables)
    if args.split=="development":
        if args.development_receipt:
            raise ValueError("Development cannot read a qualification receipt")
        baseline,chosen,eligible=run_dev(cases,grid,relative_only=args.strict_extension)
        frozen={"gridSize":len(grid),"eligiblePolicies":eligible,"selected":chosen}
    else:
        if not args.development_receipt:
            raise ValueError("Qualification requires frozen development receipt")
        raw=Path(args.development_receipt).read_bytes(); dev=json.loads(raw)
        if (dev["split"]!="development" or dev["rule"]!=rule or dev["modelSha256"]!=MODEL
            or dev["inputSha256"]!=INPUTS["development"] or dev["gridSize"]!=len(grid)):
            raise ValueError("Wrong development receipt")
        chosen=dev["selected"]
        if chosen is not None and chosen not in grid:
            raise ValueError("Policy outside grid")
        baseline=score(cases,None)
        frozen={"selected":chosen,"developmentReceiptSha256":digest(raw)}
    selected=score(cases,chosen)
    bs,ss=summarize(baseline),summarize(selected)
    out={"split":args.split,"rule":rule,"modelSha256":MODEL,**audit,**frozen,
         "baseline":bs,"selectedSummary":ss,"safetyPassed":safe(selected,baseline,relative_only=args.strict_extension),
         "strictRecallGain":ss["correct"]>bs["correct"],
         "qualifies":not args.strict_extension and chosen is not None and safe(selected,baseline) and ss["correct"]>bs["correct"],
         "scenarios":{k:{"baseline":baseline[k],"selected":selected[k]} for k in cases}}
    print(json.dumps(out,indent=2,allow_nan=False))


if __name__=="__main__":
    main()
