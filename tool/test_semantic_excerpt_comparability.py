import unittest
import numpy as np
from semantic_excerpt_comparability import balanced_unit_scores, anchor_evidence, apply_veto, policies


class ComparabilityTest(unittest.TestCase):
    def test_equal_directional_weight(self):
        matrix = np.array([[.9,.2],[.5,.4],[.3,.8]])
        observed = balanced_unit_scores(matrix, [[0,1],[2]], [[0],[1]])
        self.assertAlmostEqual(observed[0,0],(.7+.9)/2)
        self.assertAlmostEqual(observed[1,1],.8)
        with self.assertRaises(ValueError):
            balanced_unit_scores(matrix, [[0,0],[2]], [[0],[1]])

    def test_strict_anchor_support_and_veto(self):
        x = np.array([[.9,.4,.4],[.4,.85,.4],[.4,.4,.8]])
        evidence = anchor_evidence(x)
        edges = {(0,0),(2,2)}
        policy = dict(rawFloor=.82,margin=.01,minimumAnchors=2,minimumFraction=.5)
        retained, detail = apply_veto(evidence,policy,edges)
        self.assertEqual(retained,edges)
        self.assertEqual(detail["supportedAnchors"],2)
        self.assertEqual(apply_veto(evidence,{**policy,"minimumAnchors":3},edges)[0],set())
        self.assertEqual(anchor_evidence(np.ones((3,3))).anchors,())
        self.assertEqual(anchor_evidence([[.9,.4]]).anchors,())

    def test_permutation_and_transpose(self):
        x = np.array([[.9,.4,.31],[.32,.85,.4],[.41,.4,.8],[.25,.25,.24]])
        args = dict(rawFloor=.7,margin=.01,minimumAnchors=2,minimumFraction=.5)
        evidence = anchor_evidence(x)
        base = apply_veto(evidence,args,set())[1]
        for y in [x.T,x[[2,1,3,0]][:,[2,0,1]]]:
            self.assertEqual(apply_veto(anchor_evidence(y),args,set())[1],base)
        self.assertEqual(len(policies()),450)

    def test_invalid_scores_and_policy(self):
        with self.assertRaises(ValueError):
            anchor_evidence([[np.nan]])
        with self.assertRaises(ValueError):
            apply_veto(anchor_evidence([[.9,.4],[.4,.9]]),
                       dict(rawFloor=.5,margin=-1,minimumAnchors=1,minimumFraction=.2),set())


if __name__=="__main__":
    unittest.main()
