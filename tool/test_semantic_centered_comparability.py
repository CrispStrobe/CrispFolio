import unittest
import numpy as np
from semantic_centered_comparability import residuals,evidence,coverage,apply,Evidence

P=dict(kind="fine",residualFloor=.1,margin=.01,minimumGroups=2,
       minimumFraction=.5,minimumRawAnchors=1,combine="replace")


class CenteredTest(unittest.TestCase):
    def test_translation_invariance(self):
        rng=np.random.default_rng(42)
        x=rng.normal(size=(8,5))
        np.testing.assert_allclose(residuals(x),residuals(x+3),atol=1e-13)
        np.testing.assert_allclose(np.linalg.norm(residuals(x),axis=1),np.ones(8))
        np.testing.assert_array_equal(residuals(np.ones((8,5))),np.zeros((8,5)))

    def test_parent_balanced_centroid_and_matrix_budget(self):
        x=np.array([[1.,0.],[1.,0.],[0.,1.]])
        v=residuals(x,[[0,1],[2]])
        np.testing.assert_allclose(v[0],[2**-.5,-2**-.5])
        np.testing.assert_allclose(v[2],[-2**-.5,2**-.5])
        with self.assertRaises(ValueError):residuals(x,[[0,1],[1,2]])
        with self.assertRaises(ValueError):
            evidence(x,x,[[0,1],[2]],[[0,1],[2]],max_cells=8)

    def test_distinct_parent_votes_and_margin(self):
        e=Evidence(4,4,1,False,(),((0,0,.2,.02),(0,1,.2,.03),(0,2,.8,.04),
                    (1,1,.2,.01)),())
        self.assertEqual(coverage(e,"fine",.1,.01),(1,.25,3))
        self.assertFalse(apply(e,P)["passed"])
        e=Evidence(4,4,1,False,(),e.fine+((1,1,.2,.02),),())
        self.assertTrue(apply(e,P)["rescued"])

    def test_permutation_transpose_and_fail_closed(self):
        rng=np.random.default_rng(17)
        for _ in range(20):
            a=rng.normal(size=(8,7));b=rng.normal(size=(9,7))
            a/=np.linalg.norm(a,axis=1)[:,None];b/=np.linalg.norm(b,axis=1)[:,None]
            ag=[[0,1,2],[3,4],[5,6,7]]
            bg=[[0,1,2],[3,4,5],[6,7,8]]
            original=apply(evidence(a,b,ag,bg),P)
            self.assertEqual(original,apply(evidence(b,a,bg,ag),P))
            self.assertEqual(original,apply(evidence(a,b,ag[::-1],bg[::-1]),P))
        a=np.ones((4,4))/2
        self.assertFalse(apply(evidence(a,a,[[0,1],[2,3]],[[0,1],[2,3]]),P)["passed"])
        self.assertFalse(apply(evidence(a,a,[[0,1,2,3]],[[0,1],[2,3]]),P)["passed"])

    def test_replace_can_reject_prior_rescue_preserves_it(self):
        e=Evidence(4,4,3,True,(),(),())
        self.assertTrue(apply(e,P)["vetoedPrior"])
        self.assertTrue(apply(e,{**P,"combine":"rescue"})["passed"])


if __name__=="__main__":unittest.main()
