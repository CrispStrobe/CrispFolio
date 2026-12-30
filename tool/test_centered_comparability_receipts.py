"""Small committed research receipts; no source text or embeddings required."""
import copy
import hashlib
import json
from pathlib import Path
import unittest

from benchmark_centered_comparability import frozen, qualified, PINS, FIELDS
from prepare_dense_identity import PANELS, STRATA, WIDTH, STRIDE, WINDOWS, BLOCK

ROOT = Path(__file__).resolve().parents[1]
BENCH = ROOT / "docs" / "benchmarks"


def read(name):
    return (BENCH / f"centered-comparability-{name}.json").read_bytes()


class CenteredReceipts(unittest.TestCase):
    def test_frozen_development_policy(self):
        raw = read("development")
        d = json.loads(raw)
        self.assertEqual(frozen(raw), (d["selected"], False))
        self.assertEqual(d["selected"], dict(
            kind="coarse", residualFloor=.1, margin=.05,
            minimumGroups=2, minimumFraction=.5, minimumRawAnchors=1,
            combine="rescue"))
        self.assertEqual(d["safePolicies"], 412)
        self.assertEqual(len(d["grid"]), 2160)
        self.assertEqual(len(d["structuralCases"]), 56)
        self.assertEqual(tuple(d["summary"][f] for f in FIELDS),
                         (0, 0, 0, 0, 8, 7, 26, 2, 5, 2, 0, 0))
        for key, value in (("summary", {}), ("readerPromotion", True),
                           ("selected", {})):
            altered = copy.deepcopy(d)
            altered[key] = value
            with self.assertRaises(ValueError):
                frozen(json.dumps(altered))

    def test_source_pins(self):
        registry = json.loads((ROOT / "tool" / "alcorpus_works.json").read_bytes())
        works = {r["id"]: r for r in registry["works"]}
        for split, census in (("development", 180), ("qualification", 144)):
            audit = json.loads(read(split + "-source-audit"))
            self.assertEqual(audit["revision"], registry["revision"])
            self.assertEqual(audit["licence"], "CC-BY-SA-4.0")
            self.assertEqual((audit["manifestSha256"], audit["unitsSha256"]),
                             PINS[split])
            self.assertEqual((audit["strata"], audit["windowWords"],
                              audit["strideWords"], audit["windowsPerStratum"]),
                             (STRATA, WIDTH, STRIDE, WINDOWS))
            self.assertEqual(audit["uniqueWindows"], census)
            self.assertEqual(tuple(audit["witnesses"]), PANELS[split])
            for work, pair in audit["witnesses"].items():
                self.assertEqual(set(pair), {"ar", "la"})
                for lang, witness in pair.items():
                    r = works[work + "." + lang]
                    self.assertEqual(r["licence"], "CC-BY-SA-4.0")
                    for field in ("sha256", "bytes", "credit", "id"):
                        self.assertEqual(witness[field], r[field])
                    self.assertEqual(witness["uniqueWordPositions"], STRATA * BLOCK)
                    self.assertEqual(witness["encodedWindows"], STRATA * WINDOWS)
                    self.assertGreaterEqual(witness["totalWords"], STRATA * BLOCK)

    def test_fresh_receipt_frozen_and_counted(self):
        raw = read("development")
        d = json.loads(raw)
        q = json.loads(read("qualification"))
        self.assertEqual(q["developmentReceiptSha256"], hashlib.sha256(raw).hexdigest())
        self.assertEqual(q["selected"], frozen(raw)[0])
        self.assertEqual(q["modelSha256"], d["modelSha256"])
        self.assertFalse(q["readerPromotion"])
        self.assertFalse(q["qualificationGate"])
        self.assertEqual(q["qualificationGate"],
                         q["developmentQualified"] and qualified(q["summary"]))
        a = q["audits"]["denseQualification"]
        self.assertEqual((a["manifestSha256"], a["unitsSha256"]), PINS["qualification"])
        self.assertEqual((a["uniqueVectors"], a["truncatedVectors"]), (144, 0))
        identities = q["identityCases"]
        self.assertEqual(set(identities),
                         {f"fresh/{a}/{b}" for a in PANELS["qualification"]
                          for b in PANELS["qualification"]})
        for name, row in identities.items():
            _, a, b = name.split("/")
            self.assertEqual(row["sameWork"], a == b)
        summary = q["summary"]
        for field, predicate in (
            ("sameWorkCases", lambda r: r["sameWork"]),
            ("differentWorkCases", lambda r: not r["sameWork"]),
            ("sameWorkAccepted", lambda r: r["sameWork"] and r["passed"]),
            ("differentWorkAccepted", lambda r: not r["sameWork"] and r["passed"]),
            ("priorSameWorkAccepted", lambda r: r["sameWork"] and r["priorPassed"]),
            ("priorDifferentWorkAccepted", lambda r: not r["sameWork"] and r["priorPassed"]),
            ("lostPriorGenuine", lambda r: r["sameWork"] and r["priorPassed"] and not r["passed"]),
            ("newFalseWork", lambda r: not r["sameWork"] and r["passed"] and not r["priorPassed"]),
        ):
            self.assertEqual(summary[field], sum(map(predicate, identities.values())))
        self.assertEqual(tuple(summary[f] for f in FIELDS),
                         (2, 0, 0, 0, 4, 3, 12, 4, 3, 3, 0, 1))
        self.assertEqual([name for name,r in identities.items()
                          if not r["sameWork"] and r["rescued"]],
                         ["fresh/alcorpus-avic-an/alcorpus-avic-met"])
        self.assertEqual(len(q["structuralCases"]), 14)
        self.assertTrue(all(r["passed"] == r["priorPassed"]
                            for r in q["structuralCases"].values()))
        for file in BENCH.glob("centered-comparability-*.json"):
            self.assertLess(file.stat().st_size, 512 * 1024)


if __name__ == "__main__":
    unittest.main()
