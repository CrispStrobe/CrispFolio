import unittest
from mirror_wikisource_maqamat import extract, acquire
from mirror_arabic_vocalized import sha

class WikisourceMaqamatTests(unittest.TestCase):
    def test_extract_keeps_poetry_and_source_marks(self):
        raw = "{{ترويسة|عنوان=عنوان}}\n<div>قَالَ:</div>\n{{أبيات|بَيْتٌ \\\\ شِعْرٌ}}\n{{ص}}\n{{مقامات الحريري}}\n[[تصنيف:مقامات الحريري]]"
        text = extract(raw)
        self.assertIn("قَالَ:", text)
        self.assertIn("بَيْتٌ   شِعْرٌ", text)
        self.assertIn("صلى الله عليه وسلم", text)
        self.assertNotIn("عنوان", text)
        self.assertNotIn("تصنيف", text)

    def test_markup_fails_closed(self):
        for text in ("{{unknown|قَالَ}}", "[[unknown]]", "<ref>قَالَ</ref>"):
            with self.assertRaises(ValueError):
                extract(text)

    def test_pinned_payload_and_tier(self):
        raw = "قَالَ  فِي الْبَيْتِ"
        registry = dict(work=dict(author_id="author", author="Author", work_id="work", title="Work"), scope="test", source_title="test", pages=[dict(chapter=1, title="trial", revid=12, sha256=sha(raw.encode()))])
        pages = [dict(title="trial", revisions=[dict(revid=12, slots=dict(main=dict(content=raw)))])]
        payloads, records, audit, auxiliary = acquire(pages, registry)
        v = records[0]["variants"]
        self.assertEqual(v["licence_tier"], "B")
        self.assertFalse(v["store_eligible"])
        self.assertIn(b"1.1.1", payloads[v["path"]])
        self.assertIn(b"oldid=12", auxiliary[v["source_pages_path"]])
        pages[0]["revisions"][0]["slots"]["main"]["content"] += "!"
        with self.assertRaises(ValueError):
            acquire(pages, registry)

if __name__ == "__main__":
    unittest.main()
