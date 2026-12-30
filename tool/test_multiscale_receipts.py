"""Recompute both frozen policy selections; enforce disjoint panels and no promotion."""
import json
from pathlib import Path
import unittest

from benchmark_multiscale_comparability import frozen, PINS
from benchmark_work_retrieval import frozen as retrieval_frozen
from benchmark_tatoeba_retrieval import digest
from prepare_multiscale_identity import PANELS, sample

ROOT=Path(__file__).resolve().parents[1]/"docs"/"benchmarks"


class ReceiptTest(unittest.TestCase):
    def load(self,name):
        return json.loads((ROOT/name).read_bytes())

    def test_source_pins_and_panel_separation(self):
        self.assertFalse(set(PANELS["development"])&set(PANELS["qualification"]))
        for split,works in PANELS.items():
            a=self.load(f"multiscale-comparability-{split}-source-audit.json")
            self.assertEqual((a["manifestSha256"],a["unitsSha256"]),PINS[split])
            self.assertEqual(set(a["witnesses"]),set(works))
            self.assertEqual(a["licence"],"CC-BY-SA-4.0")
            self.assertEqual(a["uniqueWindows"],48*len(works))
        self.assertEqual(sample(list(range(24))),[list(range(i,i+3)) for i in range(0,24,3)])
        with self.assertRaises(ValueError):sample([1,2,3])

    def test_multiscale_replay_and_freeze(self):
        raw=(ROOT/"multiscale-comparability-development.json").read_bytes()
        selected,qualified=frozen(raw)
        self.assertFalse(qualified)
        d=json.loads(raw)
        self.assertEqual(d["safePolicies"],148)
        self.assertEqual((d["summary"]["sameWorkAccepted"],d["summary"]["sameWorkCases"]),(4,7))
        r=self.load("multiscale-comparability-replay.json")
        self.assertEqual(r["selected"],selected)
        self.assertEqual(r["developmentReceiptSha256"],digest(raw))
        self.assertEqual((r["summary"]["sameWorkAccepted"],r["summary"]["differentWorkAccepted"]),(4,0))
        self.assertEqual(r["summary"]["legacySameWorkAccepted"],2)
        for doc in (d,r):
            self.assertFalse(doc["gateQualified"])
            self.assertFalse(doc["readerPromotion"])
        bad={**d,"selected":{**selected,"minimumFineGroups":4}}
        with self.assertRaises(ValueError):frozen(json.dumps(bad).encode())

    def test_new_qualification_no_additional_false_and_no_promotion(self):
        for prefix,kind in (("multiscale-comparability","veto"),("catalogue-retrieval","retrieval")):
            raw=(ROOT/f"{prefix}-development.json").read_bytes()
            q=self.load(f"{prefix}-qualification.json")
            self.assertEqual(q["developmentReceiptSha256"],digest(raw))
            self.assertEqual(q["selected"],json.loads(raw)["selected"])
            self.assertEqual(q["audits"]["qualification"]["uniqueVectors"],240)
            self.assertFalse(q["gateQualified"])
            self.assertFalse(q["readerPromotion"])
            s=q["summary"]
            if kind=="veto":
                self.assertEqual((s["legacySameWorkAccepted"],s["sameWorkAccepted"],s["sameWorkCases"]),(2,3,5))
                self.assertEqual((s["legacyDifferentWorkAccepted"],s["differentWorkAccepted"],s["differentWorkCases"]),(1,1,20))
            else:
                self.assertEqual((s["intactCorrect"],s["intactGold"],s["false"]),(2,5,7))

    def test_relative_retrieval_not_promoted(self):
        raw=(ROOT/"catalogue-retrieval-development.json").read_bytes()
        selected,qualified=retrieval_frozen(raw)
        self.assertFalse(qualified)
        d=json.loads(raw)
        self.assertEqual((d["summary"]["intactCorrect"],d["summary"]["intactGold"],d["summary"]["false"]),(6,7,0))
        r=self.load("catalogue-retrieval-replay.json")
        self.assertEqual(r["selected"],selected)
        self.assertEqual(r["developmentReceiptSha256"],digest(raw))
        self.assertEqual(r["summary"]["false"],7)
        self.assertFalse(r["gateQualified"])
        self.assertFalse(r["readerPromotion"])


if __name__=="__main__":unittest.main()
