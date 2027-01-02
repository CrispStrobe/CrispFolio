import unittest
import numpy as np
from semantic_rescue import rescue
from benchmark_natural_rescue import cases


class RescueTest(unittest.TestCase):
    def setUp(self):
        side = list(np.split(np.eye(6), 6))
        self.pair = side, side
        self.path = {(i,i) for i in range(6)}
        self.prior = self.path - {(2,2)}
        self.prob = np.eye(6)

    def test_single_path_with_flanking_support(self):
        post = self.prob.copy()
        post[2,2] = .25
        result = rescue(self.prior, self.pair, self.pair, self.path,
                        self.prob, self.prior, post)
        self.assertEqual(result, self.path)
        self.assertEqual(len(self.prior), 5)

    def test_weak_second_model_abstains(self):
        post = self.prob.copy()
        post[2,2] = .19
        result = rescue(self.prior, self.pair, self.pair, self.path,
                        self.prob, self.prior, post)
        self.assertEqual(result, self.prior)

    def test_boundary_needs_stronger_support(self):
        prior = self.path - {(0,0)}
        post = self.prob.copy()
        post[0,0] = .55
        self.assertEqual(rescue(prior, self.pair, self.pair, self.path,
                                self.prob, self.path, post), prior)

    def test_singleton_cannot_establish_context(self):
        pair = ([np.eye(6)], self.pair[1])
        path = {(0,i) for i in range(6)}
        prob = np.ones((1,6))
        self.assertEqual(rescue(set(), pair, pair, path, prob, path, prob), set())

    def test_no_common_path(self):
        result = rescue(self.prior, self.pair, self.pair, self.path,
                        self.prob, set(), self.prob)
        self.assertEqual(result, self.prior)

    def test_omissions_preserve_original_ids(self):
        left = [(frozenset({1,2}), None)]
        right = [(frozenset({i}), None) for i in range(3)]
        rows = list(cases({"example": (left,right)}))
        self.assertEqual(len(rows), 5)
        self.assertEqual(rows[3][3], [right[0],right[2]])
        self.assertEqual(rows[3][2], left)
