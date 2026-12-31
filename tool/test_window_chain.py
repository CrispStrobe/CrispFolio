"""Numerical and edge-level checks for the one-to-one replay."""
import itertools
import unittest

import numpy as np

from benchmark_window_chain import block_chain, chain, compare, whiten


class WindowChainTest(unittest.TestCase):
    def test_chain_optimum(self):
        edges = [(0, 0), (0, 1), (1, 0), (1, 2), (2, 1), (2, 2)]
        for values in itertools.product((-1, 0, 2), repeat=len(edges)):
            weights = dict(zip(edges, values))
            path = chain(weights)
            for a, b in zip(path, path[1:]):
                self.assertLess(a[0], b[0])
                self.assertLess(a[1], b[1])
            expected = max(sum(weights[e] for e in subset)
                           for size in range(4)
                           for subset in itertools.combinations(edges, size)
                           if all(i < k and j < l for (i, j), (k, l)
                                  in zip(subset, subset[1:])))
            self.assertEqual(sum(weights[e] for e in path), expected)

    def test_block_conflicts(self):
        blocks = [frozenset([(0, 0), (0, 1)]), frozenset([(1, 1)]), frozenset([(1, 2)])]
        self.assertEqual(block_chain(blocks, np.ones((2, 3))), {(0, 0), (0, 1), (1, 2)})

    def test_whitening(self):
        x = np.arange(30, dtype=float).reshape(6, 5)
        y = x[:4, ::-1]
        a, b = whiten(x, y)
        c, d = whiten(y, x)
        np.testing.assert_allclose(a @ b.T, d @ c.T, atol=1e-10)
        np.testing.assert_allclose(np.linalg.norm(a, axis=1), 1)
        self.assertFalse(whiten(x[:1], y[:1])[0].any())

    def test_equal_counts_can_hide_regressions(self):
        result = compare({(0, 0), (1, 1)}, {(0, 0), (2, 1)}, {(1, 1), (0, 2)})
        self.assertEqual(result["newWrong"], 1)
        self.assertEqual(result["lostCorrect"], 1)
        self.assertEqual(result["addedCorrect"], 1)
