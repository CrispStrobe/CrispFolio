import unittest
import numpy as np

from semantic_consensus import centered, margin, recover_consensus


class ConsensusTest(unittest.TestCase):
    def setUp(self):
        side = list(np.split(np.eye(5), 5))
        self.pair = side, side
        self.path = {(i,i) for i in range(5)}
        self.prior = self.path - {(2,2)}
        self.high = np.eye(5)

    def test_require_both_paths(self):
        for other in (self.path, self.prior):
            result = recover_consensus(self.prior, self.pair, self.pair,
                                       self.path, self.high, other, self.high)
            self.assertEqual(result, other)
        self.assertEqual(len(self.prior), 4)

    def test_omission_with_strong_neighbors(self):
        low = self.high.copy()
        low[2,2] = .51
        for small, base in ((low,self.high), (self.high,low)):
            result = recover_consensus(self.prior, self.pair, self.pair,
                                       self.path, small, self.path, base)
            self.assertEqual(result, self.prior)

    def test_insufficient_anchors(self):
        weak = .75 * self.high
        result = recover_consensus(self.prior, self.pair, self.pair,
                                   self.path, weak, self.path, weak)
        self.assertEqual(result, self.prior)

    def test_transpose_and_split(self):
        sim = centered(self.pair)
        np.testing.assert_allclose(sim.sum(0), 0, atol=1e-12)
        a,b = slice(1,3),slice(1,2)
        self.assertEqual(margin(sim,a,b), 0)
        self.assertEqual(margin(sim.T,b,a), 0)
        self.assertLess(margin(sim,a,slice(3,4)), 0)

    def test_ties_abstain(self):
        side = [np.ones((1,1))]*5
        result = recover_consensus(self.prior, self.pair, (side,side),
                                   self.path, self.high, self.path, self.high)
        self.assertEqual(result, self.prior)
