"""No-network result binding and count checks for full-window diagnostics."""
import hashlib
import json
from pathlib import Path
import unittest

ROOT=Path(__file__).resolve().parents[1]/"docs"/"benchmarks"


def read(name):
    raw=(ROOT/(name+".json")).read_bytes()
    return json.loads(raw),hashlib.sha256(raw).hexdigest()


class WindowSupportReceiptsTest(unittest.TestCase):
    def test_development(self):
        d,_=read("window-support-development")
        self.assertEqual(d["audit"]["vectors"],1265)
        self.assertEqual(d["audit"]["truncated"],0)
        self.assertEqual(d["gridSize"],8640)
        self.assertEqual(d["eligiblePolicies"],590)
        self.assertEqual(len(d["result"]["cases"]),62)
        self.assertEqual(tuple(d["baseline"][k] for k in ("gold","correct","wrong","negativeWrong")),(650,472,53,21))
        self.assertEqual(tuple(d["result"][k] for k in ("gold","correct","wrong","negativeWrong")),(650,516,26,5))
        self.assertTrue(d["result"]["safe"])
        self.assertFalse(d["qualified"])
        self.assertFalse(d["readerPromotion"])
        for r in d["result"]["cases"]:
            if r["scenario"]=="cross-work":
                self.assertEqual(r["selected"]["wrong"],0)
                self.assertEqual(r["selected"]["gold"],0)

    def test_independent_sentence_rows_keep_frozen_guard(self):
        dev,sha=read("window-support-development")
        d,_=read("window-support-sentences")
        self.assertEqual(d["developmentReceiptSha256"],sha)
        self.assertEqual(d["selected"],dev["selected"])
        self.assertEqual(d["audit"]["vectors"],111)
        self.assertEqual(d["audit"]["truncated"],0)
        self.assertEqual(len(d["result"]["cases"]),20)
        self.assertEqual(tuple(d["baseline"][k] for k in ("gold","correct","wrong","negativeWrong")),(246,182,27,6))
        self.assertEqual(tuple(d["result"][k] for k in ("gold","correct","wrong","negativeWrong")),(246,183,24,3))
        self.assertTrue(d["qualified"])
        self.assertFalse(d["readerPromotion"])
        for p in d["panels"]:
            prior=next(x for x in dev["panels"] if x["inputs"][0]["sha256"]==p["inputs"][0]["sha256"])
            self.assertFalse(set(prior["selectedRefs"])&set(p["selectedRefs"]))

    def test_historical_transfer_fails_strict_gate(self):
        dev,sha=read("window-support-development")
        d,_=read("window-support-qualification")
        self.assertEqual(d["developmentReceiptSha256"],sha)
        self.assertEqual(d["selected"],dev["selected"])
        self.assertEqual(d["audit"]["vectors"],963)
        self.assertEqual(d["audit"]["truncated"],0)
        self.assertEqual(len(d["result"]["cases"]),32)
        self.assertEqual(tuple(d["baseline"][k] for k in ("gold","correct","wrong","negativeWrong")),(183,136,20,9))
        self.assertEqual(tuple(d["result"][k] for k in ("gold","correct","wrong","negativeWrong")),(183,156,11,4))
        self.assertFalse(d["qualified"])
        self.assertFalse(d["readerPromotion"])
        self.assertFalse(d["result"]["safe"])
        bad=[(r["panel"],r["scenario"]) for r in d["result"]["cases"] if
             r["delta"]["correct"]<0 or any(r["delta"][k]>0 for k in ("wrong","absentSource","absentTarget"))]
        self.assertEqual(bad,[("APr","mixed"),("APr-vs-DA","cross-work")])
        self.assertFalse({x["id"] for x in dev["panels"]}&{x["id"] for x in d["panels"]})
        a,b=[next(x for x in d["panels"] if x["id"]==id) for id in ("APr","APr-deu")]
        self.assertEqual(a["inputs"][0]["sha256"],b["inputs"][0]["sha256"])
        self.assertEqual(a["selectedRefs"],b["selectedRefs"])

    def test_frozen_raw_split_policy_transfers_but_hybrid_fails(self):
        dev,sha=read("window-splits-development")
        d,_=read("window-splits-qualification")
        _,length=read("alcorpus-length-development")
        self.assertEqual(d["developmentReceiptSha256"],sha)
        self.assertEqual(d["lengthReceiptSha256"],length)
        self.assertEqual(d["selected"],dev["selected"])
        self.assertEqual(d["audit"]["vectors"],963)
        self.assertEqual(len(d["cases"]),44)
        self.assertEqual(tuple(d["summary"]["baseline"][k] for k in ("gold","correct","false","splitCorrectEdges")),(315,160,26,39))
        self.assertEqual(tuple(d["summary"]["raw"][k] for k in ("gold","correct","false","splitCorrectEdges")),(315,173,26,45))
        self.assertEqual(tuple(d["summary"]["hybrid"][k] for k in ("gold","correct","false","splitCorrectEdges")),(315,196,28,60))
        self.assertTrue(d["safe"]["raw"])
        self.assertTrue(d["strictGain"]["raw"])
        self.assertFalse(d["safe"]["hybrid"])
        self.assertFalse(d["hybridIncrementalSafety"])
        self.assertFalse(d["hybridQualified"])
        self.assertFalse(d["readerPromotion"])
        for r in d["cases"].values():
            self.assertGreaterEqual(r["raw"]["correct"],r["baseline"]["correct"])
            for k in ("false","absentSourceEdges","absentTargetEdges"):
                self.assertLessEqual(r["raw"][k],r["baseline"][k])
        bad=[n for n,r in d["cases"].items() if any(r["hybrid"][k]>r["raw"][k]
             for k in ("false","absentSourceEdges","absentTargetEdges"))]
        self.assertEqual(bad,["DA/targetOmissions","DA/sourceOmissions"])

    def test_split_development(self):
        d,_=read("window-splits-development")
        _,sha=read("alcorpus-length-development")
        self.assertEqual(d["lengthReceiptSha256"],sha)
        self.assertEqual(d["gridSize"],36)
        self.assertEqual(d["eligiblePolicies"],33)
        self.assertEqual(tuple(d["summary"]["baseline"][k] for k in ("gold","correct","false","splitCorrectEdges")),(484,291,31,83))
        self.assertEqual(tuple(d["summary"]["raw"][k] for k in ("gold","correct","false","splitCorrectEdges")),(484,298,31,90))
        self.assertEqual(tuple(d["summary"]["hybrid"][k] for k in ("gold","correct","false","splitCorrectEdges")),(484,332,31,114))
        self.assertTrue(d["safe"]["hybrid"])
        self.assertFalse(d["safe"]["centered"])
        self.assertTrue(d["hybridIncrementalSafety"])
        self.assertFalse(d["hybridQualified"])
        self.assertFalse(d["readerPromotion"])


if __name__=="__main__":
    unittest.main()
