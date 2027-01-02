import unittest

from salamanca_score import score_boundaries, score_expansions


class SalamancaScoreTest(unittest.TestCase):
    def test_expansion_keeps_ordinary_word_changes_separate(self):
        row = {
            "id": "contraction",
            "text": "videt aīam cupidam",
            "spans": [{"start": 6, "end": 11, "abbr": "aīam", "expan": "animam"}],
        }
        result = score_expansions(
            {"abbreviations": [row]}, {"contraction": "videt animam cupidae"}
        )
        self.assertEqual(1, result["counts"]["exact"])
        self.assertEqual(1, result["counts"]["ordinary_tokens_changed"])
        self.assertEqual(1, result["counts"]["lines_with_outside_edits"])

    def test_unmarked_scope_excludes_explicit_division_signs(self):
        rows = [
            {"id": "printed-mark", "marked": True, "join": True},
            {"id": "unmarked-split", "marked": False, "join": True},
            {"id": "word-break", "marked": False, "join": False},
        ]
        result = score_boundaries(
            rows, {"printed-mark": True, "unmarked-split": False, "word-break": True}
        )
        self.assertEqual({"tp": 1, "fp": 1, "fn": 1, "tn": 0}, result["all"])
        self.assertEqual({"tp": 0, "fp": 1, "fn": 1, "tn": 0}, result["unmarked"])


if __name__ == "__main__":
    unittest.main()
