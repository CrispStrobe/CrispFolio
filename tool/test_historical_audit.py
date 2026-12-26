import unittest

from historical_audit import distance, flags, score


class AuditTest(unittest.TestCase):
    def test_distance(self):
        for a, b, d in [("", "abc", 3), ("kitten", "sitting", 3), ("a"*500, "a"*300, 200),
                        (["a", "b"], ["b", "c"], 2)]:
            self.assertEqual(distance(a, b), d)
            self.assertEqual(distance(b, a), d)

    def test_reference_weighting(self):
        result = score({"1": ("ſ", "s"), "2": ("ab⸗\ncd", "ab- cd")})
        self.assertEqual(result["CER"], 1/7)
        self.assertEqual(result["folded_CER"], 0)
        self.assertEqual(result["WER"], 1/3)
        with self.assertRaises(ValueError):
            score({})

    def test_boundary(self):
        records = [{"id": t, "page": {"blocks": [{"type": t, "lines": [s]}]}}
                   for t, s in [("footnote", "eine Fort-"), ("paragraph", "ſetzung.")]]
        self.assertEqual([x["reason"] for x in flags(records)],
                         ["split across blocks", "possible continuing note"])
