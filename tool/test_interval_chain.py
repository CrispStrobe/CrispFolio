"""Synthetic invariants for the offline interval rules."""
from collections import Counter
import unittest

import numpy as np

from semantic_interval_chain import complete, guarded


class IntervalTest(unittest.TestCase):
    def test_isolated_gap(self):
        matrix = np.eye(5)
        anchors = {(i, i) for i in (0, 1, 3, 4)}
        scores = [(matrix, Counter())] * 3
        self.assertEqual(complete(anchors, scores, [1]*5, [1]*5), anchors | {(2, 2)})
        self.assertEqual(len(anchors), 4)

    def test_no_semantic_support(self):
        anchors = {(0, 0), (1, 1), (3, 3), (4, 4)}
        views = [(np.zeros((5, 5)), Counter())] * 3
        self.assertEqual(complete(anchors, views, [1]*5, [1]*5), anchors)

    def test_detached_link(self):
        prior = {(0, 0), (4, 1)}
        mass = prior | {(3, 0)}
        views = [(np.zeros((9, 3)), Counter())] * 3
        self.assertEqual(guarded(prior, mass, views, [1]*9, [1]*3), prior)

    def test_reciprocal_run_both_directions(self):
        matrix = np.repeat(np.eye(5), 2, axis=0)
        pairs = {(0, 0), (1, 0)}
        views = [(matrix, Counter(pairs))] * 3
        self.assertEqual(guarded(set(), set(), views, [1]*10, [2]*5), pairs)
        reverse = {(j, i) for i, j in pairs}
        views = [(matrix.T, Counter(reverse))] * 3
        self.assertEqual(guarded(set(), set(), views, [2]*5, [1]*10), reverse)
