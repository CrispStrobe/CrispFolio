"""Regression tests for the guarded-chain transfer benchmark."""
from collections import Counter
import unittest

import numpy as np

from benchmark_chain_transfer import extend, local_extension, second_round, select


class ChainTransferTest(unittest.TestCase):
    def test_complete_block_or_nothing(self):
        base = {(0, 0)}
        block = frozenset([(1, 1), (1, 2)])
        votes = Counter({(1, 1): 3, (1, 2): 1})
        self.assertEqual(extend(base, [block], votes, 2), base)
        votes[1, 2] += 1
        self.assertEqual(extend(base, [block], votes, 2), base | block)
        self.assertEqual(base, {(0, 0)})

    def test_reciprocal_support_and_ties(self):
        groups = [[0, 1], [2, 3], [4, 5]]
        other = [[0, 1, 2, 3], [4, 5]]
        base = {(0, 0), (2, 1)}
        scores = np.array([[1., 0.], [1., 0.], [0., 1.]])
        raw = np.eye(6)
        result = local_extension(base, raw, scores, scores, groups, other)
        self.assertEqual(result, base | {(1, 0)})
        reverse = local_extension({(j, i) for i, j in base}, raw.T, scores.T, scores.T, other, groups)
        self.assertEqual(reverse, {(j, i) for i, j in result})
        tied = scores.copy()
        tied[1, 1] = 1.
        self.assertEqual(local_extension(base, raw, scores, tied, groups, other), base)

    def test_selection_rejects_regressions_and_no_gain(self):
        empty = dict(addedCorrect=0, newWrong=0, lostCorrect=0)
        totals = {k: empty.copy() for k in ("raw", "votes1", "votes2", "votes3", "guarded")}
        totals["votes1"].update(addedCorrect=8, newWrong=1)
        totals["guarded"].update(addedCorrect=10, lostCorrect=1)
        self.assertEqual(select(totals), "raw")
        totals["votes2"]["addedCorrect"] = 1
        self.assertEqual(select(totals), "votes2")
        self.assertEqual(second_round([dict(supported=totals["votes2"], relaxed=totals["votes1"])]),
                         "supported")
