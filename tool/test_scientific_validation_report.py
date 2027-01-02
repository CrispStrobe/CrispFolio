import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from scientific_validation_report import Evidence, LANES, build, inspect_lane, markdown, panel_stats, strict_json


class ReportTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)
        self.commit = "a" * 40
        self.statuses = {lane: "success" if lane in {"cqp", "quanteda", "paired_scale"}
                         else "skipped" for lane in LANES}
        self.put("study12-cqp-reference/receipt.json", {"passed": True, "cases": [{"passed": True}]})
        self.put("study12-cqp-reference/study19-window-receipt.json", {"passed": True})
        self.put("study12-quanteda-keyness/study17-historical-receipt.json", {"passed": True})
        self.put("study12-quanteda-keyness/study19-multilingual-receipt.json", {"passed": True})
        self.put("study12-quanteda-keyness/study25-sklearn-receipt.json", {
            "protocol": "study25-sklearn-dfm-v1", "passed": True,
            "corpora": {lang: {"passed": True, "policies": {
                policy: {"passed": True, "documents": 2, "features": 3, "cells_compared": 18,
                         "max_abs_errors": {"raw": 0, "per10k": 0, "tfidf": 1e-16}}
                for policy in ("none", "preset", "adaptive", "combined")}}
                for lang in ("grc", "ar", "de", "en")}})
        self.put("study12-quanteda-keyness/study24-observations.json", {"test": True})
        self.put("study12-quanteda-keyness/study24-receipt.json", {
            "protocol": "study24-collocation-opportunity-v1", "passed": True,
            "tables_compared": 520, "production_fixture_rows": 2, "max_absolute_error": 1e-12,
            "observations_sha256": hashlib.sha256(
                (self.root / "study12-quanteda-keyness/study24-observations.json").read_bytes()
            ).hexdigest()})
        self.put("study12-quanteda-keyness/study23-ca-observations.json", {"test": True})
        self.put("study12-quanteda-keyness/study23-ca-receipt.json", {
            "protocol": "study23-correspondence-svd-v1", "passed": True,
            "cases_compared": 57, "production_cases": 1, "axes_compared": 60,
            "reconstruction_cases": 40,
            "max_absolute_errors": {"eigen": 1e-12, "percent": 1e-10, "geometry": 1e-10},
            "observations_sha256": hashlib.sha256(
                (self.root / "study12-quanteda-keyness/study23-ca-observations.json").read_bytes()
            ).hexdigest()})
        (self.root / "study12-quanteda-keyness/keyness.csv").write_text(
            "case_id,target,feature,passed\nc1,a,word,TRUE\n", encoding="utf-8")
        for side in ("baseline", "candidate"):
            self.put(f"study14-paired-scale/{side}.json", {"example": side})
        metric = {"baseline": 2, "candidate": 3, "review": False}
        keys = ("cold_index_ms", "warm_index_ms", "first_hit_p95_ms", "full_query_p95_ms",
                "peak_rss_bytes", "index_bytes")
        self.pair = {"passed": True, "candidate_commit": self.commit, "baseline_commit": "b" * 40,
                     "scales": [100000, 1000000],
                     "tiers": [{"tokens": n, "metrics": {k: metric for k in keys}}
                               for n in (100000, 1000000)]}
        for side in ("baseline", "candidate"):
            self.pair[f"{side}_receipt_sha256"] = hashlib.sha256(
                (self.root / f"study14-paired-scale/{side}.json").read_bytes()).hexdigest()
        self.put("study14-paired-scale/comparison.json", self.pair)

    def put(self, name, value):
        path = self.root / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(value), encoding="utf-8")

    def report(self, suite="weekly"):
        return build(self.root, self.statuses, suite, self.commit, "https://example.test/run/1")

    def test_weekly_selects_exact_evidence(self):
        r = self.report()
        self.assertTrue(r["passed"])
        self.assertEqual(r["lanes"]["grammar"]["status"], "not_requested")
        self.assertEqual(r["lanes"]["quanteda"]["measurements"]["keyness_comparisons"], 1)
        self.assertEqual(r["lanes"]["quanteda"]["measurements"]["sklearn_cells_compared"], 288)
        self.assertEqual(r["lanes"]["quanteda"]["measurements"]["scipy_collocation_tables"], 520)
        self.assertEqual(r["lanes"]["quanteda"]["measurements"]["scipy_ca_cases"], 57)
        self.assertEqual(len(r["lanes"]["paired_scale"]["evidence"]), 3)
        self.assertIn(self.commit, markdown(r))

    def test_missing_context_or_matrix_receipt_fails(self):
        for name in ("study24-receipt.json", "study25-sklearn-receipt.json", "study23-ca-receipt.json"):
            path = self.root / "study12-quanteda-keyness" / name
            raw = path.read_bytes()
            path.unlink()
            self.assertFalse(self.report()["passed"])
            path.write_bytes(raw)

    def test_ca_observation_digest_and_tolerance_rejected(self):
        path = self.root / "study12-quanteda-keyness/study23-ca-receipt.json"
        value = json.loads(path.read_text())
        value["max_absolute_errors"]["percent"] = 1
        self.put("study12-quanteda-keyness/study23-ca-receipt.json", value)
        self.assertFalse(self.report()["passed"])
        value["max_absolute_errors"]["percent"] = 0
        self.put("study12-quanteda-keyness/study23-ca-receipt.json", value)
        self.put("study12-quanteda-keyness/study23-ca-observations.json", {"tampered": True})
        self.assertFalse(self.report()["passed"])

    def test_failed_or_skipped_required_job_fails(self):
        for status in ("failure", "skipped", "cancelled"):
            self.statuses["cqp"] = status
            r = self.report()
            self.assertFalse(r["passed"])
            self.assertEqual(r["lanes"]["cqp"]["status"], "not_verified")

    def test_missing_and_duplicate_receipts_fail(self):
        f = self.root / "study12-cqp-reference/receipt.json"
        f.unlink()
        self.assertFalse(self.report()["passed"])
        self.put("study12-cqp-reference/receipt.json", {"passed": True, "cases": [{"passed": True}]})
        self.put("study12-cqp-reference/repeated/receipt.json", {"passed": True})
        self.assertFalse(self.report()["passed"])

    def test_stale_or_tampered_scale_rejected(self):
        self.pair["candidate_commit"] = "c" * 40
        self.put("study14-paired-scale/comparison.json", self.pair)
        self.assertFalse(self.report()["passed"])
        self.pair["candidate_commit"] = self.commit
        self.put("study14-paired-scale/comparison.json", self.pair)
        self.put("study14-paired-scale/candidate.json", {"tampered": True})
        self.assertFalse(self.report()["passed"])

    def test_extended_not_green_with_weekly_evidence(self):
        self.assertFalse(self.report("monthly")["passed"])
        self.assertFalse(self.report("release")["passed"])

    def test_historical_complete_sentence_overshoot_and_provenance(self):
        for requested, actual in ((100000, 100019), (1000000, 1000030)):
            self.put(f"study14-historical-scale/{requested}/receipt.json", {
                "report_kind": "study_scale", "suite_id": "crispfolio-study14-historical-ud",
                "evidence_kind": "realEvaluation", "all_checks_passed": True,
                "independent_hit_count_matches": True,
                "dataset_provenance": {"requested_tokens": requested, "actual_tokens": actual,
                                       "passages": 10, "expected_hits": 4},
                "tiers": [{"target_tokens": requested, "actual_tokens": actual,
                           "passage_count": 10, "hit_count": 4}]
            })
        result = inspect_lane("historical_scale", Evidence(self.root), self.commit, "monthly")
        self.assertEqual(result["historical_tokens"], [
            {"requested": 100000, "actual": 100019}, {"requested": 1000000, "actual": 1000030}])
        path = self.root / "study14-historical-scale/100000/receipt.json"
        altered = json.loads(path.read_text())
        altered["tiers"][0]["actual_tokens"] = 100000
        self.put("study14-historical-scale/100000/receipt.json", altered)
        with self.assertRaises(ValueError):
            inspect_lane("historical_scale", Evidence(self.root), self.commit, "monthly")

    def test_strict_json(self):
        for bad in ('{"key":1,"key":2}', '{"x":NaN}'):
            with self.assertRaises(ValueError):
                strict_json(bad)

    def test_panel_only_reports_workload_not_precision(self):
        panel = {"protocol": "study19-blind-review-v1", "panel_id": "p",
                 "pairs": [{"pair_id": "one"}]}
        template = {"protocol": panel["protocol"], "panel_id": "p",
                    "judgments": [{"pair_id": "one", "label": None, "reason": ""}]}
        report = panel_stats(panel, template)
        self.assertIsNone(report["human_precision"])
        self.assertEqual(report["human_first_pass_judgments_required"], 2)
        template["judgments"][0]["label"] = "relevant"
        with self.assertRaises(ValueError):
            panel_stats(panel, template)

    def test_no_arbitrary_artifact_contents(self):
        self.put("study12-cqp-reference/private-data.json", {"text": "PRIVATE TEXT"})
        self.assertNotIn("PRIVATE TEXT", json.dumps(self.report()))


if __name__ == "__main__":
    unittest.main()
