import unittest
from unittest.mock import patch

from benchmark_relative_transfer import NATURAL, score


class TransferTest(unittest.TestCase):
    def test_natural_triples(self):
        self.assertEqual({(x.count(r), y.count(r)) for x, y, r in NATURAL.values()},
                         {(3, 1), (1, 3)})

    @patch("benchmark_relative_transfer.predict", return_value={"votes2": set()})
    @patch("benchmark_relative_transfer.predict_wide")
    def test_wrong_replacement_cannot_cancel(self, wide, predict):
        side = [(frozenset([i]), None) for i in range(2)]
        wide.return_value = dict(baseline=set(), bracketed={(0, 0), (0, 1)},
                                 relative={(1, 1), (1, 0)})
        row = score([("case", side, side)], {})["totals"]["relativeVsBracketed"]
        self.assertEqual((row["addedCorrect"], row["lostCorrect"], row["newWrong"]),
                         (1, 1, 1))
