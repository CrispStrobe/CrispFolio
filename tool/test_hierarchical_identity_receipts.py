"""Receipt, candidate-census and omission-protocol tests."""
import copy
import json
from pathlib import Path
import unittest
import numpy as np

from benchmark_hierarchical_identity import (
    FIELDS, MODEL, PINS, RULE, PANELS, policies, select, frozen, roster,
    summarize, safe, qualified,
)
from prepare_hierarchical_identity import STRATA, BLOCK, WIDTH, STRIDE, WINDOWS

ROOT=Path(__file__).resolve().parents[1]
BENCH=ROOT/"docs"/"benchmarks"


class HierarchicalReceipts(unittest.TestCase):
    def test_grid_census_and_stable_selection(self):
        ps=policies()
        self.assertEqual(len(ps),2400)
        self.assertEqual(len({json.dumps(p,sort_keys=True) for p in ps}),len(ps))
        unsafe=dict.fromkeys(FIELDS,0);unsafe["wrong"]=1;unsafe["fullCorrect"]=4
        low=dict.fromkeys(FIELDS,0);low["fullCorrect"]=1
        high=dict.fromkeys(FIELDS,0);high["fullCorrect"]=2;high["partialCorrect"]=3
        self.assertEqual(select([unsafe,low,high,high]),((2,high),3))
        self.assertFalse(safe(unsafe));self.assertFalse(qualified(high))
        self.assertTrue(qualified(dict(high,fullCorrect=4)))

    def test_omissions_recomputed_not_cached(self):
        # Check both omission directions; a true remaining match may survive.
        scores=np.array([[.9,.1,.6],[.1,.9,.1],[.6,.1,.9]])
        votes=np.rint(scores*24).astype(int)
        p=dict(minimumGroups=2,minimumFraction=.2,workMargin=.01)
        full,omis=roster(scores,votes,p)
        self.assertEqual(full,{(0,0),(1,1),(2,2)})
        self.assertEqual(len(omis),6)
        # One-sided omission, no bad match since true counterpart still
        # outranks the orphan in the other direction.
        self.assertEqual(omis["target",0],{(1,1),(2,2)})
        self.assertEqual(omis["source",0],{(1,1),(2,2)})
        ref={"full":(full,omis)}
        self.assertEqual(summarize(ref,ref)["omittedCorrect"],12)
        dis=dict(omis);dis["target",0]={(0,2)}
        s=summarize({"full":(full,dis)},ref)
        self.assertEqual((s["omittedWrong"],s["omittedAbsentAccepted"],
                          s["omittedLostPriorCorrect"]),(1,1,2))
        self.assertFalse(safe(s))
        # An alternative candidate can become reciprocal only AFTER
        # deleting a work. A cached full-roster ranking would miss it.
        scores=np.array([[.9,.8,.1],[.1,.7,.1],[.1,.1,.9]])
        votes=np.rint(scores*24).astype(int)
        f,o=roster(scores,votes,p)
        self.assertNotIn((0,1),f)
        self.assertIn((0,1),o["target",0])
        self.assertGreater(summarize({"full":(f,o)},{"full":(f,o)})["omittedWrong"],0)

    def test_source_pins(self):
        files={s:BENCH/f"hierarchical-identity-{s}-source-audit.json" for s in PANELS}
        registry=json.loads((ROOT/"tool"/"alcorpus_works.json").read_bytes())
        records={r["id"]:r for r in registry["works"]}
        for split,path in files.items():
            a=json.loads(path.read_bytes())
            self.assertEqual((a["manifestSha256"],a["unitsSha256"]),PINS[split])
            self.assertEqual(a["revision"],registry["revision"])
            self.assertEqual(a["licence"],"CC-BY-SA-4.0")
            self.assertEqual(a["uniqueWindows"],576)
            self.assertEqual(tuple(a["witnesses"]),PANELS[split])
            self.assertEqual((a["strata"],a["windowWords"],a["strideWords"],
                              a["windowsPerStratum"]),(STRATA,WIDTH,STRIDE,WINDOWS))
            for work,pair in a["witnesses"].items():
                for lang,x in pair.items():
                    r=records[work+"."+lang]
                    self.assertEqual(r["licence"],"CC-BY-SA-4.0")
                    for k in ("id","sha256","bytes","credit","author"):
                        self.assertEqual(x[k],r[k])
                    self.assertEqual(x["coveredWordPositions"],STRATA*BLOCK)
                    self.assertEqual(x["encodedWindows"],STRATA*WINDOWS)

    def test_frozen_real_receipts(self):
        from hashlib import sha256
        raw=(BENCH/"hierarchical-identity-development.json").read_bytes()
        d=json.loads(raw)
        q=json.loads((BENCH/"hierarchical-identity-qualification.json").read_bytes())
        self.assertEqual(frozen(raw),(d["selected"],d["developmentQualified"]))
        self.assertEqual(q["developmentReceiptSha256"],sha256(raw).hexdigest())
        self.assertEqual(q["selected"],d["selected"])
        self.assertEqual(q["modelSha256"],MODEL)
        self.assertEqual((q["audit"]["manifestSha256"],q["audit"]["unitsSha256"]),
                         PINS["qualification"])
        for x in (d,q):
            self.assertFalse(x["readerPromotion"])
            self.assertEqual(x["audit"]["uniqueVectors"],576)
            self.assertEqual(x["audit"]["truncatedVectors"],0)
            self.assertEqual(x["qualificationGate"],bool(x["developmentQualified"] and
                x["summary"] and qualified(x["summary"])))
        for key,value in (("summary",{}),("readerPromotion",True),
                          ("selected",{}),("gridFields",[])):
            altered=copy.deepcopy(d);altered[key]=value
            with self.assertRaises(ValueError):frozen(json.dumps(altered))

    def test_streaming_replay_receipt(self):
        d=json.loads((BENCH/"hierarchical-streaming-replay.json").read_bytes())
        self.assertEqual(len(d["cases"]),56)
        self.assertEqual(d["unchangedPriorDecisions"],56)
        self.assertTrue(d["exactAnchorIdentities"])
        self.assertFalse(d["readerPromotion"])
        self.assertEqual(sum(sum(r["anchors"].values()) for r in d["cases"].values()),12784)
        self.assertEqual(sum(r["windowPairs"]>r["tileCells"] for r in d["cases"].values()),55)


if __name__=="__main__":
    unittest.main()
