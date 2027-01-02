"""Assemble same-run validation receipts into a small, auditable research report.

Never copy corpus text, reviewer judgments, model outputs, or arbitrary artifact
contents into the summary. All metrics are calculated from explicit receipts.
"""
import argparse
import csv
import hashlib
import html
import json
import math
from pathlib import Path
import re

SCHEMA = "crispfolio-scientific-validation-v1"
WEEKLY = {"cqp", "quanteda", "paired_scale"}
EXTENDED = WEEKLY | {"grammar", "latin_reuse", "greek_reuse", "historical_scale"}
LANES = sorted(EXTENDED)
SUITES = {"weekly": WEEKLY, "monthly": EXTENDED, "release": EXTENDED}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def strict_json(raw):
    def unique(pairs):
        result = {}
        for key, value in pairs:
            require(key not in result, "duplicate JSON key")
            result[key] = value
        return result
    def invalid(value):
        raise ValueError(f"non-finite JSON value: {value}")
    return json.loads(raw, object_pairs_hook=unique, parse_constant=invalid)


class Evidence:
    def __init__(self, root):
        self.root = root
        self.files = []

    def file(self, artifact, suffix, *, count=1):
        folder = self.root / artifact
        paths = sorted(p for p in folder.rglob(suffix) if p.is_file())
        require(len(paths) == count, f"{artifact}/{suffix}: expected {count}, found {len(paths)}")
        for path in paths:
            require(path.resolve().is_relative_to(self.root.resolve()), "artifact path escapes input")
            require(path.stat().st_size <= 64 * 1024 * 1024, "receipt exceeds size bound")
            self.files.append({"path": path.relative_to(self.root).as_posix(),
                               "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
                               "bytes": path.stat().st_size})
        return paths

    def data(self, artifact, suffix):
        return strict_json(self.file(artifact, suffix)[0].read_bytes())


def numeric(value):
    require(type(value) in (float, int) and math.isfinite(value), "invalid numeric metric")
    return value


def check_true(receipt, key):
    require(receipt.get(key) is True, f"receipt did not establish {key}")


def count_passed(rows):
    require(isinstance(rows, list) and bool(rows), "missing comparisons")
    require(all(row.get("passed") is True for row in rows), "comparison failures")
    return len(rows)


