import unittest

from transfer import chosen, key, score


class TransferTest(unittest.TestCase):
    def test_ligature_and_case(self):
        self.assertEqual(key("إِلاَّ"), key("إِلَّا"))
        self.assertEqual(key("لاَ"), key("لَا"))
        self.assertNotEqual(key("إِلَّا"), key("إِلَا"))
        self.assertNotEqual(key("عِلْمُ"), key("عِلْمِ"))
        self.assertNotEqual(key("يَكُنْ"), key("يَكُن"))

    def test_coverage_and_paired_outcomes(self):
        forms = [{"diac": "عِلْمُ"}, {"diac": "عِلْمِ"}]
        a = dict(selected=0, analyses=forms)
        b = dict(selected=1, analyses=forms)
        absent = dict(selected=-1, analyses=[])
        rows = list(score("عِلْمِ عِلْمُ قَوْمٍ", [a, a, absent], [b, b, absent]))
        self.assertEqual([r["available"] for r in rows], [True, True, False])
        self.assertTrue(rows[0]["win"])
        self.assertTrue(rows[1]["loss"])
        self.assertFalse(rows[2]["after"])
        with self.assertRaises(ValueError):
            list(score("عِلْمِ", [a], [absent]))
        with self.assertRaises(ValueError):
            list(score("عِلْمِ", [a], []))
        with self.assertRaises(ValueError):
            chosen(dict(selected=-2, analyses=forms))
