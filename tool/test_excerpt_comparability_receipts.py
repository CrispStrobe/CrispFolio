"""Frozen provenance and no-promotion assertions for the historical veto."""
import hashlib
import json
from pathlib import Path
import unittest

from benchmark_excerpt_comparability import validate_frozen

ROOT=Path(__file__).resolve().parents[1]/"docs"/"benchmarks"


class ExcerptReceiptTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        raw=(ROOT/"excerpt-comparability-development.json").read_bytes()
        cls.dev=json.loads(raw)
        cls.digest=hashlib.sha256(raw).hexdigest()
        cls.latin=json.loads((ROOT/"excerpt-comparability-latin-qualification.json").read_bytes())
        cls.full=json.loads((ROOT/"excerpt-comparability-qualification.json").read_bytes())
        cls.audit=json.loads((ROOT/"excerpt-comparability-source-audit.json").read_bytes())

    def test_frozen_selection_and_replay_provenance(self):
        self.assertEqual(validate_frozen(self.dev),self.latin["selected"])
        self.assertEqual(self.dev["eligibleGates"],10)
        self.assertEqual(self.latin["developmentReceiptSha256"],self.digest)
        self.assertEqual(self.latin["audits"]["qualification"]["manifestSha256"],self.audit["manifestSha256"])
        self.assertEqual(self.latin["audits"]["qualification"]["unitsSha256"],self.audit["unitsSha256"])
        self.assertEqual(self.latin["audits"]["qualification"]["uniqueVectors"],142)
        self.assertEqual(self.audit["uniqueWindows"],526)
        altered=dict(self.dev,selected={**self.dev["selected"],"minimumAnchors":1})
        with self.assertRaises(ValueError):
            validate_frozen(altered)

    def test_latin_gain_safety_and_case_totals(self):
        s=self.latin["summary"]
        self.assertEqual((s["baseline"]["gold"],s["baseline"]["correct"],s["baseline"]["false"]),(129,119,11))
        e=self.latin["extensionSummary"]
        self.assertEqual((e["correct"],e["false"]),(127,1))
        self.assertTrue(self.latin["structuralGateQualified"])
        self.assertTrue(self.latin["extensionRelativeSafety"])
        self.assertTrue(self.latin["extensionStrictRecallGain"])
        self.assertFalse(self.latin["gateQualified"])  # prefix cannot attest Arabic identity
        self.assertFalse(self.latin["readerPromotion"])
        for row in self.latin["scenarios"].values():
            b,v,e=row["baseline"],row["veto"],row["extension"]
            self.assertEqual(b["correct"],v["correct"])
            self.assertEqual(b["gold"],e["gold"])
            for k in ("false","absentSourceEdges","absentTargetEdges"):
                self.assertLessEqual(e[k],b[k])
            if not b["gold"]:
                self.assertFalse(row["gate"]["passed"])
                self.assertEqual(e["false"],0)

    def test_full_work_identity_failure_is_not_promoted(self):
        full=self.full
        self.assertEqual(full["selected"],self.latin["selected"])
        self.assertEqual(full["developmentReceiptSha256"],self.digest)
        self.assertEqual(full["scenarios"],self.latin["scenarios"])
        self.assertEqual(full["extensionSummary"],self.latin["extensionSummary"])
        audit=full["audits"]["qualification"]
        self.assertEqual(audit["manifestSha256"],self.audit["manifestSha256"])
        self.assertEqual(audit["unitsSha256"],self.audit["unitsSha256"])
        self.assertEqual((audit["uniqueVectors"],audit["truncatedVectors"]),(526,0))
        s=full["summary"]
        self.assertEqual((s["sameWorkAccepted"],s["sameWorkCases"]),(2,4))
        self.assertEqual((s["differentWorkAccepted"],s["differentWorkCases"]),(0,12))
        self.assertTrue(full["structuralGateQualified"])
        self.assertFalse(full["workIdentityGateQualified"])
        self.assertFalse(full["gateQualified"])
        self.assertFalse(full["readerPromotion"])


if __name__=="__main__":unittest.main()
