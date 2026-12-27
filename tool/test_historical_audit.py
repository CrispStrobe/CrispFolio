import tempfile
from pathlib import Path
import unittest

from historical_audit import compare_drafts, sequence_flags, distance, flags, score


class AuditTest(unittest.TestCase):
    def test_distance(self):
        for a, b, d in [("", "abc", 3), ("kitten", "sitting", 3), ("a"*500, "a"*300, 200),
                        (["a", "b"], ["b", "c"], 2)]:
            self.assertEqual(distance(a, b), d)
            self.assertEqual(distance(b, a), d)

    def test_reference_weighting(self):
        result = score({"1": ("ſ", "s"), "2": ("ab⸗\ncd", "ab- cd")})
        self.assertEqual(result["CER"], 1/7)
        self.assertEqual(result["folded_CER"], 0)
        self.assertEqual(result["WER"], 1/3)
        with self.assertRaises(ValueError):
            score({})

    def test_boundary(self):
        records = [{"id": t, "page": {"blocks": [{"type": t, "lines": [s]}]}}
                   for t, s in [("footnote", "eine Fort-"), ("paragraph", "ſetzung.")]]
        self.assertEqual([x["reason"] for x in flags(records)],
                         ["split across blocks", "possible continuing note"])

    def test_multiple_copies_share_leaf_numbers_and_not_checksums(self):
        rows = [dict(image="a.png", page=13, leaf="n5", witness="A", image_sha256="ABC"),
                dict(image="b.png", page=14, leaf="n5", witness="B", image_sha256="abc")]
        self.assertEqual(list(sequence_flags(rows)), [
            dict(id="b.png", printed_page="14", reason="repeated image", first_id="a.png")])

    def test_map_flags_discontinuities_and_repeats(self):
        rows = [
            dict(id="a", printed_page="205", leaf="n214", sha256="abc"),
            dict(id="b", printed_page="208", leaf="n215", sha256="def"),
            dict(id="c", printed_page="205", leaf="n214", sha256="abc"),
        ]
        reasons = [f["reason"] for f in sequence_flags(rows)]
        self.assertEqual(reasons.count("pagination discontinuity"), 2)
        self.assertEqual(reasons[-3:], ["repeated image", "repeated leaf", "repeated printed page"])

    def test_draft_misread_page_number_is_scored_against_correct_leaf(self):
        record = {"id": "p200", "page": {"printed_page": "200", "blocks": []},
                  "provenance": {"draft_validation": {"errors": ["printed_page mismatch"]}}}
        self.assertEqual(next(sequence_flags([record]))["reason"], "draft pagination disagreement")
        with tempfile.TemporaryDirectory() as td:
            raw = Path(td)
            (raw / "p200.pass1.json").write_text('{"page":{"printed_page":"206","blocks":[]}}')
            result = compare_drafts([record], {"200": ("200", "200")}, raw)
            self.assertEqual(result["pages"]["200"]["edits"], 1)
            with self.assertRaises(ValueError):
                compare_drafts([{**record, "id": "../p200"}], {"200": ("200", "200")}, raw)
