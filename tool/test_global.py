import math
import unittest

import numpy as np

from semantic_global import lattice, extend
from semantic_multiview import refine, evidence
from benchmark_global_base import hybrid


class GlobalTest(unittest.TestCase):
    def test_invalid_span(self):
        with self.assertRaises(ValueError):
            lattice(np.ones((1,1)), [0], [1])

    def test_empty_side(self):
        path, post, margins = lattice(np.empty((0,2)), [], [1,1])
        self.assertEqual((path, post.size, margins), (set(), 0, {}))

    def test_exact_partition(self):
        # One match or two possible orders of independent gap opens.
        path, posterior, margin = lattice(np.array([[1.]]), [1], [1])
        self.assertEqual(path, {(0, 0)})
        self.assertAlmostEqual(posterior[0, 0], 1/(1+2*math.exp(-4)))
        self.assertAlmostEqual(margin[0, 0], 4)

    def test_skip_and_affine_extension(self):
        sim = np.full((3, 1), -100.)
        path, post, _ = lattice(sim, [1]*3, [1])
        self.assertFalse(path)
        self.assertTrue(np.all(post < 1e-20))
        sim[0, 0] = 2.
        path, _, cost = lattice(sim, [1]*3, [1], width=1)
        self.assertEqual(path, {(0, 0)})
        self.assertAlmostEqual(cost[0, 0], 2+1.5+.25-.85*math.log(3))

    def test_merge_and_split(self):
        sim = np.full((5, 1), 4.)
        edges, post, _ = lattice(sim, [1]*5, [5])
        self.assertEqual(len(edges), 5)
        rev, q, _ = lattice(sim.T, [5], [1]*5)
        self.assertEqual(rev, {(j, i) for i, j in edges})
        np.testing.assert_allclose(post, q.T)

    def test_adjacent_transposition(self):
        sim = np.array([[-10., 8.], [8., -10.]])
        edges, post, margins = lattice(sim, [1,1], [1,1], width=1)
        self.assertEqual(edges, {(0,1), (1,0)})
        self.assertTrue(all(m > 0 for m in margins.values()))
        self.assertTrue(np.all(post.sum(0) <= 1+1e-9))

    def test_weak_context(self):
        prior = {(0, 0)}
        path = prior | {(1,1)}
        prob = np.ones((2,2))
        self.assertEqual(extend(prior, path, prob, {}), prior)
        self.assertEqual(hybrid(prior, [1,1], [1,1], path, prob, {}, path, prob), prior)

    def test_anchor_rotation(self):
        x = np.eye(4)
        np.testing.assert_allclose(refine(x, x), x, atol=1e-8)

    def test_number_normalization(self):
        values = evidence(["٣٥", "35", "45"], [[0]], [[1],[2]], [])
        np.testing.assert_array_equal(values["numbers"], [[1,0]])
