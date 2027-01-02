import unittest
import numpy as np
from semantic_clause_boundary import (balanced,consensus_features,extend_consensus,
                                      span_matrix,clause_features,extend_clauses)
from prepare_clause_boundary_panels import edge_windows
import benchmark_clause_boundary as bench


CONSENSUS=dict(normMargin=0.,rawLoss=.06,rawCosine=.72,anchors=1,bracket=False)
CLAUSE=dict(rawCosine=.70,normCosine=.75,rawMargin=-.025,normMargin=0.,
            rawLoss=.05,normLoss=.025,rawOpposite=-.02,normOpposite=.005,
            geometry=["double","closed","terminal","weak"])
PASS=(.90,.03,.005,.03)
FAIL=(.60,-.1,.1,-.1)


class ClauseTest(unittest.TestCase):
    def test_short_windows(self):
        h,t=edge_windows("alpha beta, gamma delta epsilon; zeta eta theta.")
        self.assertEqual(h,["alpha beta","alpha beta, gamma delta epsilon","alpha beta"])
        self.assertEqual(t,["eta theta","delta epsilon; zeta eta theta","zeta eta theta"])
        self.assertEqual(edge_windows("word."),(["word"]*3,["word"]*3))
        with self.assertRaises(ValueError):edge_windows("...")

    def test_consensus_additive(self):
        # The new normalized reciprocal pair must also be close under raw
        # competition and unoccupied; previous links cannot be displaced.
        raw=np.array([[.97,.70,.70],[.70,.83,.86],[.70,.86,.96]])
        norm=np.array([[.97,.70,.70],[.70,.94,.71],[.70,.71,.96]])
        prior={(0,0),(2,2)}
        common,features=consensus_features(raw,norm,prior)
        self.assertEqual(common,prior)
        self.assertEqual(extend_consensus(prior,features,CONSENSUS),prior|{(1,1)})
        self.assertEqual(extend_consensus(prior,features,dict(CONSENSUS,anchors=3)),prior)
        _,occupied=consensus_features(raw,norm,prior|{(1,2)})
        self.assertEqual(extend_consensus(prior|{(1,2)},occupied,CONSENSUS),prior|{(1,2)})

    def test_two_views_must_agree_on_same_pair(self):
        prior={(0,0),(1,1),(2,2)};diag={(0,0),(1,1)}
        mismatched=[((0,1),diag,"double",[(PASS,FAIL),(FAIL,PASS)])]
        self.assertEqual(extend_clauses(prior,mismatched,CLAUSE),prior)
        matched=[((0,1),diag,"double",[(PASS,PASS)])]
        self.assertEqual(extend_clauses(prior,matched,CLAUSE),prior|{(0,1)})
        self.assertNotIn((1,0),extend_clauses(prior,matched,CLAUSE))

    def test_conflict_and_weak_geometry(self):
        prior={(0,0),(1,1),(2,2)};diag={(0,0),(1,1)}
        candidates=[((0,1),diag,"double",[(PASS,PASS)]),((1,0),diag,"double",[(PASS,PASS)])]
        self.assertEqual(extend_clauses(prior,candidates,CLAUSE),prior)
        weak=[((0,1),diag,"terminal",[(PASS,PASS)])]
        self.assertEqual(extend_clauses(prior,weak,dict(CLAUSE,geometry=["double"])),prior)
        self.assertEqual(extend_clauses(prior|{(0,2)},candidates[:1],CLAUSE),prior|{(0,2)})

    def test_real_matrix_orientation_and_dimensions(self):
        unit=np.eye(2);s=np.eye(12)*.1
        # Earlier source suffix (r=3) into later target prefix (c=6).
        s[3,6]=.99
        common={(0,0),(1,1)}
        candidates=clause_features(unit,unit,s,s,common)
        self.assertEqual(extend_clauses(common,candidates,CLAUSE),common|{(0,1)})
        self.assertEqual(clause_features(unit,unit,s,s,{(0,1),(1,0)}),[])
        with self.assertRaises(ValueError):clause_features(unit,unit,s,s[:5],common)

    def test_no_labels_in_inference(self):
        v=np.eye(6);h=v[:3];t=v[3:]
        a=[(frozenset({"a"}),v,h,t),(frozenset({"b"}),v,h,t)]
        b=[(frozenset({"a"}),v,h,t),(frozenset({"b"}),v,h,t)]
        self.assertEqual(balanced([v,v],[v,v]).shape,(2,2))
        self.assertEqual(span_matrix([(h,t)]*2,[(h,t)]*2).shape,(12,12))
        panel={"raw":(a,b),"norm":(a,b)}
        unrelated=bench.subset(panel,[0,1],[0,1],panel)
        self.assertTrue(all(not r[0]&s[0] for r in unrelated["raw"][0] for s in unrelated["raw"][1]))
        normal=bench.prepare(panel);changed=bench.prepare(unrelated)
        self.assertEqual(normal[2:],changed[2:])


if __name__=="__main__":unittest.main()
