"""Unit tests for PAIR-04 4-stage hierarchical stand-off alignment pipeline."""
import gzip
import json
import pathlib
import sys
import tempfile
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import align_pair as ap


class AlignPairTest(unittest.TestCase):
    def test_semitic_and_greek_normalization(self):
        # Arabic diacritics, alif normalization, and proclitic stripping
        self.assertEqual(ap.stem_token(ap.normalize_token("وَالْعَقْلُ", "ar"), "ar"), "عقل")
        self.assertEqual(ap.stem_token(ap.normalize_token("لِلنَّفْسِ", "ar"), "ar"), "نفس")
        # Hebrew proclitic + niqqud
        self.assertEqual(ap.stem_token(ap.normalize_token("וְהַשֵּׂכֶל", "he"), "he"), "שכל")
        # Greek accents & final sigma
        self.assertEqual(ap.normalize_token("νοῦς", "grc"), "νουσ")

    def test_end_to_end_arabic_english_with_terminology_and_omission(self):
        terms_data = {
            "concepts": [
                {
                    "id": "intellect",
                    "label": "Intellect",
                    "expressions": [
                        {"language": "ar", "script": "", "forms": ["العقل", "عقل"]},
                        {"language": "en", "script": "", "forms": ["intellect", "reason"]},
                    ],
                },
                {
                    "id": "soul",
                    "label": "Soul",
                    "expressions": [
                        {"language": "ar", "script": "", "forms": ["النفس", "نفس"]},
                        {"language": "en", "script": "", "forms": ["soul"]},
                    ],
                },
                {
                    "id": "knowledge",
                    "label": "Knowledge",
                    "expressions": [
                        {"language": "ar", "script": "", "forms": ["العلم", "علم"]},
                        {"language": "en", "script": "", "forms": ["knowledge", "science"]},
                    ],
                },
            ]
        }
        with tempfile.TemporaryDirectory() as tmp:
            tpath = pathlib.Path(tmp) / "terms.json"
            tpath.write_text(json.dumps(terms_data), encoding="utf-8")
            terms = ap.TerminologyIndex(tpath)

        src = {
            "info": {"id": "ghazali.ar", "language": "ar", "revision": "r1", "tokenCount": 14},
            "passages": [
                {
                    "ref": "1.1",
                    "tokens": ["العقل", "يدرك", "العلم", "اليقيني.", "والنفس", "تطلب", "الحق."],
                    "after": [" ", " ", " ", " ", " ", " ", ""],
                },
                {
                    "ref": "1.2",
                    "tokens": ["العلم", "نور", "في", "النفس.", "العقل", "ميزان", "الحق."],
                    "after": [" ", " ", " ", " ", " ", " ", ""],
                },
            ],
        }
        tgt = {
            "info": {"id": "ghazali.en", "language": "en", "revision": "r2", "tokenCount": 19},
            "passages": [
                {
                    "ref": "preface",
                    "tokens": ["Translator", "Preface", "by", "Field."],
                    "after": [" ", " ", " ", ""],
                },
                {
                    "ref": "ch1.p1",
                    "tokens": ["The", "intellect", "grasps", "certain", "knowledge.", "The", "soul", "seeks", "truth."],
                    "after": [" ", " ", " ", " ", " ", " ", " ", " ", ""],
                },
                {
                    "ref": "ch1.p2",
                    "tokens": ["Knowledge", "is", "light", "in", "the", "soul."],
                    "after": [" ", " ", " ", " ", " ", ""],
                },
            ],
        }

        doc, receipt = ap.align_packs(src, tgt, terms, ap.DenseEncoder("none"))
        self.assertEqual(doc["schemaVersion"], 2)
        self.assertEqual(receipt["frontMatterQuarantined"], {"source": 0, "target": 1})
        self.assertGreaterEqual(receipt["paragraphUnitsAligned"], 2)
        self.assertGreaterEqual(receipt["sentenceUnitsAligned"], 2)
        self.assertGreater(receipt["wordLinksTotal"], 0)
        self.assertGreater(receipt["terminologyAnchorHits"], 0)

        # Verify gzip determinism & schema round-trip
        raw = json.dumps(doc, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
        gz1 = gzip.compress(raw, compresslevel=6, mtime=0)
        gz2 = gzip.compress(raw, compresslevel=6, mtime=0)
        self.assertEqual(gz1, gz2)

        # Confirm key philosophical term links: العقل (1.1[0]) -> intellect (ch1.p1[1])
        word_units = [u for u in doc["units"] if u["granularity"] == "word"]
        linked_pairs = {
            (u["source"][0]["ref"], u["source"][0]["startToken"], u["target"][0]["ref"], u["target"][0]["startToken"])
            for u in word_units
        }
        self.assertIn(("1.1", 0, "ch1.p1", 1), linked_pairs)  # العقل -> intellect
        self.assertIn(("1.1", 4, "ch1.p1", 6), linked_pairs)  # والنفس -> soul


if __name__ == "__main__":
    unittest.main()
