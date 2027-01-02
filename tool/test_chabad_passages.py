"""Offline checks for the reviewed Chabad passage candidate lists."""
import json
import unittest

import audit_chabad_passages as audit


class ChabadPassageTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.review = json.loads((audit.TOOL / "chabad_passage_review.json").read_bytes())

    def test_sparse_english_only(self):
        torah = self.review["torah_ohr"]
        self.assertEqual(torah["candidates"], list(audit.TORAH_REFS))
        self.assertEqual(len(set(audit.TORAH_REFS)), 46)
        self.assertEqual(sum(r["count"] for r in torah["held"].values()), 146)
        self.assertIn("Bereshit.2.23", audit.TORAH_REFS)
        for ref in ("Bereshit.2.22", "Vayeshev.1.15", "Vayechi.4.1", "Lech Lecha.6.1", "Vaera.1.8"):
            self.assertNotIn(ref, audit.TORAH_REFS)
        self.assertEqual(self.review["edition_sha256"], audit.DIGESTS)

    def test_explicit_ranges_and_singletons(self):
        spans = self.review["derekh"]["spans"]
        self.assertEqual(len(spans), 29)
        self.assertEqual(len(set(x["kehot"] for x in spans)), len(spans))
        self.assertEqual(len(set(k for _, block in audit.DEREKH_SPANS for k in block)), 101)
        self.assertEqual([(k, v[0], v[-1], len(v)) for k, v in audit.DEREKH_SPANS],
                         [(x["kehot"], x["wiki_first"], x["wiki_last"], x["paragraphs"]) for x in spans])
        singles = [(x["kehot"], x["wiki_first"]) for x in spans if x["paragraphs"] == 1]
        self.assertEqual(singles, list(audit.DEREKH_SINGLETONS))
        self.assertEqual(len(singles), 11)
        for row in spans:
            a, b = row["kehot_letters"], row["wiki_letters"]
            self.assertGreaterEqual(row["ordered_letters"], .98 * min(a, b))
            self.assertGreaterEqual(2 * row["ordered_letters"], .87 * (a + b))

    def test_order_and_letter_normalization(self):
        self.assertEqual(audit.letters("מֶלֶךְ"), "מלכ")
        self.assertEqual(audit.lcs("אבג", "אבבג"), 3)
        self.assertEqual(audit.lcs("אבג", "גבא"), 1)
        self.assertEqual(audit.lcs("", "גבא"), 0)

    def test_duplicate_or_empty_evidence_is_rejected(self):
        sources = {key: "מקור" for key in audit.TORAH_REFS}
        duplicates = {key: "Repeated passage" for key in audit.TORAH_REFS}
        with self.assertRaisesRegex(ValueError, "ambiguous"):
            audit.compare_torah(sources, duplicates)
        key, span = audit.DEREKH_SPANS[0]
        with self.assertRaisesRegex(ValueError, "weak"):
            audit.compare_derekh({key: "שורה"}, dict.fromkeys(span, "שורה"))


if __name__ == "__main__":
    unittest.main()
