import unittest
import numpy as np
from semantic_multiscale_comparability import evidence, apply, fine_support, MultiscaleEvidence

POLICY=dict(fineRawFloor=.8,fineMargin=.005,minimumFineGroups=2,
            minimumFineFraction=.5,minimumCoarseAnchors=1,legacyRequiresFine=False)


class MultiscaleTest(unittest.TestCase):
    def test_many_windows_are_not_independent_parent_votes(self):
        ev=MultiscaleEvidence(4,4,((0,0,.9,.03),),
            ((0,0,.9,.02),(0,1,.9,.02),(0,2,.9,.02)))
        self.assertEqual(fine_support(ev,.8,.005),(1,.25,3))
        self.assertFalse(apply(ev,POLICY)["passed"])

    def test_distributed_rescue_and_strict_margin(self):
        ev=MultiscaleEvidence(4,4,((0,0,.9,.03),),
            ((0,0,.9,.02),(1,3,.8,.02),(2,2,.9,.005)))
        info=apply(ev,POLICY)
        self.assertTrue(info["rescueAccepted"])
        self.assertEqual(info["fineGroups"],2)
        self.assertEqual(info["finePairs"],2)
        self.assertFalse(apply(ev,{**POLICY,"minimumFineFraction":.75})["passed"])

    def test_transpose_and_permutation(self):
        rng=np.random.default_rng(42)
        for _ in range(20):
            x=rng.uniform(.65,.97,(7,9))
            a=[list(range(3)),list(range(3,5)),[5,6]]
            b=[list(range(4)),[4,5],list(range(6,9))]
            orig=apply(evidence(x,a,b),POLICY)
            self.assertEqual(orig,apply(evidence(x.T,b,a),POLICY))
            self.assertEqual(orig,apply(evidence(x,a[::-1],b[::-1]),POLICY))

    def test_ties_singleton_and_invalid(self):
        self.assertFalse(apply(evidence(np.ones((4,4)),[[0,1],[2,3]],[[0,1],[2,3]]),POLICY)["passed"])
        self.assertFalse(apply(evidence(np.eye(4),[[0,1,2,3]],[[0,1],[2,3]]),POLICY)["passed"])
        with self.assertRaises(ValueError):
            evidence(np.ones((2,2)),[[0],[0]],[[0],[1]])
        with self.assertRaises(ValueError):
            apply(evidence(np.eye(2),[[0],[1]],[[0],[1]]),{**POLICY,"fineMargin":float("nan")})


if __name__=="__main__":unittest.main()
