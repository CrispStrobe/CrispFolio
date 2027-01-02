import copy
import json
from pathlib import Path
import unittest

from study14_scale_compare import compare

SCALES = [100000, 1000000]


class ScaleCompareTest(unittest.TestCase):
    def setUp(self):
        path = Path(__file__).resolve().parents[1] / "docs/benchmarks/study14_scale_baseline.json"
        self.baseline = json.loads(path.read_text(encoding="utf-8"))
        self.candidate = copy.deepcopy(self.baseline)

    def test_exact_parity(self):
        self.assertTrue(compare(self.baseline, self.candidate, SCALES)["passed"])

    def test_cross_run_digest_drift_fails_even_when_restart_matches(self):
        check = self.candidate["tiers"][0]["cancellation_check"]
        check["baseline_table_sha256"] = check["restarted_table_sha256"] = "0" * 64
        result = compare(self.baseline, self.candidate, SCALES)
        self.assertFalse(result["passed"])
        self.assertIn("baseline_table_sha256", result["correctness_failures"][0])

    def test_timing_is_advisory(self):
        metrics = self.candidate["tiers"][0]
        metrics["full_query_p95_ms"] *= 3
        result = compare(self.baseline, self.candidate, SCALES)
        self.assertTrue(result["passed"])
        self.assertTrue(result["tiers"][0]["metrics"]["full_query_p95_ms"]["review"])

    def test_missing_cancellation_or_scale_fails(self):
        self.candidate["tiers"][0].pop("cancellation_check")
        with self.assertRaises(ValueError):
            compare(self.baseline, self.candidate, SCALES)
        self.candidate = copy.deepcopy(self.baseline)
        self.candidate["tiers"].pop()
        with self.assertRaises(ValueError):
            compare(self.baseline, self.candidate, SCALES)

    def test_different_runner_or_counts_fail(self):
        self.candidate["environment"]["cpu_count"] += 1
        with self.assertRaises(ValueError):
            compare(self.baseline, self.candidate, SCALES)
        self.candidate = copy.deepcopy(self.baseline)
        self.candidate["tiers"][0]["work_count"] += 1
        self.assertFalse(compare(self.baseline, self.candidate, SCALES)["passed"])


if __name__ == "__main__":
    unittest.main()
