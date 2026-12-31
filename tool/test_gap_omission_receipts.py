"""Check the frozen independent-work experiment and fail-closed conclusions."""
import hashlib
import json
from pathlib import Path
import unittest

BENCHMARKS = Path(__file__).resolve().parents[1] / "docs" / "benchmarks"


class GapOmissionReceiptTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        raw = (BENCHMARKS / "gap-omission-plutarch-development.json").read_bytes()
        cls.development = json.loads(raw)
        cls.qualification = json.loads(
            (BENCHMARKS / "gap-omission-lysias-qualification.json").read_bytes()
        )
        cls.development_digest = hashlib.sha256(raw).hexdigest()

    def test_frozen_policy_bound_to_different_work_and_translator(self):
        a, b = self.development, self.qualification
        self.assertNotEqual(a["work"], b["work"])
        self.assertNotEqual(a["translator"], b["translator"])
        self.assertEqual(a["modelSha256"], b["modelSha256"])
        self.assertTrue(a["selectionQualified"])
        self.assertEqual(b["frozenPolicySourceSha256"], self.development_digest)
        self.assertEqual(a["chosenMargin"], b["frozenMargin"])
        self.assertEqual(a["chosenMargin"], .01)
        eligible = [c for c in a["candidates"] if c["eligible"]]
        self.assertEqual(len(eligible), 3)
        best = max(eligible, key=lambda c: (c["correctEdges"], -c["falseEdges"], c["margin"]))
        self.assertEqual(best["margin"], a["chosenMargin"])

    def test_all_methods_share_denominators_and_controls(self):
        for receipt in (self.development, self.qualification):
            self.assertEqual(receipt["localWindowsTruncated"], 0)
            self.assertEqual(len(receipt["sampleRefs"]), receipt["sampleReferences"])
            self.assertEqual(len(receipt["results"]), 33)
            disjoint = 0
            for methods in receipt["results"].values():
                gold = methods["omissionMarginPath"]["goldEdges"]
                for metrics in methods.values():
                    self.assertEqual(metrics["goldEdges"], gold)
                    self.assertEqual(metrics["correctEdges"] + metrics["falseEdges"], metrics["acceptedEdges"])
                    self.assertLessEqual(metrics["correctEdges"], gold)
                if gold == 0:
                    disjoint += 1
                    self.assertEqual(methods["omissionMarginPath"]["acceptedEdges"], 0)
            self.assertEqual(disjoint, 6)

    def test_qualification_safety_does_not_imply_coverage(self):
        rows = [r["omissionMarginPath"] for r in self.qualification["results"].values()]
        self.assertEqual(sum(r["correctEdges"] for r in rows), 64)
        self.assertEqual(sum(r["falseEdges"] for r in rows), 0)
        self.assertEqual(sum(r["absentSourceEdges"] + r["absentTargetEdges"] for r in rows), 0)
        self.assertEqual(sum(r["goldEdges"] for r in rows), 406)
        self.assertEqual(sum(r["goldEdges"] > 0 and not r["acceptedEdges"] for r in rows), 15)


if __name__ == "__main__":
    unittest.main()
