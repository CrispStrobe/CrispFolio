"""Check the frozen development-only selection and aggregate holdout evidence."""
import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1] / "docs" / "benchmarks"


class XenophonGapReceiptTest(unittest.TestCase):
    def setUp(self):
        self.data = json.loads((ROOT / "xenophon-gap-path.json").read_text())

    def test_scopes_and_cache_identity(self):
        audit = json.loads((ROOT / "xenophon-section-source-audit.json").read_text())
        previous = json.loads((ROOT / "xenophon-window-retrieval.json").read_text())
        dev, held = self.data["development"], self.data["holdout"]
        self.assertEqual(self.data["inputSha256"], audit["convertedSha256"])
        self.assertEqual(self.data["revision"], audit["revision"])
        self.assertEqual(self.data["licence"], "CC-BY-SA-4.0")
        self.assertEqual(self.data["modelSha256"], previous["modelSha256"])
        self.assertEqual(dev["refs"], previous["sampleRefs"])
        self.assertEqual(dev["cacheSha256"], previous["localVectorCacheSha256"])
        self.assertEqual(held["refs"], [r for r in audit["sampleRefs"] if r.rsplit(".", 1)[0] in {"1.4", "1.7"}])
        self.assertEqual(len(held["refs"]), 39)
        self.assertFalse(set(dev["refs"]) & set(held["refs"]))
        self.assertEqual(held["uniqueTextsEncoded"], 575)
        self.assertEqual(held["wholeInputsTruncated"], 5)
        self.assertEqual(held["localWindowsTruncated"], 0)
        self.assertEqual(len(held["cacheSha256"]), 64)
        for key, case in dev["cases"].items():
            scope, situation = key.split("/")
            for method, row in case["reciprocalBaselines"].items():
                prior = previous["results"][scope][situation][method]["csls"]
                self.assertEqual(row["topOne"], prior["reciprocalTopOne"])
                self.assertEqual(row["topTwo"], prior["reciprocalTopTwo"])

    def test_selection_does_not_promote_unqualified_policy(self):
        s = self.data["selection"]
        self.assertEqual(len(s["grid"]), 2 * len(s["floors"]) * len(s["mergePenalties"]) * len(s["regretThresholds"]))
        self.assertEqual(len(s["grid"]), 1344)
        counts = set()
        eligible = []
        for r in s["grid"]:
            counts.add((r["method"], r["floor"], r["mergePenalty"], r["minimumRegret"]))
            qualifies = (r["minimumScenarioPrecision"] >= s["minimumEachScenarioPrecision"]
                         and r["minimumScenarioRecall"] >= s["minimumEachScenarioRecall"]
                         and r["maximumAbsentUnitAcceptance"] <= s["maximumEachScenarioAbsentUnitAcceptance"])
            self.assertEqual(r["qualifies"], qualifies)
            self.assertLessEqual(r["correctEdges"], r["acceptedEdges"])
            if qualifies:
                eligible.append(r)
        self.assertEqual(len(counts), len(s["grid"]))
        self.assertEqual(s["initialQualifying"], 0)
        self.assertEqual(s["refinedWithoutRegretQualifying"], 0)
        self.assertFalse(eligible)
        self.assertIsNone(s["selected"])
        for split in ("development", "holdout"):
            for c in self.data[split]["cases"].values():
                self.assertIsNone(c["selectedPath"])

    def test_path_metrics_and_reported_gain(self):
        for split in ("development", "holdout"):
            for c in self.data[split]["cases"].values():
                for family in ("fixedPaths", "zeroFloorPaths"):
                    for row in c[family].values():
                        self.assertEqual(row["acceptedEdges"], row["oneToOne"] + 2 * (row["oneToTwo"] + row["twoToOne"]))
                        self.assertEqual(row["forcedMoves"], row["retainedMoves"] + row["weakForcedMoves"])
                        self.assertEqual(row["falseEdges"], row["acceptedEdges"] - row["correctEdges"])
                        self.assertLessEqual(row["correctEdges"], row["goldEdges"])
                        self.assertLessEqual(row["absentSourceAccepted"], row["absentSourceUnits"])
                        self.assertLessEqual(row["absentTargetAccepted"], row["absentTargetUnits"])
                        self.assertGreaterEqual(int(row["optimalPaths"]), 1)
                        self.assertAlmostEqual(row["precision"], row["correctEdges"] / row["acceptedEdges"]
                                               if row["acceptedEdges"] else 0)
                        self.assertAlmostEqual(row["recall"], row["correctEdges"] / row["goldEdges"])
        held = self.data["holdout"]["cases"]
        intact = held["unequalBoundaries/intact"]
        self.assertEqual(intact["reciprocalBaselines"]["local"]["topOne"]["correctEdges"], 18)
        self.assertEqual(intact["zeroFloorPaths"]["local"]["correctEdges"], 31)
        self.assertEqual(intact["zeroFloorPaths"]["local"]["falseEdges"], 0)
        omitted = held["equalBoundaries/sourceOmissions"]["zeroFloorPaths"]["local"]
        self.assertEqual(omitted["absentTargetAccepted"], 3)


if __name__ == "__main__":
    unittest.main()
