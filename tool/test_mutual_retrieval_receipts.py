"""Aggregate-only regression tests for the document and omission diagnostics."""
import json
from pathlib import Path
import unittest

RECEIPTS = Path(__file__).resolve().parents[1] / "docs" / "benchmarks"
MODEL_SHA = "0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8"


def load(name):
    return json.loads((RECEIPTS / (name + ".json")).read_text())


class MutualRetrievalReceipts(unittest.TestCase):
    def metrics(self, row):
        q, a, c = (row[k] for k in ("queries", "accepted", "correct"))
        self.assertTrue(0 <= c <= a <= q)
        self.assertTrue(0 <= row["unmatchedAccepted"] <= row["unmatchedQueries"] <= q)
        self.assertLessEqual(c + row["unmatchedAccepted"], a)
        self.assertAlmostEqual(row["precision"], c / a if a else 0)
        self.assertAlmostEqual(row["coverage"], a / q)
        self.assertGreaterEqual(row["meanReciprocalRank"], 0)
        self.assertLessEqual(row["meanReciprocalRank"], 1)

    def verify_gate(self, modes, selected):
        qualifying = []
        for mode, entries in modes.items():
            for e in entries:
                self.metrics(e)
                if e["accepted"] >= 30 and e["precision"] >= .9:
                    qualifying.append((e["accepted"], e["precision"], mode, e))
        if not qualifying:
            self.assertIsNone(selected)
            return
        best = max(qualifying, key=lambda a: a[:2])
        self.assertIsNotNone(selected)
        self.assertEqual((selected["mode"], selected["reciprocal"], selected["margin"]),
                         (best[2], best[3]["reciprocal"], best[3]["margin"]))
        self.assertEqual(selected["development"], {k:v for k,v in best[3].items()
                                                   if k not in ("margin", "reciprocal")})
        self.metrics(selected["test"])

    def test_pud_sources_and_document_groups(self):
        audit = load("pud-retrieval-source-audit")
        self.assertEqual(audit["availableRows"], 1000)
        self.assertEqual(audit["availableDocumentGroups"], 397)
        self.assertEqual(audit["partitionDocumentGroups"], {"development": 133, "test": 264})
        self.assertEqual(audit["licence"], "CC-BY-SA-3.0")
        self.assertEqual(audit["heldCrossSplitDuplicates"], [])
        refs = audit["sampleRefs"]
        self.assertEqual((len(refs["development"]), len(refs["test"])), (60, 120))
        self.assertEqual(len({r[:-3] for r in refs["development"] + refs["test"]}), 180)
        report = load("pud-mutual-retrieval")
        self.assertEqual(report["inputSha256"], audit["convertedSha256"])
        self.assertEqual(report["inputBytes"], audit["convertedBytes"])
        self.assertEqual(report["inputs"], audit["inputs"])
        self.assertEqual(report["uniqueTextsEncoded"], 540)
        for pair in report["results"]:
            for direction in pair["results"]:
                omitted = direction["omittedCandidateDiagnostic"]
                self.assertEqual(omitted["testModes"]["cosine"]["all"]["unmatchedQueries"], 24)
                mutual = omitted["testModes"]["csls"]["mutual"]
                self.assertEqual(mutual["unmatchedAccepted"], 0)
                self.assertEqual(mutual["correct"], mutual["accepted"])
                self.assertGreaterEqual(mutual["correct"], 95)
                self.assertEqual(omitted["closedSetGateOnOmissions"]["unmatchedAccepted"], 24)


    def test_all_aggregate_scores_use_development_only_gates(self):
        for name, pair_count in (("pud-mutual-retrieval", 3), ("balex-mutual-retrieval", 1)):
            data = load(name)
            self.assertEqual(data["modelSha256"], MODEL_SHA)
            self.assertEqual(data["modelLicence"], "MIT")
            self.assertEqual(data["textsTruncatedAt256"], 0)
            self.assertEqual((data["developmentRows"], data["testRows"]), (60, 120))
            self.assertEqual(len(data["results"]), pair_count)
            self.assertEqual(len(data["localVectorCacheSha256"]), 64)
            for pair in data["results"]:
                self.assertEqual(len(pair["results"]), 2)
                for row in pair["results"]:
                    self.verify_gate(row["developmentModes"], row["devSelectedGate"])
                    for mode in row["testModes"].values():
                        self.metrics(mode["all"])
                        self.metrics(mode["mutual"])
                        self.assertEqual(mode["all"]["unmatchedQueries"], 0)
                    omitted = row["omittedCandidateDiagnostic"]
                    self.verify_gate(omitted["developmentModes"], omitted["devSelectedGate"])
                    for mode in omitted["testModes"].values():
                        self.metrics(mode["all"])
                        self.metrics(mode["mutual"])
                        self.assertGreater(mode["all"]["unmatchedQueries"], 0)
                        self.assertEqual(mode["all"]["unmatchedQueries"], mode["all"]["unmatchedAccepted"])
                    if omitted["closedSetGateOnOmissions"] is not None:
                        self.metrics(omitted["closedSetGateOnOmissions"])

    def test_untouched_validation_and_omission_risk_gate(self):
        pilot = load("pud-retrieval-source-audit")
        audit = load("pud-validation-source-audit")
        report = load("pud-validation-risk-retrieval")
        refs = audit["sampleRefs"]
        self.assertEqual(audit["inputs"], pilot["inputs"])
        self.assertEqual(refs["development"], pilot["sampleRefs"]["development"])
        self.assertEqual(audit["pilotTestRefs"], pilot["sampleRefs"]["test"])
        self.assertEqual(len(refs["test"]), 100)
        self.assertEqual(sum(r.startswith("n") for r in refs["test"]), 50)
        self.assertEqual(sum(r.startswith("w") for r in refs["test"]), 50)
        self.assertEqual(len({r[:-3] for r in refs["development"] + refs["test"] +
                              audit["pilotTestRefs"]}), 280)
        self.assertEqual(report["inputSha256"], audit["convertedSha256"])
        self.assertEqual(report["inputBytes"], audit["convertedBytes"])
        self.assertEqual(report["inputs"], audit["inputs"])
        self.assertEqual(report["modelSha256"], MODEL_SHA)
        self.assertEqual(report["uniqueTextsEncoded"], 480)
        self.assertEqual(report["textsTruncatedAt256"], 0)
        totals = dict(risk_correct=0, risk_accepted=0, risk_missing=0,
                      fixed_correct=0, fixed_missing=0, old_missing=0, old_correct=0)
        for pair in report["results"]:
            for direction in pair["results"]:
                omitted = direction["omittedCandidateDiagnostic"]
                qualified = []
                for mode, entries in omitted["developmentModes"].items():
                    for row in entries:
                        self.metrics(row)
                        self.assertEqual(row["unmatchedQueries"], 12)
                        if (row["accepted"] >= 30 and row["precision"] >= .9
                                and row["unmatchedAccepted"] / row["unmatchedQueries"] <= .05):
                            qualified.append((row["correct"], row["precision"], row["reciprocal"], mode, row))
                self.assertTrue(qualified)
                # Same deterministic order as the Dart implementation:
                # cosine before CSLS, reciprocal preferred, lowest margin first.
                best = max(qualified, key=lambda x: x[:3])
                gate = omitted["riskSelectedGate"]
                self.assertEqual((gate["mode"], gate["reciprocal"], gate["margin"]),
                                 (best[3], best[4]["reciprocal"], best[4]["margin"]))
                self.assertEqual(gate["development"], {k:v for k,v in best[4].items()
                                                       if k not in ("margin", "reciprocal")})
                test = gate["test"]
                self.metrics(test)
                self.assertEqual(test["unmatchedQueries"], 20)
                self.assertEqual(test["queries"], 100)
                self.metrics(omitted["riskGateOnIntactPool"])
                self.assertEqual(omitted["riskGateOnIntactPool"]["unmatchedQueries"], 0)
                fixed = omitted["testModes"]["csls"]["mutual"]
                old = omitted["devSelectedGate"]["test"]
                for key, row, field in (
                    ("risk_correct", test, "correct"), ("risk_accepted", test, "accepted"),
                    ("risk_missing", test, "unmatchedAccepted"),
                    ("fixed_correct", fixed, "correct"), ("fixed_missing", fixed, "unmatchedAccepted"),
                    ("old_missing", old, "unmatchedAccepted"), ("old_correct", old, "correct"),
                ):
                    totals[key] += row[field]
        self.assertEqual(totals, dict(risk_correct=476, risk_accepted=476, risk_missing=0,
                                      fixed_correct=478, fixed_missing=0, old_missing=54, old_correct=477))

if __name__ == "__main__":
    unittest.main()
