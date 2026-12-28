import copy
import unittest
from mirror_wikisource_prose import acquire, extract
from mirror_arabic_vocalized import WORD, sha, stats
from mirror_tashkeela import lines


class ProseTests(unittest.TestCase):
    def witness(self):
        raw = "== النحو ==\nزَيْدٌ عَالِمٌ<br>\nكتاب مفيد\n[[تصنيف:النحو]]"
        rows = list(lines(extract(raw).encode()))
        coverage = stats(rows)
        work = dict(work=dict(author_id="test-author", author="Test", work_id="test-work",
                              title="Test"), title="عنوان", revid=12, sha256=sha(raw.encode()),
                    rendered_token_sha256=sha(" ".join(WORD.findall(" ".join(t for _, t in rows))).encode()),
                    words=coverage["words"], marked_words=coverage["marked_words"],
                    final_mark_words=coverage["final_mark_words"], licence="CC-BY-SA-4.0", scope="test")
        pages = [dict(title="عنوان", revisions=[dict(revid=12, timestamp="2024-01-01",
                                                    slots=dict(main=dict(content=raw)))])]
        return dict(schema=1, works=[work]), pages

    def test_partial_marks_tier_b_and_exact_source(self):
        reg, pages = self.witness()
        payload, records, audit, auxiliary = acquire(reg, pages)
        v = records[0]["variants"]
        self.assertEqual(v["licence_tier"], "B")
        self.assertFalse(v["store_eligible"])
        self.assertFalse(v["commercial_training_candidate"])
        self.assertEqual(v["quality"], "source-etext")
        self.assertEqual(len(payload), 1)
        self.assertEqual(len(auxiliary), 3)
        self.assertIn("زَيْدٌ", next(iter(payload.values())).decode())

    def test_unreviewed_markup(self):
        for raw in ("{{unknown}}", "[[link]]", "<ref>note</ref>"):
            with self.assertRaises(ValueError):
                extract(raw)

    def test_pin_and_coverage(self):
        reg, pages = self.witness()
        for key, value in (("sha256", "0"*64), ("rendered_token_sha256", "0"*64),
                           ("marked_words", 1), ("licence", "CC-BY-ND-4.0")):
            changed = copy.deepcopy(reg)
            changed["works"][0][key] = value
            with self.assertRaises(ValueError):
                acquire(changed, pages)
        with self.assertRaises(ValueError):
            acquire(reg, pages + pages)


if __name__ == "__main__":
    unittest.main()
