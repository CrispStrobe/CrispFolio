"""Aggregate evidence consistency, not a claim of independent word gold."""
import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1] / "docs" / "benchmarks"


class XenophonReceiptTest(unittest.TestCase):
    def test_partial_panel_provenance(self):
        audit = json.loads((ROOT / "xenophon-section-source-audit.json").read_text())
        data = json.loads((ROOT / "xenophon-window-retrieval.json").read_text())
        self.assertEqual(audit["availableSections"], 1469)
        self.assertEqual(len(audit["sampleRefs"]), 205)
        self.assertEqual(data["sampleRefs"], [r for r in audit["sampleRefs"]
                                             if r.rsplit(".", 1)[0] in {"1.1", "1.5", "1.10"}])
        self.assertEqual(data["inputSha256"], audit["convertedSha256"])
        self.assertEqual(data["inputBytes"], audit["convertedBytes"])
        self.assertEqual(data["revision"], audit["revision"])
        self.assertEqual(data["licence"], "CC-BY-SA-4.0")
        self.assertEqual(data["scope"], "panel")
        self.assertEqual((data["sampleReferences"], data["mergedTargetUnits"]), (47, 25))
        self.assertEqual(data["uniqueTextsEncoded"], 682)
        self.assertEqual(data["wholeInputsTruncated"], 7)
        self.assertEqual(data["localWindowsTruncated"], 0)
        self.assertEqual(data["modelSha256"], "0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8")
        self.assertEqual(len(data["localVectorCacheSha256"]), 64)

    def test_all_methods_have_same_gold_denominator_and_valid_metrics(self):
        data = json.loads((ROOT / "xenophon-window-retrieval.json").read_text())
        expected = {
            "equalBoundaries": {"intact": (47, 47, 47), "targetOmissions": (47, 37, 37),
                                "sourceOmissions": (37, 47, 37)},
            "unequalBoundaries": {"intact": (47, 25, 47), "targetOmissions": (47, 20, 38),
                                  "sourceOmissions": (37, 25, 37)},
        }
        for scope, cases in data["results"].items():
            for case, methods in cases.items():
                source, target, total = expected[scope][case]
                for method in methods.values():
                    for row in method.values():
                        self.assertEqual((row["sourceUnits"], row["targetUnits"]), (source, target))
                        self.assertEqual(row["partialTargetUnits"], 9 if scope == "unequalBoundaries"
                                         and case == "sourceOmissions" else 0)
                        for direction in ("forwardTopOne", "reverseTopOne"):
                            m = row[direction]
                            self.assertTrue(0 <= m["correct"] <= m["accepted"] <= m["queries"])
                            self.assertLessEqual(m["absentAccepted"], m["absentQueries"])
                            self.assertLessEqual(m["correct"] + m["absentAccepted"], m["accepted"])
                        for key in ("reciprocalTopOne", "reciprocalTopTwo"):
                            m = row[key]
                            self.assertEqual(m["goldEdges"], total)
                            self.assertEqual(m["falseEdges"], m["acceptedEdges"] - m["correctEdges"])
                            self.assertTrue(0 <= m["correctEdges"] <= total)
                            self.assertLessEqual(m["absentSourceEdges"], m["falseEdges"])
                            self.assertLessEqual(m["absentTargetEdges"], m["falseEdges"])
                            self.assertAlmostEqual(m["precision"], m["correctEdges"] / m["acceptedEdges"]
                                                   if m["acceptedEdges"] else 0)
                            self.assertAlmostEqual(m["recall"], m["correctEdges"] / total)
        unequal = data["results"]["unequalBoundaries"]["intact"]
        self.assertEqual(unequal["full"]["csls"]["reciprocalTopTwo"]["correctEdges"], 28)
        self.assertEqual(unequal["local"]["csls"]["reciprocalTopTwo"]["correctEdges"], 26)
        omitted = data["results"]["equalBoundaries"]["targetOmissions"]
        self.assertEqual(omitted["local"]["csls"]["reciprocalTopOne"]["absentSourceEdges"], 3)


if __name__ == "__main__":
    unittest.main()