def inspect_lane(lane, evidence, commit, suite):
    if lane == "cqp":
        r = evidence.data("study12-cqp-reference", "receipt.json")
        check_true(r, "passed")
        window = evidence.data("study12-cqp-reference", "study19-window-receipt.json")
        check_true(window, "passed")
        return {"exact_query_cases": count_passed(r["cases"]),
                "window_ablation_passed": True}
    if lane == "quanteda":
        path = evidence.file("study12-quanteda-keyness", "keyness.csv")[0]
        with path.open(encoding="utf-8", newline="") as stream:
            rows = list(csv.DictReader(stream))
        require(bool(rows) and all(row.get("passed") == "TRUE" for row in rows),
                "missing or failed keyness comparisons")
        for name in ("study17-historical-receipt.json", "study19-multilingual-receipt.json"):
            check_true(evidence.data("study12-quanteda-keyness", name), "passed")
        keys = {(r["case_id"], r["target"], r["feature"]) for r in rows}
        require(len(keys) == len(rows), "duplicate comparison row")
        sklearn = evidence.data("study12-quanteda-keyness", "study25-sklearn-receipt.json")
        check_true(sklearn, "passed")
        require(sklearn["protocol"] == "study25-sklearn-dfm-v1" and
                set(sklearn["corpora"]) == {"grc", "ar", "de", "en"},
                "incomplete scikit-learn multilingual comparison")
        cells, errors = 0, []
        for corpus in sklearn["corpora"].values():
            check_true(corpus, "passed")
            require(set(corpus["policies"]) == {"none", "preset", "adaptive", "combined"},
                    "incomplete scikit-learn policies")
            for policy in corpus["policies"].values():
                check_true(policy, "passed")
                n = policy["cells_compared"]
                require(type(n) is int and n > 0 and n == 3 * policy["documents"] * policy["features"],
                        "invalid scikit-learn matrix comparison count")
                cells += n
                require(set(policy["max_abs_errors"]) == {"raw", "per10k", "tfidf"},
                        "incomplete scikit-learn weighting comparisons")
                errors.extend(numeric(v) for v in policy["max_abs_errors"].values())
        require(all(0 <= v <= 1e-8 for v in errors), "scikit-learn tolerance exceeded")
        context = evidence.data("study12-quanteda-keyness", "study24-receipt.json")
        check_true(context, "passed")
        require(context["protocol"] == "study24-collocation-opportunity-v1" and
                context["tables_compared"] == 520 and context["production_fixture_rows"] == 2 and
                0 <= numeric(context["max_absolute_error"]) <= 1e-9,
                "incomplete or failed SciPy collocation comparison")
        observations = evidence.file("study12-quanteda-keyness", "study24-observations.json")[0]
        require(hashlib.sha256(observations.read_bytes()).hexdigest() == context["observations_sha256"],
                "collocation observation digest mismatch")
        ca = evidence.data("study12-quanteda-keyness", "study23-ca-receipt.json")
        check_true(ca, "passed")
        require(ca["protocol"] == "study23-correspondence-svd-v1" and
                ca["cases_compared"] == 57 and ca["production_cases"] == 1 and
                type(ca["axes_compared"]) is int and ca["axes_compared"] > 0 and
                type(ca["reconstruction_cases"]) is int and 0 < ca["reconstruction_cases"] <= 57,
                "incomplete correspondence analysis comparison")
        tolerances = {"eigen": 1e-8, "percent": 1e-6, "geometry": 1e-7}
        ca_errors = ca["max_absolute_errors"]
        require(set(ca_errors) == set(tolerances) and all(
            0 <= numeric(ca_errors[k]) <= threshold for k, threshold in tolerances.items()
        ), "correspondence analysis comparison tolerance exceeded")
        ca_input = evidence.file("study12-quanteda-keyness", "study23-ca-observations.json")[0]
        require(hashlib.sha256(ca_input.read_bytes()).hexdigest() == ca["observations_sha256"],
                "correspondence observations digest mismatch")
        return {"keyness_comparisons": len(rows),
                "historical_and_multilingual_selection_passed": True,
                "sklearn_cells_compared": cells, "sklearn_max_absolute_error": max(errors),
                "scipy_collocation_tables": context["tables_compared"],
                "scipy_collocation_max_absolute_error": context["max_absolute_error"],
                "scipy_ca_cases": ca["cases_compared"], "scipy_ca_axes": ca["axes_compared"],
                "scipy_ca_max_absolute_errors": ca_errors}
    if lane == "paired_scale":
        r = evidence.data("study14-paired-scale", "comparison.json")
        check_true(r, "passed")
        require(r["candidate_commit"] == commit, "scale candidate revision differs from report")
        require(re.fullmatch(r"[a-f0-9]{40}", r["baseline_commit"]) is not None, "invalid baseline")
        scales = [100000, 1000000] + ([2000000] if suite != "weekly" else [])
        require(r["scales"] == scales, "unexpected paired scales")
        require([t["tokens"] for t in r["tiers"]] == scales, "missing measured scale")
        metrics = {}
        for tier in r["tiers"]:
            keys = ("cold_index_ms", "warm_index_ms", "first_hit_p95_ms", "full_query_p95_ms",
                    "peak_rss_bytes", "index_bytes")
            metrics[str(tier["tokens"])] = {
                k: {field: numeric(tier["metrics"][k][field]) for field in ("baseline", "candidate")}
                | {"advisory_review": tier["metrics"][k]["review"] is True} for k in keys
            }
        # Verify the source receipts really belong to this comparator receipt.
        for name in ("baseline", "candidate"):
            raw = evidence.file("study14-paired-scale", name + ".json")[0].read_bytes()
            require(hashlib.sha256(raw).hexdigest() == r[name + "_receipt_sha256"],
                    f"{name} receipt digest mismatch")
        return {"baseline_commit": r["baseline_commit"], "exact_outputs": True,
                "metrics": metrics, "timing_interpretation": "single paired runner; advisory only"}
    if lane == "grammar":
        result = {}
        for language in ("la", "sa", "grc"):
            r = evidence.data("study12-ud-" + language, "receipt.json")
            check_true(r, "all_passed")
            result[language] = count_passed(r["checks"])
        return {"official_scorer_checks_by_language": result}
    if lane == "latin_reuse":
        r = evidence.data("study13-epic-retrieval", "anchor-receipt.json")
        require(r["passim_positive_execution_control"] == "passed", "missing Passim execution control")
        panel = evidence.data("study19-blind-review-panel", "blind-panel.json")
        template = evidence.data("study19-blind-review-panel", "reviewer-template.json")
        return {"known_positive_only": True, **panel_stats(panel, template),
                "methods": {name: {
                    "known_positive_recall_at_10": numeric(method["micro_recall_at_10"]),
                    "known_ndcg_at_10": numeric(method["known_ndcg_at_10"]),
                    "unjudged_returned": numeric(method["unjudged_returned"])
                } for name, method in sorted(r["results"].items())}}
    if lane == "greek_reuse":
        r = evidence.data("study19-pta-ranking-receipt", "ranking-receipt.json")
        panel = evidence.data("study19-pta-blind-review", "blind-panel.json")
        template = evidence.data("study19-pta-blind-review", "reviewer-template.json")
        return {**panel_stats(panel, template), "methods": {
            name: {"candidate_count": sum(method["candidate_counts"].values()),
                   "returned": sum(map(len, method["rankings"].values()))}
            for name, method in sorted(r["methods"].items())}}
    if lane == "historical_scale":
        paths = evidence.file("study14-historical-scale", "receipt.json", count=2)
        sizes = {}
        for path in paths:
            r = strict_json(path.read_bytes())
            check_true(r, "all_checks_passed")
            check_true(r, "independent_hit_count_matches")
            require(r["report_kind"] == "study_scale" and
                    r["suite_id"] == "crispfolio-study14-historical-ud" and
                    r["evidence_kind"] == "realEvaluation" and len(r["tiers"]) == 1,
                    "unexpected historical receipt protocol")
            source, tier = r["dataset_provenance"], r["tiers"][0]
            requested, actual = source["requested_tokens"], source["actual_tokens"]
            require(type(requested) is int and type(actual) is int and actual >= requested and
                    requested not in sizes and tier["target_tokens"] == requested and
                    tier["actual_tokens"] == actual and tier["passage_count"] == source["passages"] and
                    tier["hit_count"] == source["expected_hits"], "historical provenance differs")
            # Complete sentences can overshoot the requested number by the
            # final sentence. Keep both denominators; do not pad or truncate.
            sizes[requested] = actual
        require(sorted(sizes) == [100000, 1000000], "unexpected requested historical scale")
        return {"historical_tokens": [{"requested": k, "actual": sizes[k]} for k in sorted(sizes)],
                "independent_counts_match": True}
    raise ValueError("unknown lane")


