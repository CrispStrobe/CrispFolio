"""Reproducibility, reference census, and honest per-scenario safety checks."""
import hashlib
import json
from pathlib import Path
import unittest

ROOT=Path(__file__).parent.parent/"docs/benchmarks"


def read(name):return json.loads((ROOT/(name+".json")).read_text())


class BracketReceiptTests(unittest.TestCase):
    def test_pinned_natural_references(self):
        a=read("alcorpus-bracket-source-audit")
        self.assertIn(["II.7","II.6"],a["plants-ii"]["referenceEdges"])
        self.assertEqual(len(a["plants-ii"]["referenceEdges"]),11)
        self.assertEqual(a["plants-ii"]["unknownReferenceIds"]["ar"],["194","196"])
        self.assertIn(["1","prologue"],a["alcabitius-boundary"]["referenceEdges"])
        self.assertEqual(len(a["alcabitius-boundary"]["referenceEdges"]),6)
        for n in ("zahel-elections","albat-stars"):
            self.assertFalse(a[n]["natural"])
            self.assertEqual(a[n]["excerptRule"],"First 128 reading words per chapter")
        b=read("bible-bracket-source-audit")
        self.assertEqual(set(b),{"bible-job16","bible-num20","bible-amos6"})
        for r in b.values():
            self.assertEqual(r["referenceLicence"],"CC-BY-4.0")
            self.assertEqual(r["editionLicence"],"Public Domain")
            ar,la=r["naturalSplit"]
            self.assertEqual([x[1] for x in r["referenceEdges"] if x[0]==ar],la)
            self.assertEqual(r["windowWidthWords"],8)

    def test_frozen_policy_and_safety(self):
        dev=read("alcorpus-bracket-development")
        q=read("alcorpus-bracket-qualification")
        self.assertEqual(q["developmentReceiptSha256"],hashlib.sha256((ROOT/"alcorpus-bracket-development.json").read_bytes()).hexdigest())
        self.assertEqual(dev["selected"],q["selected"])
        self.assertEqual(dev["previous"],q["previous"])
        self.assertEqual(dev["gridSize"],729)
        self.assertTrue(dev["safetyPassed"])
        iv=dev["scenarios"]["causis-replay/intact"]
        self.assertEqual((iv["previous"]["chapterIVEdges"],iv["selected"]["chapterIVEdges"]),(0,2))
        self.assertEqual(iv["selected"]["false"],0)
        source={**read("alcorpus-bracket-source-audit"),**read("bible-bracket-source-audit")}
        self.assertEqual(set(source),set(q["audits"]))
        for name,a in q["audits"].items():
            for k in ("manifestSha256","unitsSha256"):self.assertEqual(a[k],source[name][k])
            self.assertEqual(a["uniqueVectors"],source[name]["uniqueWindows"])
            self.assertEqual(a["truncatedVectors"],0)
        for r in (dev,q):
            self.assertFalse(r["readerPromotion"])
            for name,a in r["scenarios"].items():
                for variant in ("selected","previous","bracketOnly"):
                    self.assertGreaterEqual(a[variant]["correct"],a["reciprocalBaseline"]["correct"])
                if "disjoint" in name.lower() or name.startswith("cross-work/"):
                    # Natural membership can cross a midpoint. Only
                    # namespaced cross-work cases assert total disjointness.
                    if name.startswith("cross-work/"):self.assertEqual(a["selected"]["gold"],0)
            def safe(candidate,base):return all(v[candidate][k]<=v[base][k] for v in r["scenarios"].values() for k in ("false","absentSourceEdges","absentTargetEdges"))
            self.assertEqual(r["safetyPassed"],safe("selected","previous") and safe("selected","reciprocalBaseline"))
            self.assertEqual(r["bracketOnlySafety"],safe("bracketOnly","reciprocalBaseline"))
            self.assertEqual(r["strictRecallGain"],r["selectedSummary"]["correct"]>r["previousSummary"]["correct"])


if __name__=="__main__":unittest.main()
