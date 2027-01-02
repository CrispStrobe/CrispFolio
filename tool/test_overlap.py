import unittest

import numpy as np

from semantic_overlap import gate, support


class OverlapTest(unittest.TestCase):
    def test_tied_windows_preserve_prior(self):
        side = [np.ones((2, 1))]*3
        self.assertEqual(support(side, side), (None, {}))
        prior = {(0,2)}
        z = np.zeros((3,3))
        self.assertEqual(gate(prior, (side,side), (side,side), set(), z, set(), z), prior)

    def test_displaced_windows_and_strong_path(self):
        side = list(np.split(np.eye(6), 6))
        pair = side, side[::-1]
        z = np.zeros((6,6))
        high = z.copy()
        high[1,1] = .8
        prior = {(0,0), (1,1), (2,3)}
        out = gate(prior, pair, pair, set(), z, set(), high)
        self.assertEqual(out, {(1,1), (2,3)})
        self.assertEqual(len(prior), 3)

    def test_same_passage_different_windows(self):
        side = list(np.split(np.eye(6), 2))
        permuted = [v[[1,2,0]] for v in side]
        z = np.zeros((2,2))
        prior = {(1,1)}
        self.assertEqual(gate(prior, (side,side), (side,permuted), set(),z,set(),z), prior)
        self.assertEqual(gate(prior, (side,side), (side,side), set(),z,set(),z), prior | {(0,0)})

    def test_two_votes_require_anchors(self):
        side = list(np.split(np.eye(10), 5))
        pair = side, side
        prior = {(i,i) for i in range(5) if i != 2}
        high = np.ones((5,5))
        self.assertEqual(gate(prior,pair,pair,set(),high,prior,high),prior)
        self.assertEqual(gate(prior,pair,pair,prior,high,prior,high),prior | {(2,2)})
        boundary = {(i,i) for i in range(4)}
        self.assertEqual(gate(boundary,pair,pair,boundary,high,boundary,high),boundary)

    def test_incompatible_segmentation(self):
        x = np.eye(4)
        pair = [x], [x]
        with self.assertRaises(ValueError):
            gate({(0,0)}, pair, ([x[:2],x[2:]], [x]), set(),x,set(),x)
