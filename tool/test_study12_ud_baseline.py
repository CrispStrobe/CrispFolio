import hashlib
import unittest

from study12_ud_baseline import aligned_rows, compare, feature_counts, freeze_sample, mask_gold


GOLD = (
    "# sent_id = a\n"
    "1\tamat\tamo\tVERB\tV\tMood=Ind|Person=3\t0\troot\t_\t_\n"
    "2\tDeum\tdeus\tNOUN\tN\tCase=Acc\t1\tobj\t_\tSpaceAfter=No\n\n"
)


class Study12Test(unittest.TestCase):
    def test_mask_without_gold_or_misc(self):
        masked = mask_gold(GOLD)
        self.assertIn("1\tamat\t_\t_\t_\t_\t_\t_\t_\t_", masked)
        self.assertNotIn("amo", masked)
        self.assertNotIn("SpaceAfter", masked)
        self.assertEqual(len(list(aligned_rows(GOLD, masked))), 2)

    def test_truncated_and_changed_predictions_rejected(self):
        for prediction in (GOLD.split("2\tDeum")[0] + "\n", GOLD.replace("Deum", "Dei")):
            with self.assertRaises(ValueError):
                feature_counts(GOLD, prediction)

    def test_feature_pair_micro_f1_includes_disputed_value(self):
        result = feature_counts(GOLD, GOLD.replace("Case=Acc", "Case=Nom"))
        self.assertEqual(result["gold"], 3)
        self.assertEqual(result["predicted"], 3)
        self.assertEqual(result["correct"], 2)
        self.assertAlmostEqual(result["f1_pct"], 200 / 3)

    def test_source_sample_digest_and_ids(self):
        raw = GOLD.encode()
        sha = hashlib.sha256(raw).hexdigest()
        spec = {
            "source_sha256": sha, "sample_sha256": sha, "sentence_ids": ["a"],
            "tokens": 2, "source_sentences": 1, "eligible_sentences": 1,
            "excluded_sentences": {},
        }
        self.assertEqual(freeze_sample(raw, spec), raw)
        with self.assertRaises(ValueError):
            freeze_sample(raw, {**spec, "sentence_ids": ["other"]})
        with self.assertRaises(ValueError):
            freeze_sample(raw.replace(b"amo", b"amo2"), spec)

    def test_mismatch_with_unchanged_denominators_fails(self):
        score = {"gold": 2, "predicted": 2, "correct": 2, "aligned": 2,
                 "f1_pct": 100.0, "aligned_accuracy_pct": 100.0}
        official = {key: dict(score) for key in ("Tokens", "Words", "UPOS", "Lemmas", "UAS", "LAS")}
        official["Sentences"] = dict(score, gold=1, predicted=1, correct=1, aligned=1)
        folio = {
            "gold_tokens": 2, "predicted_tokens": 2, "evaluated_tokens": 2,
            "alignment": {
                "mode": "pretokenized", "text_matches": True, "aligned_tokens": 2,
                "gold_sentences": 1, "predicted_sentences": 1, "aligned_sentences": 1,
                "sentence_f1_pct": 100.0, "tokenization_f1_pct": 100.0,
            },
            "scored_counts": {
                "upos": 2, "lemma": 2, "uas": 2, "las": 2,
                "morph_gold_features": 3, "morph_predicted_features": 3, "morph_correct_features": 3,
            },
            "metrics_pct": {key: 100.0 for key in ("upos", "lemma", "uas", "las", "morph_f1")},
        }
        morph = feature_counts(GOLD, GOLD)
        checks = compare(folio, official, morph, 0.0051)
        self.assertTrue(all(c["passed"] for c in checks))
        folio["metrics_pct"]["las"] = 50.0
        failures = [c for c in compare(folio, official, morph, 0.0051) if not c["passed"]]
        self.assertEqual([c["metric"] for c in failures], ["las_pct"])
        self.assertEqual((failures[0]["expected"], failures[0]["observed"]), (100.0, 50.0))


if __name__ == "__main__":
    unittest.main()
