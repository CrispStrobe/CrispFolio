import unittest

from mirror_wikisource_ajurrumiyya import extract, acquire, check_page, sha


def page(body, level=4):
    return f'<noinclude><pagequality level="{level}" user="Example"/><div>HEADER</div></noinclude>{body}<noinclude>FOOTER</noinclude>'


class AjurrumiyyaTests(unittest.TestCase):
    def test_quality_and_layout(self):
        body, quality = extract(page("== بَابٌ ==\n<div>كَلَامٌ</div>"))
        self.assertIn("كَلَامٌ", body)
        self.assertNotIn("HEADER", body)
        self.assertNotIn("FOOTER", body)
        self.assertEqual(4, quality)

    def test_pinned_templates(self):
        raw = page("{{بسملة}}\n{{ع3|بابٌ}}\nكِتَابٌ{{nop}}")
        self.assertEqual(extract(raw, witness=(2, 604420))[0].split(), ["بابٌ", "كِتَابٌ"])
        with self.assertRaises(ValueError):
            extract(raw, witness=(3, 604421))
        self.assertEqual(extract(page("حَدِيدٍ."), last=True, witness=(21, 600833))[0], "حَدِيدٍ.")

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

    def test_rendered_sequence_preserves_mark_order_and_ending(self):
        expected = dict(page=21, quality=3, rendered_words=2, rendered_marked_words=2,
                        rendered_tokens_sha256=sha("كِتَابٌ بَابٌ".encode()))
        check_page(expected, [("1", "كِتَابٌ"), ("2", "بَابٌ")], 3)
        for text in ("كِتَابٌ", "بَابٌ كِتَابٌ", "كِتَابٌ بَابٍ"):
            with self.subTest(text=text), self.assertRaises(ValueError):
                check_page(expected, [("1", text)], 3)

    def test_missing_revision_is_rejected(self):
        with self.assertRaises(ValueError):
            acquire({"pages": [{"page": 2, "revid": 42}]}, [])
