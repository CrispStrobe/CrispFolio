import unittest
from pathlib import Path

from review_parallels import MODES, report


def cases():
    for q in ["1", "2"]:
        for m in MODES:
            r = dict(source="a", query=q, target="b", mode=m, expected_refs=["A", "B"],
                     tagged_targets=["B"], control_refs=["C"], references=["D", "B", "C"])
            if q == "2" and m == "lemma":
                r["skipped"] = "untagged"
            yield r


class ReviewTest(unittest.TestCase):
    def test_partial_coverage_and_review(self):
        result = report(cases())
        lemma = result["summary"][-1]
        self.assertEqual(lemma["coverage"], 0.5)
        self.assertEqual(lemma["partial_lemma_targets"], 1)
        self.assertEqual(lemma["control_hits"], 1)
        self.assertEqual(lemma["mrr_at_10"], 0.5)
        self.assertEqual(lemma["recall_at_10"], 0.5)
        self.assertEqual(lemma["known_precision_at_10"], 0.1)
        self.assertEqual([x["label"] for x in result["review"][:2]], ["unjudged", "control"])

    def test_no_evaluated_rows_is_not_zero_accuracy(self):
        rows = list(cases())
        rows[3]["skipped"] = "missing"
        self.assertIsNone(report(rows)["summary"][-1]["recall_at_10"])

    def test_reject_incomplete_duplicate_or_overlapping_rows(self):
        rows = list(cases())
        for invalid in [[], rows[:-1], rows + rows, [dict(rows[0], control_refs=["A"])] + rows[1:]]:
            with self.assertRaises(ValueError):
                report(invalid)

    def test_edition_provenance_and_label_drift(self):
        rows = [dict(row, source_revision="abc", target_edition="Printed") for row in cases()]
        self.assertEqual(report(rows)["editions"]["a"]["revision"], "abc")
        self.assertEqual(report(rows)["editions"]["b"]["edition"], "Printed")
        for change in (dict(source_revision="xyz"), dict(expected_refs=["C"])):
            with self.assertRaises(ValueError):
                report([*rows[:-1], dict(rows[-1], **change)])

    def test_checked_in_labels(self):
        root = Path(__file__).resolve().parents[1] / "packages/folio_tools/tool"
        for name, count in [("parallel_cases.tsv", 10), ("parallel_augustine.tsv", 2)]:
            data = (root / name).read_text(encoding="utf-8").splitlines()
            rows = [line.split("\t") for line in data if line and not line.startswith("#")]
            self.assertEqual(len(rows), count)
            self.assertEqual(len({tuple(row[:3]) for row in rows}), count)
            for source, query, target, gold, controls in rows:
                self.assertTrue(all([source, query, target, gold, controls]))
                self.assertTrue(set(gold.split(",")).isdisjoint(controls.split(",")))
