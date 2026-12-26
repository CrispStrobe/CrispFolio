import tempfile
import unittest
from pathlib import Path

from benchmark import cap_candidates, load_examples, metrics, reading_key


class BenchmarkTest(unittest.TestCase):
    def test_imported_references_are_namespaced_and_cannot_train(self):
        passages = {"reference/verse/1": {"tokens": [{"word": "كتب", "candidates": []}]}}
        with tempfile.TemporaryDirectory() as directory:
            labels = Path(directory) / "labels.tsv"
            template = "split\tref\ttoken\tword\treading\n{}\t1\t0\tكتب\tكَتَبَ\n"
            labels.write_text(template.format("test"), encoding="utf-8")
            row, = load_examples(labels, passages, reference="verse")
            self.assertEqual(row[:2], ("reference/verse", ("reference/verse/1", 0)))

            labels.write_text(template.format("train"), encoding="utf-8")
            with self.assertRaisesRegex(ValueError, "invalid split"):
                load_examples(labels, passages, reference="verse")

    def test_reading_key_preserves_final_mood_and_hamza(self):
        self.assertEqual(reading_key("الْحَقّ"), reading_key("الحَقّ"))
        self.assertEqual(reading_key("صَغِيراً"), reading_key("صَغِيرًا"))
        self.assertNotEqual(reading_key("يَعْمَلْ"), reading_key("يَعْمَل"))
        self.assertNotEqual(reading_key("أَمَل"), reading_key("اَمَل"))
        self.assertNotEqual(reading_key("الحَقّ"), reading_key("الحَق"))

    def test_cutoff_changes_only_the_requested_split(self):
        candidates = [{"diac": "يَعْمَلُ"}, {"diac": "يَعْمَلْ"}]
        train = ("train", ("1", 0), "يعمل", [1], candidates)
        held_out = ("test", ("2", 0), "يعمل", [1], candidates)
        limited = cap_candidates([train, held_out], 1, {"train"})
        self.assertEqual(limited[0][3:], ([], candidates[:1]))
        self.assertEqual(limited[1], held_out)

    def test_analysis_rank_counts_repeat_readings_separately(self):
        candidates = [
            {"diac": "يَعْمَلُ"},
            {"diac": "يَعْمَلُ", "root": "other"},
            {"diac": "يَعْمَلْ"},
        ]
        rows = [("test", ("1", 0), "يعمل", [2], candidates)]
        result = metrics(rows, {})
        self.assertEqual(result["analysis_mrr"], 1 / 3)
        self.assertEqual(result["reading_mrr"], 1 / 2)

    def test_invalid_gold_rows_and_overlap_are_rejected(self):
        passages = {"1": {"tokens": [{"word": "كتب", "candidates": []}]}}

        def write(path, *rows):
            path.write_text("split\tref\ttoken\tword\treading\n" + "\n".join(rows), encoding="utf-8")

        with tempfile.TemporaryDirectory() as directory:
            labels = Path(directory) / "labels.tsv"
            write(labels, "train\t1\t-1\tكتب\tكَتَبَ")
            with self.assertRaisesRegex(ValueError, "offset"):
                load_examples(labels, passages)
            write(labels, "train\t1\t0\tكتب\t")
            with self.assertRaisesRegex(ValueError, "Empty"):
                load_examples(labels, passages)
            passages["1"]["tokens"].append(passages["1"]["tokens"][0])
            write(labels, "train\t1\t0\tكتب\tكَتَبَ", "test\t1\t1\tكتب\tكَتَبَ")
            with self.assertRaisesRegex(ValueError, "separate passages"):
                load_examples(labels, passages)


if __name__ == "__main__":
    unittest.main()
