"""Unit tests for EC-04 Wave 3 2-pass oracle-guarded medieval HTR pipeline."""
from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import htr_oracle_guard as hog


class HtrOracleGuardTest(unittest.TestCase):
    def test_medieval_latin_normalization(self) -> None:
        self.assertEqual(
            hog.normalize_medieval("Utrum in Deo ſit idem eſſe et intelligere.", "la"),
            hog.normalize_medieval("Vtrum in Deo sit idem esse et intelligere", "la"),
        )
        self.assertEqual(
            hog.normalize_medieval("gracia et iusticia", "la"),
            hog.normalize_medieval("gratia et justitia", "la"),
        )

    def test_four_way_triage_and_anti_hallucination_audit(self) -> None:
        oracle = (
            "Utrum in Deo sit idem esse et intelligere. "
            "Respondeo dicendum quod in Deo intelligere est fundamentum ipsius esse. "
            "Secundo probatur per auctoritatem Dionysii de divinis nominibus. "
            "Tertio quia omne quod est in causa eminenter existit."
        )
        pass1 = [
            {
                "id": "f116v",
                "lines": [
                    # Clean training seed: high conf, engines agree, matches oracle (only medieval u/v + long-s)
                    {
                        "id": "l1",
                        "text": "Vtrum in Deo ſit idem eſſe et intelligere",
                        "alternative": "Utrum in Deo sit idem esse et intelligere",
                        "min_character_confidence": 0.92,
                    },
                    # OCR error candidate: low conf + engines disagree
                    {
                        "id": "l2",
                        "text": "Rnspondeo dicnndum qnod in Deo intlligere est fnndamentum ipsius esse",
                        "alternative": "Respondeo dicendum quod in Deo intelligere est fundamentum ipsius esse",
                        "min_character_confidence": 0.42,
                    },
                    # Paleographical variant candidate: BOTH engines high-conf & agree on "Augustini" instead of "Dionysii"!
                    {
                        "id": "l3",
                        "text": "Secundo probatur per auctoritatem Augustini de divinis nominibus",
                        "alternative": "Secundo probatur per auctoritatem Augustini de divinis nominibus",
                        "min_character_confidence": 0.91,
                    },
                    # Unaligned marginal rubric
                    {
                        "id": "l4",
                        "text": "Nota bene de questione parisiensi magistri echardi",
                        "alternative": "Nota bene de questione parisiensi magistri echardi",
                        "min_character_confidence": 0.88,
                    },
                ],
            }
        ]
        tri = hog.triage_pass1(pass1, oracle, lang="la")
        by_id = {r["line_id"]: r for r in tri["records"]}

        self.assertEqual(by_id["l1"]["bucket"], "clean_training_seed")
        # Must preserve manuscript spelling (long-s / Vtrum), never overwrite with oracle text
        self.assertEqual(by_id["l1"]["training_target"], "Vtrum in Deo ſit idem eſſe et intelligere")

        self.assertEqual(by_id["l2"]["bucket"], "ocr_error_candidate")
        self.assertIsNone(by_id["l2"]["training_target"])

        self.assertEqual(by_id["l3"]["bucket"], "paleographical_variant_candidate")
        self.assertIsNone(by_id["l3"]["training_target"])

        self.assertEqual(by_id["l4"]["bucket"], "unaligned_or_marginalia")

        # Good Pass 2: fixes OCR error l2 while preserving genuine variant l3 ("Augustini")
        pass2_good = [
            {
                "id": "f116v",
                "lines": [
                    {"id": "l1", "text": "Vtrum in Deo ſit idem eſſe et intelligere"},
                    {"id": "l2", "text": "Respondeo dicendum quod in Deo intelligere est fundamentum ipsius esse"},
                    {"id": "l3", "text": "Secundo probatur per auctoritatem Augustini de divinis nominibus"},
                ],
            }
        ]
        audit_good = hog.compare_passes(tri, pass2_good, lang="la")
        self.assertTrue(audit_good["anti_hallucination_passed"])
        self.assertEqual(audit_good["variants_preserved"], 1)
        self.assertLess(audit_good["heldout_pass2_mean_cer"], audit_good["heldout_pass1_mean_cer"])

        # Bad Pass 2: silently hallucinates oracle "Dionysii" over genuine witness reading "Augustini"
        pass2_hallucinated = [
            {
                "id": "f116v",
                "lines": [
                    {"id": "l2", "text": "Respondeo dicendum quod in Deo intelligere est fundamentum ipsius esse"},
                    {"id": "l3", "text": "Secundo probatur per auctoritatem Dionysii de divinis nominibus"},
                ],
            }
        ]
        audit_bad = hog.compare_passes(tri, pass2_hallucinated, lang="la")
        self.assertFalse(audit_bad["anti_hallucination_passed"])
        self.assertEqual(len(audit_bad["variants_shifted_toward_oracle"]), 1)


if __name__ == "__main__":
    unittest.main()
