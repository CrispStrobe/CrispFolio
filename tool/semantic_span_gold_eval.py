"""Score local, independently annotated passage alignment predictions.

No network, source text, model inference, tuning, or publication. Gold uses
explicit review statuses: an unannotated unit is not a known omission.
Prediction rectangles use zero-based half-open source/target index ranges,
matching semantic_gap_path.dart. The evaluator does not feed gold to a model.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re

STATUS = {"covered", "partial", "absent", "unknown"}
HEX = re.compile(r"[0-9a-f]{64}\Z")
MAX_EDGES = 1_000_000


def require(condition, message):
    if not condition:
        raise ValueError(message)


def digest(value):
    return isinstance(value, str) and HEX.fullmatch(value) is not None


def nonempty(value):
    return isinstance(value, str) and bool(value.strip())


def ratio(n, d):
    return n / d if d else None


def units(side):
    require(isinstance(side, dict), "Missing edition")
    for key in ("edition", "language", "licence", "revision"):
        require(nonempty(side.get(key)), f"Missing edition {key}")
    require(digest(side.get("segmentationSha256")), "Missing segmentation digest")
    items = side.get("units")
    require(isinstance(items, list) and bool(items), "Empty unit list")
    result = {}
    for item in items:
        require(isinstance(item, dict), "Invalid gold unit")
        ident, status = item.get("id"), item.get("status")
        require(nonempty(ident) and ident not in result, "Invalid or duplicate unit ID")
        require(isinstance(status, str) and status in STATUS, "Invalid unit review status")
        result[ident] = status
    return result


def links(raw, source, target):
    require(isinstance(raw, list) and len(raw) <= MAX_EDGES, "Invalid link list")
    result = set()
    for edge in raw:
        require(isinstance(edge, list) and len(edge) == 2 and
                all(isinstance(v, str) for v in edge), "Invalid edge")
        a, b = edge
        require(a in source and b in target, "Unknown unit ID")
        require((a, b) not in result, "Duplicate edge")
        result.add((a, b))
    return result


def validate_gold(gold):
    require(isinstance(gold, dict) and gold.get("schema") == "span-gold-v1", "Invalid gold schema")
    for key in ("work", "translator", "annotationSource", "annotationRevision", "annotationLicence"):
        require(nonempty(gold.get(key)), f"Missing gold provenance: {key}")
    require(gold.get("split") in ("development", "qualification"), "Invalid split")
    require(gold.get("reviewScope") == "exhaustive-within-reviewed-units", "Unsupported review scope")
    source, target = units(gold.get("source")), units(gold.get("target"))
    sure = links(gold.get("sure"), source, target)
    possible = links(gold.get("possible"), source, target)
    require(not sure & possible, "Sure and possible-only links overlap")
    all_links = sure | possible
    for side, index in ((source, 0), (target, 1)):
        linked = {edge[index] for edge in all_links}
        for ident, status in side.items():
            if status in ("covered", "partial"):
                require(ident in linked, "Reviewed translated unit has no positive annotation")
            else:
                require(ident not in linked, "Absent or unreviewed unit has a positive annotation")
    return source, target, sure, possible


def predicted_links(pred, gold, source, target):
    require(isinstance(pred, dict) and pred.get("schema") == "span-predictions-v1", "Invalid prediction schema")
    require(digest(pred.get("policySha256")), "Missing prediction policy digest")
    for side in ("source", "target"):
        require(pred.get(side + "SegmentationSha256") == gold[side]["segmentationSha256"],
                f"Wrong {side} segmentation")
    require(("edges" in pred) != ("blocks" in pred), "Provide exactly one prediction representation")
    if "edges" in pred:
        return links(pred["edges"], source, target)
    blocks = pred["blocks"]
    require(isinstance(blocks, list) and len(blocks) <= MAX_EDGES, "Invalid block list")
    a_ids, b_ids = list(source), list(target)
    result = set()
    area = 0
    for block in blocks:
        require(isinstance(block, dict) and set(block) == {"from", "to", "start", "end"}, "Invalid block")
        a, z, b, y = (block[k] for k in ("from", "to", "start", "end"))
        require(all(type(v) is int for v in (a, z, b, y)) and
                0 <= a < z <= len(a_ids) and 0 <= b < y <= len(b_ids), "Invalid block bounds")
        area += (z - a) * (y - b)
        require(area <= MAX_EDGES, "Prediction edge budget exceeded")
        for i in range(a, z):
            for j in range(b, y):
                edge = (a_ids[i], b_ids[j])
                require(edge not in result, "Overlapping prediction blocks")
                result.add(edge)
    return result


def evaluate(gold, pred):
    source, target, sure, possible = validate_gold(gold)
    accepted = predicted_links(pred, gold, source, target)
    # A confirmed absent unit rules out an edge even if the other unit is
    # unreviewed. Otherwise negative evidence requires review on BOTH sides.
    absent_edges = {e for e in accepted if source[e[0]] == "absent" or target[e[1]] == "absent"}
    unknown_edges = {e for e in accepted - absent_edges
                     if source[e[0]] == "unknown" or target[e[1]] == "unknown"}
    judged = accepted - unknown_edges
    false = judged - sure - possible
    hit_sure, hit_possible = len(accepted & sure), len(accepted & possible)
    per_side = {}
    for name, side, index in (("source", source, 0), ("target", target, 1)):
        linked = {e[index] for e in accepted}
        correct = {e[index] for e in accepted & (sure | possible)}
        stats = {}
        for status in sorted(STATUS):
            subset = {ident for ident, value in side.items() if value == status}
            stats[status] = {"units": len(subset), "linked": len(subset & linked),
                             "supported": len(subset & correct),
                             "linkedRate": ratio(len(subset & linked), len(subset))}
        per_side[name] = stats
    return {
        "sureEdges": len(sure), "possibleOnlyEdges": len(possible),
        "acceptedEdges": len(accepted), "judgedEdges": len(judged),
        "unjudgedEdges": len(unknown_edges), "falseEdges": len(false),
        "sureHits": hit_sure, "possibleOnlyHits": hit_possible,
        "absentEdges": len(absent_edges),
        "precisionJudged": ratio(hit_sure + hit_possible, len(judged)),
        "precisionLowerBound": ratio(hit_sure + hit_possible, len(accepted)),
        "sureRecall": ratio(hit_sure, len(sure)),
        "judgedCoverage": ratio(len(judged), len(accepted)),
        "units": per_side,
    }


def validate_independence(development, qualification):
    validate_gold(development)
    validate_gold(qualification)
    require(development["split"] == "development" and qualification["split"] == "qualification", "Wrong split order")
    # Exact string IDs are intentionally not fuzzy matched. Dataset maintainers
    # must use canonical work/translator identities for aliases and editions.
    for key in ("work", "translator"):
        require(development[key].strip().casefold() != qualification[key].strip().casefold(),
                f"Split shares {key}")
    dev = {development[s]["segmentationSha256"] for s in ("source", "target")}
    qual = {qualification[s]["segmentationSha256"] for s in ("source", "target")}
    require(not dev & qual, "Split shares a segmentation digest")


def read(path):
    raw = Path(path).read_bytes()
    return json.loads(raw), hashlib.sha256(raw).hexdigest()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("gold")
    parser.add_argument("predictions")
    parser.add_argument("--development-gold")
    parser.add_argument("--development-predictions")
    parser.add_argument("--development-receipt")
    parser.add_argument("--policy", required=True, help="Exact frozen policy file")
    args = parser.parse_args()
    gold, gold_sha = read(args.gold)
    pred, pred_sha = read(args.predictions)
    metrics = evaluate(gold, pred)
    require(hashlib.sha256(Path(args.policy).read_bytes()).hexdigest() == pred["policySha256"],
            "Prediction policy does not match supplied policy file")
    receipt = {"schema": "span-gold-receipt-v1", "split": gold["split"],
               "goldSha256": gold_sha, "predictionSha256": pred_sha,
               "policySha256": pred["policySha256"], "metrics": metrics}
    if gold["split"] == "qualification":
        require(args.development_gold and args.development_predictions and args.development_receipt,
                "Qualification requires development inputs and frozen receipt")
        dev, dev_sha = read(args.development_gold)
        dev_pred, dev_pred_sha = read(args.development_predictions)
        validate_independence(dev, gold)
        dev_metrics = evaluate(dev, dev_pred)
        frozen, frozen_sha = read(args.development_receipt)
        require(frozen == {"schema": "span-gold-receipt-v1", "split": "development",
                           "goldSha256": dev_sha, "predictionSha256": dev_pred_sha,
                           "policySha256": dev_pred["policySha256"], "metrics": dev_metrics},
                "Development receipt does not reproduce")
        require(dev_pred["policySha256"] == pred["policySha256"], "Qualification policy differs from development")
        receipt.update(developmentGoldSha256=dev_sha, developmentPredictionSha256=dev_pred_sha,
                       developmentReceiptSha256=frozen_sha)
    else:
        require(not args.development_gold and not args.development_predictions and not args.development_receipt, "Development cannot reference qualification")
    print(json.dumps(receipt, indent=2, allow_nan=False))


if __name__ == "__main__":
    main()
