import unittest

from mirror_wikisource_ajurrumiyya import extract, acquire


def page(body, level=4):
    return f'<noinclude><pagequality level="{level}" user="Example"/><div>HEADER</div></noinclude>{body}<noinclude>FOOTER</noinclude>'


class AjurrumiyyaTests(unittest.TestCase):
    def test_quality_and_layout(self):
        body, quality = extract(page("== بَابٌ ==\n<div>كَلَامٌ</div>"))
        self.assertIn("كَلَامٌ", body)
        self.assertNotIn("HEADER", body)
        self.assertNotIn("FOOTER", body)
        self.assertEqual(4, quality)

    def test_colophon(self):
        body, _ = extract(page("كَلَامٌ\n﴿تم بحمد الله طبع متن الآجرومية﴾\n١٣٢٤", 3), last=True)
        self.assertEqual("كَلَامٌ", body)
        with self.assertRaises(ValueError):
            extract(page("كَلَامٌ"), last=True)

    def test_missing_quality_and_unknown_markup(self):
        for raw in (page("كَلَامٌ", 1), page("{{unknown|كَلَامٌ}}"), "كَلَامٌ"):
            with self.subTest(raw=raw), self.assertRaises(ValueError):
                extract(raw)

    def test_unproofread_exception_is_revision_specific(self):
        raw = page("كَلَامٌ", 1)
        self.assertEqual(extract(raw, witness=(4, 600831))[1], 1)
        for key in [(4, 1), (5, 600831)]:
            with self.assertRaises(ValueError):
                extract(raw, witness=key)

    def test_missing_revision_is_rejected(self):
        with self.assertRaises(ValueError):
            acquire({"pages": [{"page": 2, "revid": 42}]}, [])