def panel_stats(panel, template):
    require(panel["protocol"] == "study19-blind-review-v1", "unknown review protocol")
    require(panel["panel_id"] == template["panel_id"] and
            panel["protocol"] == template["protocol"], "template and panel differ")
    pairs = [p["pair_id"] for p in panel["pairs"]]
    judgments = template["judgments"]
    require(bool(pairs) and len(pairs) == len(set(pairs)), "empty or duplicate panel")
    require(len(judgments) == len(pairs) and
            {j["pair_id"] for j in judgments} == set(pairs) and
            all(j["label"] is None and j["reason"] == "" for j in judgments),
            "expected one blank judgment per pair")
    return {"panel_id": panel["panel_id"], "unique_pairs": len(pairs),
            "human_first_pass_judgments_required": 2 * len(pairs),
            "human_precision": None, "human_evaluation": "not established by this automated run"}


def build(root, statuses, suite, commit, run_url):
    require(suite in SUITES, "unknown suite")
    require(re.fullmatch(r"[a-f0-9]{40}", commit) is not None, "expected full tested commit")
    require(set(statuses) == set(LANES), "missing or unknown lane status")
    expected = SUITES[suite]
    lanes = {}
    for lane in LANES:
        status = statuses[lane]
        evidence = Evidence(root)
        record = {"required": lane in expected, "job_result": status, "evidence": []}
        if lane not in expected:
            record["status"] = "not_requested" if status == "skipped" else "unexpected_job"
        elif status != "success":
            record["status"] = "not_verified"
        else:
            try:
                record["measurements"] = inspect_lane(lane, evidence, commit, suite)
                record["status"] = "verified"
            except (OSError, ValueError, KeyError, TypeError, csv.Error, AttributeError) as exc:
                record.update(status="invalid_evidence", error=str(exc)[:300])
        record["evidence"] = evidence.files
        lanes[lane] = record
    return {"schema": SCHEMA, "suite": suite, "commit": commit, "workflow_run": run_url,
            "passed": all(r["status"] in ("verified", "not_requested") for r in lanes.values()),
            "lanes": lanes, "limitations": [
                "Verified means the specified checks ran and their receipts were present; not general scientific validity.",
                "Known-positive recall is not precision; candidate counts are not accuracy.",
                "Human judgments, untested methods, devices, and datasets are not validated by this run.",
                "Timing is advisory; one matched runner is not a cross-platform performance claim."
            ]}


