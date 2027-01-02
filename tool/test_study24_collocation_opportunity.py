import unittest

from study24_collocation_opportunity import CELL_KEYS, compare, validate


def row(cells, g2):
    return {"cells": dict(zip(CELL_KEYS, cells)), "signed_g2": g2}


class OpportunityTest(unittest.TestCase):
    def test_signed_and_degenerate(self):
        compare(row((8, 2, 2, 8), 7.7097902808703))
        compare(row((2, 8, 8, 2), -7.7097902808703))
        compare(row((0, 0, 1, 2), 0.0))
        compare(row((4, 8, 2, 4), 0.0))
        with self.assertRaises(ValueError):
            compare(row((2, 8, 8, 2), 7.7097902808703))

    def test_bad_values_and_incomplete_panel(self):
        for cells, score in (((-1, 2, 3, 4), 0), ((1, 2, 3, 4), float("nan")),
                             ((1, 2, 3, 4), True)):
            with self.assertRaises(ValueError):
                compare(row(cells, score))
        with self.assertRaises(ValueError):
            validate({"protocol": "study24-collocation-opportunity-v1", "tables": []})


if __name__ == "__main__":
    unittest.main()
