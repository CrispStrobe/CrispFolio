import unittest

from recommend import examples, suggestions


class RecommendationTest(unittest.TestCase):
    def test_native_ranking_maps_back_to_original_pack_indices(self):
        def candidate(form, order):
            return {"diac": form, "modernOrder": order, "nativeRank": 0, "contextScore": 0.1}

        candidates = [candidate("الحَمْدُ", 4), candidate("الحَمْدِ", 2), candidate("أَلِحمدٍ", 0)]
        passages = {"1": {"tokens": [
            {"word": "الحمد", "candidates": candidates},
            {"word": "الحَمْد", "candidates": candidates},
            {"word": "الحق", "candidates": []},
        ]}}
        rows, offsets = examples(passages)
        self.assertEqual(len(rows), 2)
        self.assertEqual(rows[0][4][0]["diac"], "أَلِحمدٍ")
        predictions = {("1", 0): [0, 1, 2], ("1", 1): [1]}
        self.assertEqual(suggestions(passages, offsets, predictions), [[1, None, None]])

    def test_missing_native_features_rejected(self):
        with self.assertRaisesRegex(ValueError, "all-candidates"):
            examples({"1": {"tokens": [{"word": "كتب", "candidates": [{"diac": "كَتَبَ"}]}]}})
