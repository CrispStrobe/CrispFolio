"""Model-free tests of the exact three-edge bridge and safety guards."""
import unittest
try:
    import numpy as np
    import scipy
except ModuleNotFoundError as e:
    if e.name not in ("numpy","scipy"):raise
    raise unittest.SkipTest("Optional NumPy/SciPy diagnostics unavailable") from e
from semantic_boundary_bridge import boundary_vectors,bridge_features,extend_bridges
from benchmark_boundary_bridge import shifted
from prepare_boundary_bridge_panels import normalize_arabic

POL=dict(anchorMargin=0.,boundaryMargin=0.,globalLoss=.01,rawCosine=.8,gapMargin=-.01)


def evidence(a,b,base):
    av=np.concatenate(a);bv=np.concatenate(b)
    def groups(rows):
        result=[];i=0
        for r in rows:result.append(list(range(i,i+len(r))));i+=len(r)
        return result
    return bridge_features(av@bv.T,groups(a),groups(b),base,{x:.1 for x in base},boundary_vectors(a)@boundary_vectors(b).T)


class BridgeTests(unittest.TestCase):
    def setUp(self):
        x=np.eye(6)
        self.a=[x[:2],x[2:4],x[4:]]
        self.b=[x[:3],x[3:4],x[4:]]
        self.base={(0,0),(1,1),(2,2)}
        self.expected=self.base|{(1,0)}

    def test_partial_three_edges_not_cartesian(self):
        f=evidence(self.a,self.b,self.base)
        self.assertEqual(extend_bridges(self.base,self.base,f,POL),self.expected)
        self.assertNotIn((0,1),self.expected)
        f=evidence(self.b,self.a,self.base)
        self.assertEqual(extend_bridges(self.base,self.base,f,POL),{(y,x) for x,y in self.expected})

    def test_closed_missing_diagonal_only(self):
        base={(0,0),(2,2)}
        f=evidence(self.a,self.b,base)
        self.assertEqual(extend_bridges(base,base,f,POL),self.expected)
        base={(0,0)}
        self.assertEqual(extend_bridges(base,base,evidence(self.a,self.b,base),POL),base)

    def test_closed_gap_scope_excludes_two_anchor_hypothesis(self):
        pol={**POL,"closedGapOnly":True}
        self.assertEqual(extend_bridges(self.base,self.base,evidence(self.a,self.b,self.base),pol),self.base)
        base={(0,0),(2,2)}
        self.assertEqual(extend_bridges(base,base,evidence(self.a,self.b,base),pol),self.expected)

    def test_no_shift_or_tied_weak_boundary(self):
        for a,b in ((self.a,self.a),([r*.1 for r in self.a],[r*.1 for r in self.b]),
                    ([np.ones_like(r) for r in self.a],[np.ones_like(r) for r in self.b])):
            self.assertEqual(extend_bridges(self.base,self.base,evidence(a,b,self.base),POL),self.base)

    def test_no_crossed_or_occupied_endpoint(self):
        base={(0,0),(1,2),(2,1)}
        self.assertEqual(extend_bridges(base,base,evidence(self.a,self.b,base),POL),base)
        f=evidence(self.a,self.b,self.base)
        prior=self.base|{(1,2)}
        self.assertEqual(extend_bridges(self.base,prior,f,POL),prior)

    def test_conflicting_bridge_hypotheses_abstain(self):
        f=dict(anchorMargin=.1,boundaryMargin=.1,globalLoss=0.,oppositeMargin=.1,rawCosine=.95,gapMargin=.1)
        features=[(frozenset({(0,0),(1,1),(1,0)}),f),(frozenset({(1,1),(2,2),(2,1)}),f)]
        self.assertEqual(extend_bridges(self.base,self.base,features,POL),self.base)
        with self.assertRaises(ValueError):extend_bridges(self.base,set(),features,POL)

    def test_synthetic_shift_retains_diagonal_and_moves_contiguous_windows(self):
        x=np.eye(6)
        rows=[(frozenset({str(i)}),v) for i,v in enumerate(self.a)]
        earlier=shifted(rows,0,"earlier")
        self.assertEqual([len(v) for _,v in earlier],[3,1,2])
        self.assertEqual(earlier[0][0],{"0","1"})
        self.assertEqual(earlier[1][0],{"1"})
        self.assertTrue(np.array_equal(np.vstack([v for _,v in earlier]),x))
        later=shifted(rows,0,"later")
        self.assertEqual([len(v) for _,v in later],[1,3,2])
        self.assertEqual(later[1][0],{"0","1"})

    def test_normalization_preserves_hamza_and_original_letters(self):
        self.assertEqual(normalize_arabic("ٱلْقُرْآنُ أَسْئِلَةٌ إِلَى"),"القرآن أسئلة إلى")
        self.assertEqual(normalize_arabic("أ إ ؤ ئ آ"),"أ إ ؤ ئ آ")


if __name__=="__main__":unittest.main()
