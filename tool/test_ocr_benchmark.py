import unittest

from ocr_benchmark import benchmark, diagnostics


class OcrBenchmarkTest(unittest.TestCase):
    def test_comparability_and_scripts(self):
        refs = {"a": "ſ.\nἄλφα", "b": "العربية שלום"}
        runs = {"engine": {"a": "s!\nἄλφ", "b": refs["b"]}}
        result = benchmark(refs, runs)["runs"]["engine"]
        self.assertEqual(result["total"]["edits"], 3)
        self.assertEqual(result["total"]["folded_edits"], 2)
        self.assertEqual(result["greek_CER"], 0.25)
        self.assertEqual(result["punctuation_CER"], 1)
        self.assertIsNone(result["footnote_CER"])
        self.assertEqual(result["total"]["long_s"], 1)
        self.assertEqual(result["total"]["predicted_long_s"], 0)

    def test_repeated_reordered_and_missing_lines(self):
        a = "One\nTwo\nThree\n\nOne\nNote"
        b = "Three\nOne\nTwo\nOne\nOther"
        counts, detail = diagnostics(a, b, [[5, 5]])
        self.assertEqual(counts["reordered_lines"], 1)
        self.assertEqual(counts["unmatched_footnote_lines"], 1)
        self.assertEqual(counts["footnote_edits"], 4)
        self.assertEqual(counts["extra_lines"], 1)
        self.assertEqual(detail["unmatched"], [5])

    def test_missing_file_fails_but_empty_output_counts_as_loss(self):
        with self.assertRaises(ValueError):
            benchmark({"a": "one"}, {"engine": {}})
        result = benchmark({"a": "one"}, {"engine": {"a": ""}})["runs"]["engine"]
        self.assertEqual(result["CER"], 1)
        self.assertIsNone(result["greek_CER"])

    def test_bad_labels(self):
        for labels in [{"a": [[0, 1]]}, {"b": [[1, 1]]}, {"a": [[3, 10]]}]:
            with self.assertRaises(ValueError):
                benchmark({"a": "one"}, {"engine": {"a": ""}}, labels)
