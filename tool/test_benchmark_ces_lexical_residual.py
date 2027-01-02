import json
from hashlib import sha256
from pathlib import Path
import unittest

import numpy as np

from benchmark_ces_lexical_residual import (add_candidates, blocks, clip, evidence, evaluate, score,
                                           reciprocal, report, select, terms, train, TRAIN, DEV, FRESH)


class LexicalResidualTests(unittest.TestCase):
    def test_normalization_and_nonrepetition(self):
        self.assertEqual(terms("École école 42!"), {"ecole", "42"})
        v,n,a,b=evidence({"abc","abcd"},{"word"},{"abc":{"word":.7},"abcd":{"word":.8}})
        self.assertEqual(n,1)
        self.assertEqual(a,{"abcd"})
        self.assertEqual(b,{"word"})
        self.assertAlmostEqual(v,.8/np.sqrt(2))

    def test_full_pool_rank_and_ties(self):
        s=np.array([[.9,.7],[.7,.6]])
        c=np.full(s.shape,4)
        self.assertEqual(add_candidates({(0,0)},s,c,.1,.01,2),{(0,0)})
        s=np.array([[.9,.9],[.1,.2]])
        self.assertFalse(reciprocal(s,c,.1,.01,2))

    def test_split_requires_unused_terms(self):
        a=[{"alpha","bravo"},{"charlie","delta"}]
        b=[{"alpha","bravo","charlie","delta"}]
        s=np.array([[.8],[.8]])
        c=np.full(s.shape,2)
        self.assertEqual(blocks({(0,0)},s,c,a,b,{},.1,.01,2),{(0,0),(1,0)})
        self.assertEqual(blocks({(0,0)},s,c,[a[0],a[0]],b,{},.1,.01,2),{(0,0)})

    def test_competing_adjacent_proposals_abstain(self):
        a=[{"third","fourth"},{"alpha","bravo"},{"other","extra"}]
        b=[set.union(*a)]
        s=np.full((3,1),.8);c=np.full(s.shape,2)
        self.assertEqual(blocks({(1,0)},s,c,a,b,{},.1,.01,2),{(1,0)})

    def test_ces_clipping_and_null_not_inferred(self):
        groups=[((0,),(0,)),((1,2),(1,2)),((3,),()),((),(3,))]
        gold,unknown,null,closed=clip(groups,(4,2))
        self.assertEqual(gold,{(0,0)})
        self.assertEqual(unknown,[{1,2},{1}])
        self.assertEqual(null,[{3},set()])
        self.assertEqual(closed,{((0,),(0,))})

    def test_mixed_unknown_cross_work_is_wrong(self):
        case=dict(id="mixed",base=set(),scores=np.array([[.1,.9]]),counts=np.array([[1,4]]),
                  gold=set(),unknown=[{0},set()],null=[set(),set()],closed=set(),
                  mixed=True,targetLength=1,a=[{"alpha"}],b=[{"bravo"},{"alpha"}],table={})
        r=evaluate(case,(.1,.01,2,False))
        self.assertEqual(r["newWrong"],[(0,1)])
        self.assertEqual(r["newUnknown"],[])
        self.assertEqual(select([case]),(2.,1.,999,False))

    def test_training_excludes_exact_query_units(self):
        corpus={}
        for w in TRAIN:
            corpus[w]=([["alpha beta","shared"],["bravo delta","meme"]],[((0,),(0,)),((1,),(1,))],{})
        for w in DEV+FRESH:
            corpus[w]=([["shared"],["test"]],[((0,),(0,))],{})
        _,a=train(corpus)
        self.assertEqual(a["trainingGroups"],2)
        self.assertEqual(a["excludedExactGroups"],2)


class FullDocumentTests(unittest.TestCase):
    def test_sparse_equivalence(self):
        from confirm_ces_lexical_full import sparse_score
        a=[{"alpha","bravo"},{"charlie"},{"unmapped"}]
        b=[{"alpha","beta"},{"delta","echo"},set()]
        table={"bravo":{"beta":.6},"charlie":{"delta":.8}}
        for surface in (False,True):
            for x,y in zip(score(a,b,table,surface),sparse_score(a,b,table,surface)):
                np.testing.assert_array_equal(x,y)

    def test_parent_order_support_and_separation(self):
        from confirm_ces_lexical_full import parent_support
        parents=parent_support({(0,0),(1,1),(2,2),(3,10),(4,9),(5,8)},[5,12],12)
        self.assertEqual([p["anchors"] for p in parents],[3,1])
        self.assertEqual([p["accepted"] for p in parents],[True,False])
        self.assertEqual(parent_support({(0,0),(1,1),(2,2)},[500],500)[0]["minimum"],10)

    def test_veto_does_not_replace_baseline_or_rerank(self):
        case=dict(id="intact",base={(0,0)},scores=np.array([[.9,.1],[.1,.8]]),
                  counts=np.full((2,2),3),gold={(0,0),(1,1)},unknown=[set(),set()],
                  null=[set(),set()],closed=set(),a=[set(),set()],b=[set(),set()],
                  table={},blocked={(0,0),(1,1)})
        r=evaluate(case,(.1,.01,2,False))
        self.assertEqual(r["correct"],1)
        self.assertFalse(r["addedCorrect"])
        self.assertFalse(r["lostCorrect"])


