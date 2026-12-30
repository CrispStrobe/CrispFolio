import unittest
from collections import Counter

import numpy as np

from semantic_mass_support import recover


class MassTest(unittest.TestCase):
    def test_many_both_directions(self):
        matrix = np.repeat(np.eye(3), 3, axis=0)
        base = {(0, 0), (8, 2)}
        expected = {(i, i // 3) for i in range(9)}
        votes = Counter(expected)
        for flip in (False, True):
            def orient(edges):
                return {(j, i) if flip else (i, j) for i, j in edges}
            views = [(matrix.T if flip else matrix, Counter(orient(votes)))] * 3
            lengths = ([1]*3, [1]*9) if flip else ([1]*9, [1]*3)
            self.assertEqual(recover(orient(base), views, *lengths), orient(expected))

    def test_ties_abstain(self):
        base = {(0, 0), (2, 2)}
        views = [(np.ones((3, 3)), Counter())] * 3
        self.assertEqual(recover(base, views, [1]*3, [1]*3), base)

    def test_short_unequal_context(self):
        base = {(0, 0), (2, 2)}
        views = [(np.eye(4, 5), Counter())] * 3
        self.assertEqual(recover(base, views, [1]*4, [1]*5), base)
        self.assertEqual(recover(base, views, [1]*4, [1]*5, guarded=False),
                         base | {(1, 1)})

    def test_hole_requires_evidence(self):
        base = {(0, 0), (2, 0)}
        scores = np.zeros((9, 3))
        scores[1, 2] = 1
        self.assertEqual(recover(base, [(scores, Counter())]*3, [1]*9, [1]*3), base)
