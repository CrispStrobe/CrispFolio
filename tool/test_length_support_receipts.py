"""Audit protocol, source provenance and relative safety claims."""
import hashlib
import json
from pathlib import Path
import tempfile
import unittest
from prepare_avicenna_generation import read, SHA, REFS

ROOT=Path(__file__).resolve().parents[1]/"docs"/"benchmarks"


def read_receipt(name):
    raw=(ROOT/(name+".json")).read_bytes()
    return raw,json.loads(raw)


class LengthReceiptsTests(unittest.TestCase):
    def test_source_pins(self):
        _,a=read_receipt("avic-generation-source-audit")
        self.assertEqual(a["witnessSha256"],SHA)
        self.assertEqual(a["referenceIds"],REFS)
        self.assertEqual(a["fullHeadingCensus"],15)
        self.assertEqual(a["uniqueWindows"],546)
        self.assertEqual(a["licence"],"CC-BY-SA-4.0")
        _,c=read_receipt("alcorpus-heading-candidates")
        self.assertEqual(len(c["works"]),6)
        for v in c["works"].values():
            self.assertEqual(v["status"],"not yet independent gold")
            self.assertEqual(set(v["witnesses"]),{"ar","la"})

    def test_unverified_source_is_rejected(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)/"fake.xml";p.write_text("<fake/>")
            with self.assertRaises(ValueError):read(p,"ar")

    def test_frozen_development_and_confirmation(self):
        raw,d=read_receipt("alcorpus-length-development")
        _,q=read_receipt("alcorpus-length-qualification")
        self.assertEqual(q["developmentReceiptSha256"],hashlib.sha256(raw).hexdigest())
        self.assertEqual(q["selected"],d["selected"])
        self.assertFalse(d["readerPromotion"])
        self.assertFalse(q["readerPromotion"])
        self.assertEqual(d["gridSize"],3888)
        _,a=read_receipt("avic-generation-source-audit")
        self.assertEqual(q["audits"]["avic-generation"]["manifestSha256"],a["manifestSha256"])
        self.assertEqual(q["audits"]["avic-generation"]["unitsSha256"],a["unitsSha256"])
        self.assertEqual(q["audits"]["avic-generation"]["truncatedVectors"],0)
        for r in (d,q):
            safe=all(v["selected"][k]<=v["baseline"][k] for v in r["scenarios"].values()
                     for k in ("false","absentSourceEdges","absentTargetEdges"))
            gain=r["selectedSummary"]["correct"]>r["baseline"]["correct"]
            self.assertEqual(r["safetyPassed"],safe)
            self.assertEqual(r["strictRecallGain"],gain)
            self.assertEqual(r["qualifies"],r["mode"]=="qualification" and safe and gain)
        self.assertTrue(d["safetyPassed"])
        for n,r in d["scenarios"].items():
            if "disjoint" in n.lower() or n.startswith("cross-work/"):
                self.assertEqual(r["baseline"]["gold"],0)
                self.assertEqual(r["selected"]["gold"],0)
        for n,s in (("chapter-confirmation","alcorpus-split-overlap-chapter-confirmation"),
                    ("meteorology-confirmation","alcorpus-split-overlap-meteorology-confirmation")):
            _,old=read_receipt(s)
            self.assertEqual(d["audits"][n]["vectorSha256"],old["audits"][n]["vectorSha256"])
        _,old=read_receipt("causis-receipt")
        self.assertEqual(d["audits"]["causis-replay"]["vectorSha256"],old["vectorSha256"])


if __name__=="__main__":unittest.main()