class ReceiptTests(unittest.TestCase):
    def test_frozen_receipts(self):
        root=Path(__file__).resolve().parents[1]/"docs"/"benchmarks"
        devraw=(root/"ces-lexical-development.json").read_bytes()
        dev=json.loads(devraw)
        q=json.loads((root/"ces-lexical-qualification.json").read_bytes())
        self.assertEqual(q["developmentSha256"],sha256(devraw).hexdigest())
        self.assertEqual(dev["policy"],q["policy"])
        self.assertEqual(dev["training"],q["training"])
        self.assertEqual(dev["sources"],q["sources"])
        self.assertEqual(len(dev["cases"]),12)
        self.assertEqual(len(q["cases"]),24)
        for rec in (dev,q):
            t=rec["totals"]
            self.assertEqual(t["correct"]-t["baselineCorrect"],t["addedCorrect"]-t["lostCorrect"])
            self.assertEqual(t["wrong"]-t["baselineWrong"],t["newWrong"])
            self.assertEqual(t["safe"],not any(t[k] for k in ("newWrong","lostCorrect","newUnknown")))
            for k in ("addedCorrect","lostCorrect","newWrong","newUnknown"):
                self.assertEqual(t[k],sum(len(c[k]) for c in rec["cases"]))
            self.assertFalse(rec["readerPromotion"])
        self.assertTrue(dev["totals"]["safe"])
        self.assertEqual(q["qualified"],q["totals"]["safe"] and q["totals"]["addedCorrect"]>0)

    def test_full_confirmation_receipt(self):
        root=Path(__file__).resolve().parents[1]/"docs"/"benchmarks"
        dr=(root/"ces-lexical-development.json").read_bytes()
        qr=(root/"ces-lexical-qualification.json").read_bytes()
        r=json.loads((root/"ces-lexical-full-confirmation.json").read_bytes())
        self.assertEqual(r["developmentSha256"],sha256(dr).hexdigest())
        self.assertEqual(r["qualificationSha256"],sha256(qr).hexdigest())
        self.assertEqual(r["selected"],json.loads(dr)["policy"])
        self.assertEqual(r["training"],json.loads(dr)["training"])
        self.assertEqual(r["units"],[495,492])
        self.assertEqual(len(r["guarded"]["cases"]),6)
        for label in ("guarded","unguarded"):
            t=r[label]["totals"]
            self.assertEqual(t["newUnknown"],0)
            self.assertEqual(t["correct"]-t["baselineCorrect"],t["addedCorrect"]-t["lostCorrect"])
            self.assertEqual(t["wrong"]-t["baselineWrong"],t["newWrong"])
        self.assertLessEqual(r["guarded"]["totals"]["addedCorrect"],r["unguarded"]["totals"]["addedCorrect"])
        self.assertEqual(r["confirmed"],r["guarded"]["totals"]["safe"] and r["guarded"]["totals"]["addedCorrect"]>0)
        self.assertFalse(r["readerPromotion"])

    def test_disjoint_decoy_replay_receipt(self):
        root=Path(__file__).resolve().parents[1]/"docs"/"benchmarks"
        a=json.loads((root/"ces-lexical-full-confirmation.json").read_bytes())
        b=json.loads((root/"ces-lexical-fresh-decoys.json").read_bytes())
        self.assertEqual(a["developmentSha256"],b["developmentSha256"])
        self.assertEqual(a["qualificationSha256"],b["qualificationSha256"])
        self.assertEqual(a["selected"],b["selected"])
        self.assertEqual(a["decoyRange"],[0,96])
        self.assertEqual(b["decoyRange"],[96,192])
        self.assertTrue(b["postObservationDecoyReplay"])
        self.assertFalse(b["confirmed"])
        for c in b["duplicateAudit"]:
            if c["case"].endswith(":absent"):
                self.assertLess(c["target"],192)
        for key in ("guarded","unguarded"):
            aa=[x for x in a[key]["cases"] if x["case"].endswith(":intact")]
            bb=[x for x in b[key]["cases"] if x["case"].endswith(":intact")]
            self.assertEqual(aa,bb)

    def test_parent_decoy_receipt(self):
        root=Path(__file__).resolve().parents[1]/"docs"/"benchmarks"
        a=json.loads((root/"ces-lexical-full-confirmation.json").read_bytes())
        b=json.loads((root/"ces-lexical-parent-decoys.json").read_bytes())
        self.assertEqual(a["developmentSha256"],b["developmentSha256"])
        self.assertEqual(a["selected"],b["selected"])
        self.assertFalse(b["confirmed"])
        self.assertTrue(b["postObservationDecoyReplay"])
        self.assertEqual(len(b["parentAudit"]),6)
        for c in b["parentAudit"]:
            for parent in c["parents"]:
                self.assertEqual(parent["accepted"],parent["anchors"]>=parent["minimum"])
        for c,d in zip(b["guarded"]["cases"],b["parentGuarded"]["cases"]):
            self.assertEqual(c["case"],d["case"])
            self.assertEqual(c["baselineCorrect"],d["baselineCorrect"])
            self.assertEqual(c["baselineWrong"],d["baselineWrong"])
            self.assertFalse(d["lostCorrect"])
            self.assertLessEqual(set(map(tuple,d["newWrong"])),set(map(tuple,c["newWrong"])))
            self.assertLessEqual(set(map(tuple,d["addedCorrect"])),set(map(tuple,c["addedCorrect"])))


if __name__=="__main__":
    unittest.main()
