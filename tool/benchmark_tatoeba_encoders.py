"""Development-selected two-encoder policies, with a new disjoint test panel."""
import argparse
import json
from pathlib import Path
from benchmark_tatoeba_retrieval import MODEL, INPUTS, load, digest, summarize, safe
from benchmark_tatoeba_consensus import cases, score, choose, grid, fusion_grid

BASE = "30d86626b15209ccabd0ff286153b32cfa3e7509e787a8e7d85d031275722abf"
RULE = ("Same shared policy for Latin and Arabic; use original development only to select "
        "one of two-encoder mutual CSLS fusion or baseline-preserving residual consensus. "
        "No additional wrong-reference or absent-direction edges per language/scenario. "
        "Maximize correct count, stable grid ties. No qualification refit or reader default change.")


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("split", choices=("development", "encoder-qualification"))
    p.add_argument("input")
    p.add_argument("small_vectors")
    p.add_argument("base_vectors")
    p.add_argument("--development-receipt")
    args = p.parse_args()
    small, sa = load(args.split, args.input, args.small_vectors)
    base, ba = load(args.split, args.input, args.base_vectors, model=BASE, dimension=768)
    rows = cases(small, base)
    baseline = score(rows, None)
    options = grid() + fusion_grid()
    if args.split == "development":
        if args.development_receipt:
            raise ValueError("Unexpected development receipt")
        policy, count = choose(rows, baseline, options)
        frozen = {"selected": policy, "eligiblePolicies": count}
    else:
        raw = Path(args.development_receipt).read_bytes()
        dev = json.loads(raw)
        if (dev["split"] != "development" or dev["rule"] != RULE or
                dev["smallModelSha256"] != MODEL or dev["baseModelSha256"] != BASE or
                dev["inputSha256"] != INPUTS["development"] or dev["gridSize"] != len(options)):
            raise ValueError("Invalid frozen receipt")
        policy = dev["selected"]
        if policy is not None and policy not in options:
            raise ValueError("Invalid frozen policy")
        frozen = {"selected": policy, "developmentReceiptSha256": digest(raw)}
    raw_base = score(rows, {"mode": "fusion", "queryWeight": 0., "rawFloor": -1., "margin": 0.})
    selected = score(rows, policy)
    bs, ss = summarize(baseline), summarize(selected)
    passed = safe(selected, baseline, relative_only=True)
    gain = ss["correct"] > bs["correct"]
    print(json.dumps({"split": args.split, "rule": RULE, "smallModelSha256": MODEL,
                      "baseModelSha256": BASE, **sa, "baseVectorSha256": ba["vectorSha256"],
                      "baseUniqueVectors": ba["uniqueVectors"], "gridSize": len(options), **frozen,
                      "baseline": bs, "baseOnly": summarize(raw_base), "selectedSummary": ss,
                      "safetyPassed": passed, "strictRecallGain": gain,
                      "qualifies": args.split != "development" and passed and gain,
                      "readerPromotion": False,
                      "scenarios": {k: {"baseline": baseline[k], "baseOnly": raw_base[k],
                                         "selected": selected[k]} for k in rows}},
                     indent=2, allow_nan=False))


if __name__ == "__main__":
    main()
