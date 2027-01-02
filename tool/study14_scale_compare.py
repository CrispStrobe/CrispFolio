"""Compare same-run STUDY-14 receipts; correctness is hard, timing is advisory."""
import argparse
import hashlib
import json
import math
from pathlib import Path
import re

PROTOCOL = "study14-paired-scale-v1"
SCALARS = ("actual_tokens", "work_count", "passage_count", "hit_count", "sample_count")
PARITY = (
    "total_candidates", "query_row_count", "reuse_row_count", "review_key_count",
    "baseline_table_sha256", "baseline_review_keys_sha256",
)
METRICS = (
    "cold_index_ms", "warm_index_ms", "first_hit_p50_ms", "first_hit_p95_ms",
    "full_query_p50_ms", "full_query_p95_ms", "peak_rss_bytes", "index_bytes",
)


def positive_number(value):
    return not isinstance(value, bool) and isinstance(value, (int, float)) and math.isfinite(value) and value > 0


def read_receipt(path):
    raw = Path(path).read_bytes()
    return json.loads(raw), hashlib.sha256(raw).hexdigest()


def validate(report, scales):
    if (report.get("report_kind") != "study_scale"
            or report.get("suite_id") != "crispfolio-study-14-scale"
            or report.get("version") != "1.0.0"
            or report.get("evidence_kind") != "syntheticRegression"
            or report.get("seed") != 42
            or report.get("sample_count") != 9
            or report.get("query") != "pos=VERB & feat.Tense=Past"
            or report.get("all_checks_passed") is not True):
        raise ValueError("Unexpected or failed report configuration")
    tiers = report.get("tiers")
    if not isinstance(tiers, list) or [t.get("target_tokens") for t in tiers] != scales:
        raise ValueError("Unexpected, missing or duplicate scale")
    for tier in tiers:
        if (tier.get("actual_tokens") != tier["target_tokens"]
                or tier.get("distinct_works_verified") is not True
                or tier.get("sample_count") != 9):
            raise ValueError("Incorrect corpus size, identity, or sample count")
        for key in SCALARS:
            if type(tier.get(key)) is not int or tier[key] <= 0:
                raise ValueError(f"Invalid count: {key}")
        for key in METRICS:
            if not positive_number(tier.get(key)):
                raise ValueError(f"Missing or invalid metric: {key}")
        check = tier.get("cancellation_check", {})
        if any(check.get(k) is not True for k in (
                "passed", "cancelled_midflight", "tables_identical", "review_keys_identical")):
            raise ValueError("Cancellation parity not demonstrated")
        before, total = check.get("processed_before_cancel"), check.get("total_candidates")
        if type(before) is not int or type(total) is not int or not 0 < before < total:
            raise ValueError("Cancellation was not mid-flight")
        if total != tier["hit_count"] or check.get("query_row_count") != tier["hit_count"]:
            raise ValueError("Cancellation denominator differs from query hit count")
        for k in ("reuse_row_count", "review_key_count"):
            if type(check.get(k)) is not int or check[k] < 0:
                raise ValueError(f"Invalid parity count: {k}")
        for k in ("table", "review_keys"):
            a, b = check.get(f"baseline_{k}_sha256"), check.get(f"restarted_{k}_sha256")
            if not isinstance(a, str) or not re.fullmatch(r"[a-f0-9]{64}", a) or a != b:
                raise ValueError(f"Missing or different {k} digests")
    return tiers


def compare(baseline, candidate, scales):
    b, c = validate(baseline, scales), validate(candidate, scales)
    # Match platform/SDK/CPU configuration but not absolute timings from another machine.
    if baseline.get("environment") != candidate.get("environment"):
        raise ValueError("Comparison requires matched runner environment")
    failures, observations = [], []
    for scale, before, after in zip(scales, b, c):
        for key in SCALARS:
            if before[key] != after[key]:
                failures.append(f"{scale}: {key} {before[key]} != {after[key]}")
        for key in PARITY:
            old, new = before["cancellation_check"][key], after["cancellation_check"][key]
            if old != new:
                failures.append(f"{scale}: {key} {old} != {new}")
        metrics = {}
        for key in METRICS:
            old, new = before[key], after[key]
            ratio = new / old
            # 2x and at least 10 ms for timing, 1.5x and 64 MiB for peak RSS,
            # 1.5x and 64 KiB for index bytes. These are review signals, not hard gates.
            threshold, floor = ((1.5, 64 * 1024 * 1024) if key == "peak_rss_bytes"
                                else (1.5, 65536) if key == "index_bytes"
                                else (2.0, 10.0))
            metrics[key] = {"baseline": old, "candidate": new, "ratio": round(ratio, 4),
                            "review": ratio >= threshold and new - old >= floor}
        observations.append({"tokens": scale, "metrics": metrics})
    return {"protocol": PROTOCOL, "passed": not failures, "correctness_failures": failures,
            "tiers": observations,
            "timing_policy": "advisory; single paired run, no significance claim"}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline")
    parser.add_argument("candidate")
    parser.add_argument("output")
    parser.add_argument("--scales", default="100000,1000000")
    parser.add_argument("--baseline-commit", required=True)
    parser.add_argument("--candidate-commit", required=True)
    args = parser.parse_args()
    scales = [int(x) for x in args.scales.split(",")]
    if not scales or len(scales) != len(set(scales)) or any(s < 100000 or s > 2000000 for s in scales):
        parser.error("invalid scales")
    for sha in (args.baseline_commit, args.candidate_commit):
        if not re.fullmatch(r"[a-f0-9]{40}", sha):
            parser.error("commit SHA must be a full lowercase Git SHA")
    output = {"protocol": PROTOCOL, "passed": False}
    try:
        baseline, bsha = read_receipt(args.baseline)
        candidate, csha = read_receipt(args.candidate)
        output = compare(baseline, candidate, scales)
        output["baseline_receipt_sha256"] = bsha
        output["candidate_receipt_sha256"] = csha
    except (ValueError, KeyError, TypeError, OSError) as exc:
        output["correctness_failures"] = [str(exc)]
    output.update({"baseline_commit": args.baseline_commit,
                   "candidate_commit": args.candidate_commit, "scales": scales})
    Path(args.output).write_text(json.dumps(output, indent=2) + "\n", encoding="utf-8")
    print(json.dumps(output, indent=2))
    return 0 if output["passed"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
