import unittest

from ocr_benchmark import benchmark, diagnostics, layout_coverage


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

    def test_reflowed_text_has_no_physical_line_scores(self):
        refs = {"a": "Body.\nNote ſ"}
        runs = {"page": {"a": "Body. Note ſ"}, "lines": refs}
        scores = benchmark(refs, runs, {"a": [[2, 2]]}, reflowed=["page"])["runs"]
        self.assertEqual(scores["page"]["CER"], 0)
        self.assertEqual(scores["page"]["total"]["predicted_long_s"], 1)
        self.assertIsNone(scores["page"]["alignment"])
        self.assertIsNone(scores["page"]["footnote_CER"])
        self.assertNotIn("unmatched_lines", scores["page"]["total"])
        self.assertEqual(scores["lines"]["footnote_CER"], 0)
        with self.assertRaises(ValueError):
            benchmark(refs, runs, reflowed=["typo"])

    def test_bad_labels(self):
        for labels in [{"a": [[0, 1]]}, {"b": [[1, 1]]}, {"a": [[3, 10]]}]:
            with self.assertRaises(ValueError):
                benchmark({"a": "one"}, {"engine": {"a": ""}}, labels)

    def test_layout_uses_strongest_region_and_checks_scan(self):
        size = dict(width=30, height=50)
        original = dict(sha256='abc', ocr=dict(**size, lines=[
            dict(text='Body', bbox=[0, 0, 20, 10]),
            dict(text='Note', bbox=[0, 30, 20, 40]),
        ]))
        receipt = dict(identity=dict(image='abc'), page=dict(**size, regions=[
            dict(type='text', bbox=[0, 20, 30, 50], score=.6),
            dict(type='list_item', bbox=[0, 20, 30, 50], score=.9),
        ]))
        counts = layout_coverage('Body\nNote', original, receipt, [[2, 2]])
        self.assertEqual(counts['covered'], 1)
        self.assertEqual(counts['note_labels'], dict(list_item=1))
        original['sha256'] = 'another'
        with self.assertRaises(ValueError):
            layout_coverage('Body\nNote', original, receipt, [])
