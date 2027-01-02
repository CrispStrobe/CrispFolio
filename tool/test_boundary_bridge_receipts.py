"""Audit the freeze, actual cross references, failures, and normalization safety."""
import hashlib
import json
from pathlib import Path
import unittest

ROOT=Path(__file__).parent.parent/"docs/benchmarks"


def read(s):return json.loads((ROOT/("boundary-bridge-"+s+".json")).read_text())


def safety(rows,candidate,baseline):
    return all(r[candidate][k]<=r[baseline][k] for r in rows.values()
               for k in ("false","absentSourceEdges","absentTargetEdges"))


class BoundaryBridgeReceipts(unittest.TestCase):
    def test_initial_failed_grid_is_retained_and_refinement_is_frozen(self):
        initial,dev,qual=map(read,("initial-development","development","qualification"))
        self.assertEqual(initial["eligiblePolicies"],0)
        self.assertIsNone(initial["selected"])
        self.assertEqual(initial["gridSize"],324)
        self.assertEqual(dev["gridSize"],972)
        self.assertEqual(dev["eligiblePolicies"],668)
        self.assertEqual(dev["plantBoundaryBefore"],1)
        self.assertEqual(dev["plantBoundaryAfter"],3)
        self.assertEqual(dev["selectedSummary"]["correct"]-dev["previous"]["correct"],34)
        self.assertTrue(dev["selected"]["closedGapOnly"])
        self.assertEqual(qual["selected"],dev["selected"])
        self.assertEqual(qual["developmentReceiptSha256"],hashlib.sha256((ROOT/"boundary-bridge-development.json").read_bytes()).hexdigest())
        self.assertFalse(qual["strictRecallGain"])
        for r in (initial,dev,qual):
            self.assertFalse(r["readerPromotion"])
            self.assertEqual(r["safetyPassed"],safety(r["scenarios"],"selected","previous"))
            self.assertEqual(r["reciprocalRelativeSafety"],safety(r["scenarios"],"selected","reciprocalBaseline"))
            self.assertEqual(r["strictRecallGain"],r["selectedSummary"]["correct"]>r["previous"]["correct"])
        self.assertFalse(dev["reciprocalRelativeSafety"]) # older experimental method adds seven wrong on harder shifts

    def test_source_pins_and_actual_cross_edges(self):
        a=read("source-audit");dev=read("development");q=read("qualification")
        for stage,r in (("dev",dev),("fresh",q)):
            v=r["audits"]["bridge-"+stage]
            self.assertEqual(v["manifestSha256"],a[stage]["manifestSha256"])
            self.assertEqual(v["unitsSha256"],a[stage]["unitsSha256"])
            self.assertEqual(v["uniqueVectors"],a[stage]["uniqueWindows"])
            self.assertEqual(v["truncatedVectors"],0)
        panels=a["fresh"]["panels"]
        names=[n for n in panels if not n.endswith("-norm")]
        self.assertEqual(len(names),5)
        for n in names:
            r=panels[n]
            self.assertEqual(r["editionLicence"],"Public Domain")
            self.assertEqual(r["referenceLicence"],"CC-BY-4.0")
            self.assertIn(r["crossEdge"],r["referenceEdges"])
            self.assertNotEqual(*r["crossEdge"])
            self.assertEqual(sum(x!=y for x,y in r["referenceEdges"]),1)
            for variant in (n,n+"-norm"):
                self.assertEqual(q["intactCrossEdges"][variant+"/intact"]["gold"],1)
                self.assertEqual(q["intactCrossEdges"][variant+"/intact"]["selected"],0)

    def test_normalization_comparison_includes_negative_controls(self):
        for r in (read("development"),read("qualification")):
            pairs={}
            for n in r["scenarios"]:
                panel,sep,case=n.partition("/")
                if panel=="cross-work" and n.endswith("-norm"):raw=n[:-5]
                elif panel.endswith("-norm"):raw=panel[:-5]+sep+case
                else:continue
                if raw in r["scenarios"]:pairs[raw]=n
            for key,metric in (("reciprocal","reciprocalBaseline"),("selected","selected")):
                safe=all(r["scenarios"][n][metric][k]<=r["scenarios"][raw][metric][k] for raw,n in pairs.items()
                         for k in ("false","absentSourceEdges","absentTargetEdges"))
                self.assertEqual(r["normalization"][key+"Safety"],safe)
            if r["mode"]=="qualification":
                self.assertEqual(len(pairs),34)
                self.assertTrue(r["normalization"]["selectedSafety"])
                self.assertEqual(r["normalization"]["rawSelected"]["false"],45)
                self.assertEqual(r["normalization"]["normalizedSelected"]["false"],24)
                self.assertEqual(r["normalization"]["normalizedSelected"]["correct"],84)
            else:self.assertFalse(r["normalization"]["selectedSafety"])


if __name__=="__main__":unittest.main()
