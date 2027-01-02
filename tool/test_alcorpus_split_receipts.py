"""Cross-check frozen metadata and explicit failed historical transfer."""
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from prepare_alcorpus_paragraph_splits import extract,WORKS

ROOT=Path(__file__).resolve().parents[1]/"docs"/"benchmarks"


def read(s):
    raw=(ROOT/f"alcorpus-split-{s}.json").read_bytes()
    return raw,json.loads(raw)


class SplitReceipts(unittest.TestCase):
    def test_pins_and_counts(self):
        for split,n,w in (("development",48,237),("qualification",48,130),
                          ("chapter-confirmation",7,411),("meteorology-confirmation",12,457)):
            _,a=read(split+"-source-audit")
            work,ar,la=WORKS[split]
            self.assertEqual((a["work"],a["witnessSha256"]),(work,{"ar":ar,"la":la}))
            self.assertEqual((len(a["referenceIds"]),a["uniqueWindows"]),(n,w))
            self.assertEqual(a["licence"],"CC-BY-SA-4.0")
            self.assertEqual(set(a["editionCredits"]),{"ar","la"})

    def test_first_stage_failure_is_preserved(self):
        raw,d=read("development");_,q=read("qualification");_,replay=read("causis-replay")
        for r in (q,replay):
            self.assertEqual(r["developmentReceiptSha256"],hashlib.sha256(raw).hexdigest())
            self.assertEqual(r["selected"],d["selected"])
            self.assertFalse(r["qualifies"])
        self.assertEqual((q["baseline"]["correct"],q["selectedSummary"]["correct"]),(226,246))
        self.assertEqual((q["baseline"]["false"],q["selectedSummary"]["false"]),(34,35))
        self.assertFalse(q["safetyPassed"])
        self.assertEqual(replay["selectedSummary"]["splitCorrectEdges"],0)

    def test_gate_frozen_and_untouched_confirmation(self):
        raw,d=read("overlap-development")
        self.assertTrue(d["safetyPassed"])
        self.assertEqual((d["baseline"]["correct"],d["selectedSummary"]["correct"]),(334,355))
        for s in ("chapter-confirmation","meteorology-confirmation"):
            _,r=read("overlap-"+s)
            self.assertEqual(r["gateReceiptSha256"],hashlib.sha256(raw).hexdigest())
            self.assertEqual(r["selectedGate"],d["selectedGate"])
            self.assertEqual(r["baseline"],r["selectedSummary"])
            self.assertTrue(r["safetyPassed"])
            self.assertFalse(r["qualifies"])
            self.assertFalse(r["readerPromotion"])
            self.assertTrue(all(not v["overlapEvidence"]["gatePassed"] for v in r["scenarios"].values()))
            _,audit=read(s+"-source-audit")
            self.assertEqual(r["audits"][s]["manifestSha256"],audit["manifestSha256"])
            self.assertEqual(r["audits"][s]["truncatedVectors"],0)

    def test_unverified_source_is_rejected(self):
        with tempfile.TemporaryDirectory() as root:
            p=Path(root)/"fake.xml";p.write_text("<fake/>")
            with self.assertRaises(ValueError):
                extract(p,"0"*64,"alcorpus-nico-plan","ar")


if __name__=="__main__":
    unittest.main()
