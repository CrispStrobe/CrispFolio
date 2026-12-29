"""Regressions for aggregate-only classical evaluation receipts."""
import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1] / "docs" / "benchmarks"
MODEL_SHA = "0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8"


def receipt(name):
    return json.loads((ROOT / (name + ".json")).read_text())


class ClassicalReceipts(unittest.TestCase):
    def score(self, row):
        p, s = row["predicted"], row["sureTotal"]
        self.assertAlmostEqual(row["precision"], row["possibleHit"] / p if p else 0)
        self.assertAlmostEqual(row["recall"], row["sureHit"] / s if s else 0)
        self.assertAlmostEqual(
            row["aer"], 1 - (row["sureHit"] + row["possibleHit"]) / (p+s) if p+s else 0
        )

    def test_exact_model_and_same_word_reference_samples(self):
        new = receipt("e5-small-classical-extraction")
        old = receipt("ugarit-neural-extraction")
        old_pairs = {r["pair"]: r for r in old["results"]}
        self.assertEqual(len(new["ugarit"]), 3)
        for block in new["ugarit"]:
            self.assertEqual(block["modelSha256"], MODEL_SHA)
            self.assertEqual(block["modelLicence"], "MIT")
            self.assertEqual(block["inputs"], old["inputs"])
            self.assertEqual(block["thresholdGrid"], old["thresholdGrid"])
            self.assertEqual(block["methodGrid"], old["methodGrid"])
            row = block["results"][0]
            prev = old_pairs[row["pair"]]
            for k in ("developmentRows", "testRows", "testPosition", "testStatisticalTransductive"):
                self.assertEqual(row[k], prev[k])
            for method in row["methods"]:
                for s in method["development"] + method["test"]:
                    self.score(s)
        a = new["alpheios"]
        before = receipt("alpheios-propertius-alignment")
        for k in ("convertedBytes", "convertedSha256", "developmentRows", "testRows"):
            self.assertEqual(a[k], before[k])
        self.assertEqual(a["model"]["sha256"], MODEL_SHA)
        e = next(m for m in a["model"]["methods"] if m["method"] == "entmax15")
        self.assertEqual(e["devPrecision80Threshold"], .5)
        for split in ("development", "test"):
            s = next(x for x in e[split] if x["threshold"] == .5)
            self.score(s)
            self.assertEqual(s["predicted"], 39)
            self.assertGreaterEqual(s["precision"], .8)

    def test_retrieval_operating_points_are_development_only(self):
        result = receipt("classical-semantic-retrieval")["results"]
        self.assertEqual(len(result), 5)
        self.assertTrue(all(p["textsTruncatedAt256"] == 0 for p in result))
        for pair in result:
            self.assertEqual(pair["sha256"], MODEL_SHA)
            self.assertEqual(pair["licence"], "MIT")
            self.assertEqual(len(pair["results"]), 2)
            for direction in pair["results"]:
                chosen = next((r["margin"] for r in direction["developmentMarginSweep"]
                               if r["accepted"] >= 8 and r["precision"] >= .9), None)
                self.assertEqual(chosen, direction["devSelectedMargin90"])
                for key in ("test", "testLengthOnly", "testAtSelectedMargin"):
                    row = direction[key]
                    if row is None:
                        self.assertIsNone(chosen)
                        continue
                    self.assertLessEqual(row["correct"], row["accepted"])
                    self.assertAlmostEqual(row["precision"], row["correct"] / row["accepted"] if row["accepted"] else 0)
                    self.assertAlmostEqual(row["coverage"], row["accepted"] / row["queries"])

        balex = next(p for p in result if p["input"].get("repository", "").endswith("/balex"))
        audit = receipt("balex-editorial-segment-audit")
        self.assertEqual((balex["developmentRows"], balex["testRows"]), (24, 48))
        self.assertEqual(balex["input"]["convertedSha256"], audit["convertedSha256"])
        self.assertEqual(balex["uniqueTextsEncoded"], 144)
        self.assertEqual([d["test"]["correct"] for d in balex["results"]], [41, 44])
        forward = balex["results"][0]["testAtSelectedMargin"]
        self.assertEqual((forward["correct"], forward["accepted"]), (41, 42))

    def test_full_balex_retrieval_census_and_frozen_pilot_margin(self):
        full = receipt("balex-full-pool-retrieval")
        prior = next(
            p for p in receipt("classical-semantic-retrieval")["results"]
            if p["input"].get("repository", "").endswith("/balex")
        )
        self.assertEqual(full["scope"], "full-balex-census")
        self.assertEqual(full["sha256"], prior["sha256"])
        self.assertEqual(full["input"]["convertedSha256"], prior["input"]["convertedSha256"])
        self.assertEqual((full["developmentRows"], full["testRows"]), (174, 146))
        self.assertEqual(full["textsTruncatedAt256"], 0)
        self.assertEqual(full["uniqueTextsEncoded"], 640)
        for row, pilot in zip(full["results"], prior["results"], strict=True):
            self.assertEqual(row["direction"], pilot["direction"])
            self.assertEqual(row["publishedPilotMargin"], pilot["devSelectedMargin90"])
            self.assertEqual((row["developmentCandidates"], row["testCandidates"]), (174, 146))
            self.assertEqual(row["nonPilotQueriesFullPool"]["queries"], 98)
            for key, total in (
                ("development", 174), ("test", 146), ("testLengthOnly", 146),
                ("testAtSelectedMargin", 146), ("testAtPublishedPilotMargin", 146),
                ("nonPilotQueriesFullPool", 98), ("nonPilotAtPublishedPilotMargin", 98),
            ):
                metric = row[key]
                if metric is None:
                    self.assertIsNone(row["devSelectedMargin90"])
                    continue
                self.assertEqual(metric["queries"], total)
                self.assertLessEqual(metric["correct"], metric["accepted"])
                self.assertLessEqual(metric["accepted"], total)
                self.assertAlmostEqual(metric["coverage"], metric["accepted"] / total)
                self.assertAlmostEqual(metric["precision"], metric["correct"] / metric["accepted"] if metric["accepted"] else 0)
            selected = next((r["margin"] for r in row["developmentMarginSweep"]
                             if r["accepted"] >= 8 and r["precision"] >= .9), None)
            self.assertEqual(row["devSelectedMargin90"], selected)

    def test_cross_encoder_agreement_respects_development_gate_and_set_counts(self):
        rows = receipt("classical-encoder-agreement")["results"]
        self.assertEqual(len(rows), 4)
        for row in rows:
            choices = []
            for option in row["options"]:
                development = option["development"]["intersection"]
                if development["predicted"] >= 30 and development["precision"] >= .8:
                    choices.append((development["recall"], option["id"]))
                for split in ("development", "test"):
                    m = option[split]
                    for s in m.values():
                        self.score(s)
                    a, b = m["first"]["predicted"], m["second"]["predicted"]
                    intersection, union = m["intersection"]["predicted"], m["union"]["predicted"]
                    self.assertLessEqual(intersection, min(a, b))
                    self.assertEqual(union, a + b - intersection)
            # Stable order for ties, matching the prespecified fixed option first.
            selected = max(choices, key=lambda x: x[0])[1] if choices else None
            self.assertEqual(row["devPrecision80Intersection"], selected)

    def test_balex_audit_scope_and_holds(self):
        audit = receipt("balex-editorial-segment-audit")
        self.assertEqual(audit["licence"], "CC-BY-SA-4.0")
        self.assertEqual((audit["sourceSegments"], audit["targetSegments"]), (338, 337))
        self.assertEqual((audit["developmentRows"], audit["testRows"]), (174, 146))
        self.assertEqual(audit["heldParagraphs"], [3, 62, 78])
        self.assertEqual(len(audit["held"]), 19)
        self.assertNotIn("development", audit)
        self.assertNotIn("test", audit)


if __name__ == "__main__":
    unittest.main()
