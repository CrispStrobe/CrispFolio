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
    def test_asymmetric_alignment_accounts_for_every_passage(self):
        item = dict(chars=20, concepts=set(), norms=set(), numbers=set())
        for n, m in [(1, 160), (160, 1)]:
            beads = ap.monotone_bead_dp([item] * n, [item] * m, 1.0)
            self.assertEqual([i for a, _, _ in beads for i in a], list(range(n)))
            self.assertEqual([j for _, b, _ in beads for j in b], list(range(m)))
            self.assertTrue(any(a and b for a, b, _ in beads))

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

    def test_csls_removes_anisotropy_and_locks_omission(self):
        # Simulate E5 anisotropy: every vector shares a huge constant component [0.9, ...],
        # plus small orthogonal semantic signal; target inserts an extra unmatched paragraph at index 1.
        import math

        def vec(slot: int) -> list[float]:
            v = [0.9] + [0.0] * 6
            v[slot] = 0.43589
            norm = math.sqrt(sum(x * x for x in v))
            return [x / norm for x in v]

        vecs_a = [vec(1), vec(2), vec(3), vec(4)]
        vecs_b = [vec(1), vec(5), vec(2), vec(3), vec(4)]  # slot 5 at index 1 is unmatched insertion
        raw, csls = ap.compute_csls_matrix(vecs_a, vecs_b, k=3)
        # Raw cosines are all high (~0.81), while CSLS separates true matches sharply positive
        self.assertGreater(raw[0][1], 0.78)
        self.assertGreater(csls[0][0], csls[0][1] + 1.0)
        self.assertGreater(csls[1][2], csls[1][1] + 1.0)

        items_a = [{"chars": 100, "concepts": set(), "numbers": set(), "norms": set()} for _ in range(4)]
        items_b = [{"chars": 100, "concepts": set(), "numbers": set(), "norms": set()} for _ in range(5)]
        beads = ap.monotone_bead_dp(items_a, items_b, ratio=1.0, vecs_a=vecs_a, vecs_b=vecs_b)
        pairs = [(sa, sb) for sa, sb, _ in beads]
        # Must isolate unmatched insertion at b=1 (0:1) rather than shifting a=1..3!
        self.assertIn(([0], [0]), pairs)
        self.assertIn(([1], [2]), pairs)
        self.assertIn(([2], [3]), pairs)
        self.assertIn(([3], [4]), pairs)

    def test_structural_ref_anchors_lock_and_preserve_omissions(self):
        # Structural section-XXXX refs must lock directly and preserve a 0:1 gap
        src_feats = [
            {"ref": "section-1", "chars": 80, "concepts": set(), "numbers": set(), "norms": set()},
            {"ref": "section-2", "chars": 80, "concepts": set(), "numbers": set(), "norms": set()},
            {"ref": "section-3", "chars": 80, "concepts": set(), "numbers": set(), "norms": set()},
        ]
        tgt_feats = [
            {"ref": "section-1", "chars": 80, "concepts": set(), "numbers": set(), "norms": set()},
            {"ref": "section-extra", "chars": 80, "concepts": set(), "numbers": set(), "norms": set()},
            {"ref": "section-2", "chars": 80, "concepts": set(), "numbers": set(), "norms": set()},
            {"ref": "section-3", "chars": 80, "concepts": set(), "numbers": set(), "norms": set()},
        ]
        beads = ap._align_by_structural_refs(src_feats, tgt_feats)
        self.assertIsNotNone(beads)
        self.assertEqual(
            [(sa, sb) for sa, sb, _ in beads],
            [([0], [0]), ([], [1]), ([1], [2]), ([2], [3])],
        )

        # Plain sequential 1..N refs must NOT trigger structural lock (fall back to CSLS DP)
        plain_src = [{"ref": str(i + 1), "chars": 50} for i in range(5)]
        plain_tgt = [{"ref": str(i + 1), "chars": 50} for i in range(5)]
        self.assertIsNone(ap._align_by_structural_refs(plain_src, plain_tgt))

    def test_coalesce_to_target_count_preserves_coverage_and_order(self):
        # Simulate 1:8 asymmetric granularity (15 coarse chapters vs 120 fine paragraphs)
        coarse = [
            {
                "ref": str(i + 1),
                "chars": 800,
                "concepts": {f"c{i}"},
                "numbers": {str(i + 1)},
                "norms": {f"word{i}"},
                "text": f"chapter {i + 1} " + "alpha " * 20,
            }
            for i in range(15)
        ]
        fine = [
            {
                "ref": str(j + 1),
                "chars": 100,
                "concepts": {f"c{j // 8}"},
                "numbers": {str(j // 8 + 1)} if j % 8 == 0 else set(),
                "norms": {f"word{j // 8}"},
                "text": f"para {j + 1} " + "beta " * 3,
            }
            for j in range(120)
        ]
        merged, groups = ap._coalesce_to_target_count(fine, coarse)
        self.assertEqual(len(merged), 15)
        self.assertEqual([idx for g in groups for idx in g], list(range(120)))
        self.assertTrue(all(len(g) == 8 for g in groups))

        # Full end-to-end align_packs check with asymmetric 15 vs 120 passages
        src = {
            "info": {"id": "plotinus.grc", "language": "grc", "revision": "r1", "tokenCount": 300},
            "passages": [
                {
                    "ref": str(i + 1),
                    "tokens": [f"chapter{i + 1}", "νοῦς", "ψυχή", "ὄν"] * 5,
                    "after": [" "] * 19 + ["."],
                }
                for i in range(15)
            ],
        }
        tgt = {
            "info": {"id": "plotinus.en", "language": "en", "revision": "r2", "tokenCount": 360},
            "passages": [
                {
                    "ref": str(j + 1),
                    "tokens": [f"chapter{j // 8 + 1}", "intellect", "soul"],
                    "after": [" ", " ", "."],
                }
                for j in range(120)
            ],
        }
        doc, receipt = ap.align_packs(src, tgt, ap.TerminologyIndex(None), ap.DenseEncoder("none"))
        self.assertEqual(receipt["coalescedSide"], "target")
        self.assertEqual(receipt["paragraphUnitsAligned"], 15)
        self.assertEqual(receipt["paragraphUnitsUnaligned"], 0)
        p_units = [u for u in doc["units"] if u["granularity"] == "paragraph"]
        covered_tgt = [s["ref"] for u in p_units for s in u["target"]]
        self.assertEqual(covered_tgt, [str(j + 1) for j in range(120)])

    def test_gmh_stemming_and_anchored_sections(self) -> None:
        self.assertTrue(ap.is_stopword("daz", "gmh"))
        self.assertEqual(ap.stem_token("abegescheidenheit", "gmh"), "abegescheiden")
        src = {
            "info": {"id": "eckhart.gmh", "language": "gmh", "revision": "r1", "tokenCount": 12},
            "passages": [
                {"ref": "1", "tokens": ["Unmatched", "sermon", "intro"], "after": [" ", " ", "."]},
                {"ref": "2", "tokens": ["Diu", "sêle", "ist", "ein", "bilde", "gotes"], "after": [" ", " ", " ", " ", " ", "."]},
                {"ref": "3", "tokens": ["Von", "der", "wârheit"], "after": [" ", " ", "."]},
            ],
        }
        tgt = {
            "info": {"id": "eckhart.de", "language": "de", "revision": "r2", "tokenCount": 9},
            "passages": [
                {"ref": "1", "tokens": ["Die", "Seele", "ist", "ein", "Bild", "Gottes"], "after": [" ", " ", " ", " ", " ", "."]},
                {"ref": "2", "tokens": ["Von", "der", "Wahrheit"], "after": [" ", " ", "."]},
            ],
        }
        doc, receipt = ap.align_packs(
            src,
            tgt,
            ap.TerminologyIndex(None),
            ap.DenseEncoder("none"),
            anchored_sections=[([1, 2], [0, 1])],
        )
        self.assertEqual(receipt["paragraphUnitsAligned"], 2)
        self.assertEqual(receipt["paragraphUnitsUnaligned"], 1)
        p_units = [u for u in doc["units"] if u["granularity"] == "paragraph"]
        unmatched = [u for u in p_units if u["source"] == [{"ref": "1"}]]
        self.assertEqual(len(unmatched), 1)
        self.assertEqual(unmatched[0]["target"], [])


if __name__ == "__main__":
    unittest.main()
