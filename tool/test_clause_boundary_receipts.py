"""Audit the immutable policy/holdout linkage, not the protected benchmark text."""
import json
from pathlib import Path
import unittest
import benchmark_clause_boundary as b
from prepare_clause_boundary_panels import AUDIT,FRESH


class ReceiptTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.audit=json.loads(AUDIT.read_bytes())
        cls.dev_raw=(b.ROOT/"clause-boundary-development.json").read_bytes()
        cls.dev=json.loads(cls.dev_raw)
        cls.fresh=json.loads((b.ROOT/"clause-boundary-qualification.json").read_bytes())

    def test_pinned_sources_and_independent_labels(self):
        self.assertEqual(len(self.audit["dev"]["panels"]),8)
        self.assertEqual(set(self.audit["fresh"]["panels"]),set(FRESH))
        self.assertFalse(set(self.audit["dev"]["panels"])&set(FRESH))
        self.assertEqual(sum(len(x["crossEdges"]) for x in self.audit["fresh"]["panels"].values()),10)
        for stage,r in (("dev",self.dev),("fresh",self.fresh)):
            a=self.audit[stage]
            self.assertEqual(r["audit"]["manifestSha256"],a["manifestSha256"])
            self.assertEqual(r["audit"]["unitsSha256"],a["unitsSha256"])
            self.assertEqual(r["audit"]["truncatedVectors"],0)
            self.assertEqual(r["audit"]["uniqueVectors"],a["uniqueWindows"])
            self.assertEqual(r["audit"]["modelSha256"],b.old.MODEL)
            self.assertEqual(r["sourceAuditSha256"],b.old.digest(AUDIT.read_bytes()))

    def test_frozen_policy(self):
        self.assertEqual(self.fresh["developmentReceiptSha256"],b.old.digest(self.dev_raw))
        self.assertEqual(self.dev["rule"],b.RULE)
        self.assertEqual(self.fresh["rule"],b.RULE)
        for k in ("consensusSelected","clauseSelected","reciprocalConsensusSelected","reciprocalClauseSelected","strictSelected"):
            self.assertEqual(self.dev[k],self.fresh[k])
        for r in (self.dev,self.fresh):
            self.assertFalse(r["readerPromotion"])

    def test_metric_arithmetic_and_safety(self):
        checks=(("consensusSafety","consensus","rawPrevious"),("clauseSafety","clause","consensus"),
                ("reciprocalConsensusSafety","reciprocalConsensus","rawReciprocal"),
                ("reciprocalClauseSafety","reciprocalClause","reciprocalConsensus"),
                ("strictSafety","strictConsensus","rawReciprocal"),
                ("relativeReciprocalSafety","clause","rawReciprocal"),
                ("normalizedSafety","normPrevious","rawPrevious"))
        for r in (self.dev,self.fresh):
            for name,rows in r["rows"].items():
                self.assertEqual(len(rows),r["scenarios"])
                self.assertEqual(r["totals"][name],b.old.totals(rows))
            for flag,after,before in checks:
                self.assertEqual(r[flag],b.old.safe(r["rows"][after],r["rows"][before]))
                if flag!="normalizedSafety":
                    self.assertTrue(all(v["correct"]>=r["rows"][before][k]["correct"] for k,v in r["rows"][after].items()))
        for flag,_,_ in checks[:5]:
            self.assertTrue(self.dev[flag])

    def test_heldout_cross_edges_separate_from_split_membership(self):
        self.assertEqual(len(self.fresh["intactCrossEdges"]),9)
        self.assertEqual(sum(x["gold"] for x in self.fresh["intactCrossEdges"].values()),10)
        self.assertEqual(self.fresh["scenarios"],99)


if __name__=="__main__":unittest.main()
