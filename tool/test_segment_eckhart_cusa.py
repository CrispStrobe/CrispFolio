#!/usr/bin/env python3
"""Unit tests for deterministic Eckhart & Cusa structural segmentation (EC-02)."""
import unittest

from tool.segment_eckhart_cusa import (
    audit_scharpff_1862,
    load_concordance,
    ocr_cleanliness_metrics,
    roman_to_int,
    segment_badius_1514,
    segment_pfeiffer_1857,
)


class SegmentEckhartCusaTest(unittest.TestCase):
    def test_roman_numeral_parsing(self):
        self.assertEqual(roman_to_int("I"), 1)
        self.assertEqual(roman_to_int("IX"), 9)
        self.assertEqual(roman_to_int("LXXXVII"), 87)
        self.assertEqual(roman_to_int("CX"), 110)
        self.assertIsNone(roman_to_int("XYZ"))

    def test_pfeiffer_segmentation_separates_divisions_and_links_concordance(self):
        sample = "\n".join([
            "Vorrede des Herausgebers (modern German preface)",
            "PREDIGTEN.",
            "I.",
            "Dum medium silentium tenerent omnia. Daz wort sprichet der wise man.",
            "VI.",
            "Intravit Iesus in templum. Wir lesen in dem heiligen ewangelio.",
            "LXXXVII.",
            "Beati pauperes spiritu. Diu selicheit tet uf irn munt.",
            "TRACTATE.",
            "I. Von der geburt des ewigen wortes.",
            "SPRÜCHE.",
            "1. Diz ist meister Eckehart.",
            "LIBER POSITIONUM.",
            "1. Diz ist als ob ein junger vragete.",
        ])
        conc = load_concordance()
        res = segment_pfeiffer_1857(sample, conc)
        self.assertEqual(set(res["divisions"].keys()), {
            "editorial_frontmatter", "predigten", "tractate", "sprueche", "liber_positionum",
        })
        self.assertEqual(res["sermons_detected"], 3)
        by_pf = {s["pfeiffer"]: s for s in res["sermons"]}
        self.assertEqual(by_pf["1"]["dw"], "101")
        self.assertEqual(by_pf["6"]["dw"], "1")
        self.assertEqual(by_pf["87"]["dw"], "52")
        self.assertNotIn("Vorrede", res["divisions"]["predigten"]["text"])

    def test_badius_segmentation_handles_short_synthetic_gracefully_and_normalizes_long_s(self):
        lines = ["header"] * 1263 + [
            "DE DOCTA IGNORANTIA, LIBER. FO.",
            "Quoniam ſapientia omnibus deſiderabilis eſt.",
        ]
        raw = "\n".join(lines)
        res_raw = segment_badius_1514(raw, normalize_long_s=False)
        res_norm = segment_badius_1514(raw, normalize_long_s=True)
        self.assertEqual(res_raw["treatise_count"], 1)
        self.assertEqual(res_raw["treatises"][0]["slug"], "de-docta-ignorantia")
        self.assertIn("ſapientia", res_raw["treatises"][0]["text"])
        self.assertIn("sapientia", res_norm["treatises"][0]["text"])

    def test_scharpff_audit_flags_noisy_fraktur_honestly(self):
        noisy = "Don der Wiſſenſchaft des Ni a EG OR Er 6462417 ^ugen | wefe"
        clean = "Von der belehrten Unwissenheit. Erstes Buch. Erstes Kapitel."
        self.assertTrue(audit_scharpff_1862(noisy)["after_long_s_normalization"]["needs_reocr"])
        self.assertFalse(audit_scharpff_1862(clean)["after_long_s_normalization"]["needs_reocr"])
        self.assertGreater(ocr_cleanliness_metrics(clean)["alpha_ratio"], 0.85)


if __name__ == "__main__":
    unittest.main()
