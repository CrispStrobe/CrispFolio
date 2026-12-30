"""Small exhaustive path oracle and safety invariants."""
from collections import Counter
import itertools
import unittest

import numpy as np

from semantic_skip_path import margins, align, sparse


class SkipTest(unittest.TestCase):
    def test_against_enumeration(self):
        rng = np.random.default_rng(42)
        for n, m in [(1, 1), (3, 2), (4, 3)]:
            for _ in range(10):
                scores = rng.integers(-3, 5, (n, m))
                paths = []
                for choices in itertools.product(range(-1, m), repeat=n):
                    cols = [j for j in choices if j >= 0]
                    if cols == sorted(cols):
                        paths.append((sum(scores[i, j] for i, j in enumerate(choices)
                                          if j >= 0), choices))
                actual = margins(scores)
                for i, j in np.ndindex(scores.shape):
                    take = max(s for s, path in paths if path[i] == j)
                    reject = max(s for s, path in paths if path[i] != j)
                    self.assertEqual(actual[i, j], take - reject)

    def test_skip_beats_forced_link(self):
        np.testing.assert_array_equal(margins(np.array([[2], [-3], [4]])),
                                      [[2], [-3], [4]])

    def test_competing_orders_tie(self):
        matrix = np.array([[-1, 4], [4, -1]])
        self.assertEqual(margins(matrix)[0, 1], 0)

    def test_unanchored_abstention(self):
        for n in (6, 12):
            views = [(np.eye(n, 6), Counter())] * 3
            for method in (align, sparse):
                self.assertEqual(method(set(), set(), views, [1]*n, [1]*6), set())

    def test_confident_dense_extension_and_reverse(self):
        matrix = np.repeat(np.eye(5), 2, axis=0)
        anchors = {(2*j, j) for j in range(5)}
        expected = {(i, i//2) for i in range(10)}
        for flip in (False, True):
            def orient(edges):
                return {(j, i) if flip else (i, j) for i, j in edges}
            views = [(matrix.T if flip else matrix, Counter(orient(expected)))] * 3
            lengths = ([2]*5, [1]*10) if flip else ([1]*10, [2]*5)
            base = orient(anchors)
            self.assertEqual(align(base, base, views, *lengths), orient(expected))
            self.assertEqual(base, orient(anchors))

    def test_sparse_rejects_reuse_of_short_parent(self):
        scores = np.eye(6)
        anchors = {(0, 0), (1, 1), (3, 3), (4, 4), (5, 5)}
        views = [(scores, Counter({(2, 2): 1}))] * 3
        self.assertIn((2, 2), sparse(anchors, anchors, views, [1]*6, [1]*6))
        occupied = anchors | {(1, 2)}
        self.assertNotIn((2, 2), sparse(occupied, occupied, views, [1]*6, [1]*6))
