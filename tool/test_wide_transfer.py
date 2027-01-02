"""Wide-block invariants, competing parents and selection safety."""
from collections import Counter
import unittest

import numpy as np

from benchmark_wide_transfer import choose
from semantic_wide_blocks import candidates, comparable, extend, long_parent, view


class WideTest(unittest.TestCase):
    def setUp(self):
        self.x = np.array([[.9, .1], [.8, .2], [.7, .3]])
        self.block = frozenset((i, 0) for i in range(3))
        self.votes = Counter(self.block)
        self.base = {(1, 0)}

    def test_both_directions(self):
        self.assertEqual(candidates([(self.x, self.votes)] * 3, self.base), {self.block})
        rev = frozenset((j, i) for i, j in self.block)
        self.assertEqual(candidates([(self.x.T, Counter(rev))] * 3, {(0, 1)}), {rev})

    def test_missing_support_tie_and_other_view(self):
        for i in range(3):
            missing = self.votes.copy()
            del missing[i, 0]
            good = (self.x, self.votes)
            bad = (self.x, missing)
            self.assertFalse(candidates([bad, good, good], self.base))
            self.assertFalse(candidates([good, bad, bad], self.base))
            tied = self.x.copy()
            tied[i] = .8
            self.assertFalse(candidates([(tied, self.votes), good, good], self.base))

    def test_one_window_cannot_support_three_members(self):
        _, votes = view(self.x, [[0], [1], [2]], [[0], [1]], self.x)
        self.assertLessEqual(sum(votes[i, 0] for i in range(3)), 1)

    def test_overlapping_proposals_abstain(self):
        other = frozenset((i, 0) for i in range(1, 4))
        self.assertEqual(extend(self.base, {self.block, other}), self.base)
        self.assertEqual(extend(self.base, {self.block}), self.block)

    def test_parent_counted_once(self):
        children = [(None, [1]) for _ in range(3)]
        self.assertFalse(comparable(self.block, children, [(None, [1])]))
        self.assertTrue(comparable(self.block, children, [(None, [1, 2, 3])]))

    def test_relative_parent_length_is_symmetric(self):
        children = [(None, [1])] * 3
        parents = [(None, [1, 2, 3]), (None, [1, 2]), (None, [1, 2])]
        rev = frozenset((j, i) for i, j in self.block)
        self.assertTrue(long_parent(self.block, children, parents))
        self.assertTrue(long_parent(rev, parents, children))
        self.assertFalse(long_parent(self.block, children, children))

    def test_reject_one_new_error(self):
        totals = {k: dict(addedCorrect=0, newWrong=0, lostCorrect=0)
                  for k in ("two", "bracketed", "corroborated", "unanchored", "center")}
        totals["center"].update(addedCorrect=40, newWrong=1)
        self.assertEqual(choose({"x": dict(totals=totals)}), "baseline")
        totals["two"]["addedCorrect"] = 1
        self.assertEqual(choose({"x": dict(totals=totals)}), "two")