def markdown(report):
    lines = ["# Scientific validation", "", f"Suite: **{report['suite']}**",
             f"Tested commit: `{report['commit']}`", f"Run: {report['workflow_run']}",
             "", f"Automated evidence gate: **{'PASS' if report['passed'] else 'NOT VERIFIED'}**",
             "", "| Lane | Job result | Evidence |", "| --- | --- | --- |"]
    for name, record in report["lanes"].items():
        lines.append(f"| {name} | {record['job_result']} | {record['status']} |")
    for name, record in report["lanes"].items():
        if "measurements" in record:
            lines += ["", f"## {name}", "", "```json",
                      json.dumps(record["measurements"], indent=2, allow_nan=False), "```"]
    lines += ["", "## Limits", ""] + ["- " + item for item in report["limitations"]]
    return "\n".join(lines) + "\n"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--artifacts", type=Path, required=True)
    parser.add_argument("--statuses", required=True, help="JSON object of GitHub job results")
    parser.add_argument("--suite", choices=SUITES, required=True)
    parser.add_argument("--commit", required=True)
    parser.add_argument("--run-url", required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    report = build(args.artifacts, strict_json(args.statuses), args.suite, args.commit, args.run_url)
    args.out.mkdir(parents=True, exist_ok=True)
    (args.out / "report.json").write_text(json.dumps(report, indent=2, allow_nan=False) + "\n")
    md = markdown(report)
    (args.out / "report.md").write_text(md, encoding="utf-8")
    # Standalone readable evidence snapshot; no remote dependencies or source texts.
    (args.out / "index.html").write_text(
        '<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width">'
        '<title>Scientific validation</title><style>body{max-width:70rem;margin:2rem auto;'
        'padding:1rem;font:16px system-ui}pre{white-space:pre-wrap;overflow-wrap:anywhere}</style>'
        '<h1>Scientific validation evidence</h1><pre>' + html.escape(md) + '</pre>', encoding="utf-8")
    print(md)
    return 0 if report["passed"] else 1


if __name__ == "__main__":
    raise SystemExit(main())
