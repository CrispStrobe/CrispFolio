"""Integrity checks for the aggregate-only cross-language stress receipt."""
import json
from pathlib import Path
import unittest

RECEIPT = Path(__file__).resolve().parents[1] / "docs/benchmarks/parallel-stress.json"
METHODS = ("orderedPath", "supportedOrderedPath", "reciprocalTopOne", "rawReciprocal", "consensusReciprocal", "supportedReciprocal")


class ParallelStressReceipt(unittest.TestCase):
    def setUp(self):
        self.report = json.loads(RECEIPT.read_text())

    def test_provenance(self):
        self.assertEqual(self.report["schema"], "parallel-stress-receipt-v1")
        self.assertEqual(self.report["truncatedWindows"], 0)
        self.assertEqual(self.report["modelLicence"], "MIT")
        self.assertEqual(self.report["vectorIdentity"]["modelSha256"],
                         "0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8")
        self.assertEqual(self.report["vectorIdentity"]["count"], 989)
        self.assertEqual([len(p["selectedRefs"]) for p in self.report["panels"]],
                         [8, 9, 12, 24])
        self.assertEqual([p["availablePairs"] for p in self.report["panels"]],
                         [32, 9, 96, 100])
        self.assertEqual([p["pair"] for p in self.report["panels"]],
                         ["grc-deu", "grc-eng", "ar-la", "grc-la"])

    def test_census_and_reordering_invariance(self):
        for panel in self.report["panels"]:
            scenarios = panel["scenarios"]
            self.assertEqual(len(scenarios), 10)
            count = len(panel["selectedRefs"])
            for name, result in scenarios.items():
                gold = result[METHODS[0]]["goldEdges"]
                if name == "disjoint":
                    self.assertEqual(gold, 0)
                elif name in ("intact", "adjacent-swaps", "global-permutation",
                              "target-corruption", "both-corrupted"):
                    self.assertEqual(gold, count)
                for method in METHODS:
                    row = result[method]
                    self.assertEqual(row["goldEdges"], gold)
                    self.assertEqual(row["acceptedEdges"], row["correctEdges"]+row["falseEdges"])
                    self.assertLessEqual(row["correctEdges"], gold)
                    self.assertLessEqual(row["absentSourceEdges"], row["falseEdges"])
                    self.assertLessEqual(row["absentTargetEdges"], row["falseEdges"])
                for before, after in (("orderedPath", "supportedOrderedPath"),
                                      ("reciprocalTopOne", "supportedReciprocal"),
                                      ("reciprocalTopOne", "consensusReciprocal"),
                                      ("rawReciprocal", "consensusReciprocal")):
                    for key in ("correctEdges", "falseEdges", "acceptedEdges"):
                        self.assertLessEqual(result[after][key], result[before][key])
            for name in ("adjacent-swaps", "global-permutation"):
                for method in ("reciprocalTopOne", "rawReciprocal", "consensusReciprocal", "supportedReciprocal"):
                    self.assertEqual(scenarios[name][method], scenarios["intact"][method])

    def test_exact_aggregate_and_no_promotion(self):
        expected = {
            "orderedPath": (280, 307, 10),
            "reciprocalTopOne": (335, 358, 8),
            "rawReciprocal": (224, 256, 7),
            "consensusReciprocal": (224, 244, 7),
            "supportedOrderedPath": (91, 91, 0),
            "supportedReciprocal": (104, 106, 2),
        }
        for method, (correct, accepted, disjoint) in expected.items():
            rows = [s[method] for p in self.report["panels"] for s in p["scenarios"].values()]
            self.assertEqual(sum(r["goldEdges"] for r in rows), 405)
            self.assertEqual(sum(r["correctEdges"] for r in rows), correct)
            self.assertEqual(sum(r["acceptedEdges"] for r in rows), accepted)
            self.assertEqual(sum(r["acceptedEdges"] for r in rows if r["goldEdges"] == 0), disjoint)


if __name__ == "__main__":
    unittest.main()
