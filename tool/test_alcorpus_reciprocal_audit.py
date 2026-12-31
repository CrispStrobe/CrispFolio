import unittest
from alcorpus_reciprocal_audit import reciprocal, lookup

def anchor(x, y, method="shared-bibliography-coordinate", status="unique-candidate"):
    return {"source": [{"paragraph": i} for i in x],
            "target": [{"paragraph": j} for j in y],
            "method": method, "status": status}


class ReciprocalTest(unittest.TestCase):
    def test_strict_subset_and_reverse(self):
        result = reciprocal([anchor([1], [1]), anchor([1], [1], "label"),
                             anchor([2], [3]), anchor([4], [4], "label")])
        self.assertEqual([(r["source"], r["target"]) for r in result["candidates"]], [(1, 1), (2, 3)])
        self.assertEqual(lookup(result, "source", 2), lookup(result, "target", 3))
        self.assertIsNone(lookup(result, "source", 3))
        self.assertIsNone(lookup(result, "target", 2))
        self.assertEqual(result["counts"]["label-only"], 1)

    def test_competing_and_crossing(self):
        result = reciprocal([anchor([1], [1]), anchor([2], [4]),
                             anchor([3], [3]), anchor([4], [5]),
                             anchor([4], [6], "label"), anchor([7], [8])])
        self.assertEqual([(r["source"], r["target"]) for r in result["candidates"]], [(1, 1), (7, 8)])
        self.assertEqual(result["counts"]["crossing"], 2)
        self.assertEqual(result["counts"]["competing-paragraph"], 2)

    def test_ambiguous_occurrence_and_reverse_conflict(self):
        result = reciprocal([anchor([1], [1]), anchor([2], [2]),
                             anchor([1, 3], [4], status="ambiguous-or-unanchored"),
                             anchor([3], [2], "label"), anchor([4], [5])])
        self.assertEqual(result["candidates"], [{"source": 4, "target": 5, "methods": ["shared-bibliography-coordinate"]}])
        self.assertIsNone(lookup(result, "target", 1))
        self.assertIsNone(lookup(result, "target", 2))
        with self.assertRaises(ValueError):
            lookup(result, "target", True)
