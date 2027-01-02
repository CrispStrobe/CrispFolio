import hashlib
import json
from pathlib import Path
import unittest

ROOT=Path(__file__).resolve().parents[1]/"docs"/"benchmarks"


def read(name):
    raw=(ROOT/f"tatoeba-{name}.json").read_bytes()
    return raw,json.loads(raw)


class TatoebaReceiptsTest(unittest.TestCase):
    def test_frozen_protocols(self):
        configs=[("development-receipt","qualification-receipt",360),
                 ("development-assignment","qualification-assignment",576),
                 ("development-extension","qualification-extension",72),
                 ("consensus-development","consensus-confirmation",270),
                 ("fusion-development","fusion-confirmation",175)]
        for d,q,n in configs:
            with self.subTest(d=d):
                raw,dev=read(d);_,qual=read(q)
                self.assertEqual(dev["gridSize"],n)
                self.assertEqual(qual["developmentReceiptSha256"],hashlib.sha256(raw).hexdigest())
                self.assertEqual(qual["selected"],dev["selected"])
                self.assertEqual(qual["rule"],dev["rule"])
                self.assertFalse(qual["qualifies"])
                self.assertEqual(qual["truncatedVectors"],0)

    def test_disjoint_samples_and_metrics(self):
        _,d=read("development-receipt");_,q=read("qualification-receipt");_,c=read("consensus-confirmation")
        for lang in ("lat","ara"):
            sets=[set(r["sampleIds"][lang]) for r in (d,q,c)]
            self.assertEqual(list(map(len,sets)),[48,96,64])
            self.assertEqual(len(set.union(*sets)),208)
        self.assertEqual([r["uniqueVectors"] for r in (d,q,c)],[192,384,256])
        self.assertEqual(q["baseline"]["correct"],507)
        self.assertFalse(q["safetyPassed"])
        _,a=read("qualification-assignment");self.assertTrue(a["safetyPassed"])
        self.assertEqual((a["selectedSummary"]["correct"],a["selectedSummary"]["false"]),(442,52))
        _,e=read("qualification-extension");self.assertFalse(e["safetyPassed"])
        self.assertEqual((e["selectedSummary"]["correct"],e["selectedSummary"]["false"]),(510,109))
        self.assertEqual((c["selectedSummary"]["correct"],c["selectedSummary"]["false"]),(351,70))
        self.assertFalse(c["safetyPassed"])
        for name,row in c["scenarios"].items():
            if name.startswith("lat/"):
                self.assertLessEqual(row["selected"]["false"],row["baseline"]["false"])
                self.assertLessEqual(row["selected"]["absentSourceEdges"],row["baseline"]["absentSourceEdges"])
                self.assertLessEqual(row["selected"]["absentTargetEdges"],row["baseline"]["absentTargetEdges"])

    def test_two_encoder_frozen_relative_gain(self):
        raw,d=read("encoder-development");_,q=read("encoder-qualification")
        self.assertEqual(q["developmentReceiptSha256"],hashlib.sha256(raw).hexdigest())
        self.assertEqual(d["selected"],q["selected"])
        self.assertTrue(q["qualifies"])
        self.assertFalse(q["readerPromotion"])
        self.assertEqual((q["baseline"]["correct"],q["selectedSummary"]["correct"]),(263,267))
        self.assertEqual((q["baseline"]["false"],q["selectedSummary"]["false"]),(50,50))
        for lang in ("lat","ara"):
            ids=set(q["sampleIds"][lang])
            self.assertEqual(len(ids),48)
            for prior in ("development-receipt","qualification-receipt","consensus-confirmation"):
                self.assertFalse(ids.intersection(read(prior)[1]["sampleIds"][lang]))
        for row in q["scenarios"].values():
            for field in ("false","absentSourceEdges","absentTargetEdges"):
                self.assertLessEqual(row["selected"][field],row["baseline"][field])

    def test_dart_and_historical_receipts(self):
        _,r=read("dart-csls")
        self.assertEqual(sum(r["denseEquivalenceCases"].values()),144)
        self.assertTrue(r["tiesAndBudgetAndNonfinite"])
        self.assertEqual(r["scale"]["scoreCalls"],12582912)
        a=json.loads((ROOT/"causis-source-audit.json").read_bytes())
        h=json.loads((ROOT/"causis-receipt.json").read_bytes())
        self.assertEqual(a["manifestSha256"],h["manifestSha256"])
        self.assertEqual(a["chaptersSha256"],h["chaptersSha256"])
        self.assertEqual((a["chapterCounts"],a["goldEdges"]),({"ar":31,"la":32},32))
        self.assertEqual(h["uniqueVectors"],436)
        self.assertFalse(h["qualifies"])
        for method,correct in (("reciprocal",24),("path",20),("filteredPath",1)):
            self.assertEqual(h["cases"]["intact"][method]["correct"],correct)
            self.assertEqual(h["cases"]["intact"][method]["chapter4Targets"],[])

    def test_tiling_equivalence(self):
        _,r=read("streaming-receipt")
        self.assertEqual(len(r["realScenarios"]),12)
        self.assertEqual(sum(map(len,r["realScenarios"].values())),36)
        self.assertTrue(all(c["edgeSetsIdentical"] for rows in r["realScenarios"].values() for c in rows))
        s=r["syntheticScale"]
        self.assertEqual(s["equalEdges"],1425)
        self.assertEqual(s["denseMatrixBytes"]//s["maximumSingleScoreTileBytes"],384)
        self.assertTrue(s["edgeSetsIdentical"])


if __name__=="__main__":
    unittest.main()
