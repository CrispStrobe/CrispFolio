"""Check aggregate-only ARI-06 stress receipts and transfer provenance."""
import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1] / "docs" / "benchmarks"


def receipt(name):
    return json.loads((ROOT / (name + ".json")).read_text())


class SpanRetrievalReceipts(unittest.TestCase):
    def test_statistical_stress_counts_and_scope(self):
        data = receipt("balex-span-statistical")
        self.assertEqual(data["mode"], "statistical-only")
        self.assertEqual(data["inputSha256"], receipt("balex-editorial-segment-audit")["convertedSha256"])
        self.assertEqual(len(data["results"]), 4)
        self.assertEqual({(r["split"], r["scenario"]) for r in data["results"]},
                         {(s, c) for s in ("development", "test")
                          for c in ("intact-regrouped", "asymmetric-omissions")})
        for row in data["results"]:
            self.assertEqual(row["rows"], 32)
            x = row["statistical"]
            self.assertEqual(x["referenceSpans"], 32 if row["scenario"] == "intact-regrouped" else 26)
            gold, pred, hit = (x[k] for k in ("referenceArea", "proposedArea", "intersectionArea"))
            self.assertLessEqual(hit, min(gold, pred))
            self.assertAlmostEqual(x["regionPrecision"], hit / pred)
            self.assertAlmostEqual(x["regionRecall"], hit / gold)
            self.assertAlmostEqual(x["regionF1"], 2 * hit / (gold + pred))
            self.assertLessEqual(x["exactSpans"], min(x["referenceSpans"], x["proposedSpans"]))
            for side in ("source", "target"):
                self.assertLessEqual(x[side + "MissingWronglyLinked"], x[side + "MissingTokens"])
                if row["scenario"] == "intact-regrouped":
                    self.assertEqual(x[side + "MissingTokens"], 0)
            self.assertNotIn("semantic", row)
        hold = next(r for r in data["results"] if (r["split"], r["scenario"]) ==
                    ("test", "asymmetric-omissions"))
        self.assertEqual(hold["statisticalTrust"], "reliable")
        self.assertEqual(hold["statistical"]["sourceMissingWronglyLinked"], 33)
        self.assertEqual(hold["statistical"]["targetMissingWronglyLinked"], 86)

    def test_cicero_edition_audit(self):
        audit = receipt("cicero-section-source-audit")
        self.assertEqual(audit["licence"], "CC-BY-SA-4.0")
        self.assertEqual(audit["rows"], 104)
        self.assertEqual({x["file"] for x in audit["inputs"]},
                         {"phi0474.phi052.perseus-lat2.xml", "phi0474.phi052.perseus-eng2.xml"})
        self.assertEqual(audit["convertedSha256"], "0a580fc329052ed98333aa6cb4e56f9d6217d5cf7a99c308df3a91916ef3b82b")
        self.assertNotIn("source", audit)
        self.assertNotIn("target", audit)

    def test_cicero_frozen_cross_work_margins(self):
        data = receipt("cicero-frozen-margin-retrieval")
        audit = receipt("cicero-section-source-audit")
        pilot = receipt("classical-semantic-retrieval")["results"][-1]
        full = receipt("balex-full-pool-retrieval")
        self.assertEqual(data["inputSha256"], audit["convertedSha256"])
        self.assertEqual(data["modelSha256"], full["sha256"])
        self.assertEqual(data["sampleRows"], 48)
        self.assertEqual(data["uniqueTextsEncoded"], 96)
        self.assertEqual(data["textsTruncatedAt256"], 9)
        for row, p, f in zip(data["results"], pilot["results"], full["results"], strict=True):
            self.assertEqual(row["direction"], p["direction"])
            self.assertEqual(row["pilotFrozenMargin"], p["devSelectedMargin90"])
            self.assertEqual(row["fullFrozenMargin"], f["devSelectedMargin90"])
            for key in ("test", "testAtPilotFrozenMargin", "testAtFullFrozenMargin", "lengthOnly"):
                x = row[key]
                self.assertEqual(x["queries"], 48)
                self.assertLessEqual(x["correct"], x["accepted"])
                self.assertAlmostEqual(x["precision"], x["correct"] / x["accepted"])
                self.assertAlmostEqual(x["coverage"], x["accepted"] / 48)
        self.assertEqual([x["testAtFullFrozenMargin"]["correct"] for x in data["results"]], [23, 33])


if __name__ == "__main__":
    unittest.main()
