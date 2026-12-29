"""Small offline regression tests. Real pinned inputs use verify_vn_greek_print.py."""
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from verify_vn_greek_print import (REPORT, SAMPLES, compare, differences, plain, read_pinned,
                                    rechecked, tokens, witness)


class GreekPrintTests(unittest.TestCase):
    def test_polytonic_preserves_breathings_and_iota(self):
        self.assertEqual(tokens("ὍΣ ὅς"), tokens("ο\u0314\u0301σ ὅσ"))
        self.assertNotEqual(tokens("αὐτοῖς"), tokens("αὑτοῖς"))
        self.assertEqual(plain(tokens("αὐτοῖς")), plain(tokens("αὑτοῖς")))
        self.assertNotEqual(tokens("τῷ"), tokens("τω"))
        self.assertEqual(plain(tokens("τῷ")), ["τω"])
        self.assertNotEqual(plain(tokens("τῷ")), plain(tokens("τωι")))

    def test_excludes_headings_and_notes_preserves_inline_tails(self):
        raw = '''<TEI xmlns="http://www.tei-c.org/ns/1.0">
        <teiHeader><licence target="https://creativecommons.org/licenses/by-sa/4.0/"/></teiHeader>
        <text><body><div xml:id="section-7"><head>κεφαλή</head>
        <p>τοῦ <hi>σοφιστοῦ</hi> τὴν <note>λέξιν</note>ἀκρόασιν</p>
        </div></body></text></TEI>'''.encode()
        words, sections = witness(raw, "CC-BY-SA-4.0")
        self.assertEqual(words, tokens("τοῦ σοφιστοῦ τὴν ἀκρόασιν"))
        self.assertEqual(sections, ["section-7"] * 4)
        with self.assertRaises(ValueError):
            witness(raw, "CC-BY-4.0")

    def test_fixed_anchors_and_uncertain_locations(self):
        ref = tokens("α β γ δ ε ζ η θ ι κ λ")
        text = ref[:5] + ["π"] + ref[5:]
        result = compare(ref, text, [None] * len(text))
        self.assertEqual(result["polytonic_edits"], 1)
        self.assertEqual(result["token_range"], [0, 12])
        for bad in (text + text, text[1:], text[-5:] + text[:5]):
            with self.assertRaises(ValueError):
                compare(ref, bad, [None] * len(bad))

    def test_damaged_cached_input_never_replaced(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "pinned"
            path.write_bytes(b"corrupt")
            with self.assertRaises(ValueError):
                read_pinned(path, {"bytes": 7, "sha256": "0" * 64}, fetch=True)
            self.assertEqual(path.read_bytes(), b"corrupt")

    def test_unrelated_visual_recheck_rejected(self):
        with self.assertRaises(ValueError):
            rechecked({"reading": "λέγει", "visual_rechecks": [
                {"token": 0, "draft": "λόγος", "rechecked": "λέγει"}]})

    def test_review_offsets_and_marks(self):
        rows = differences(tokens("τοῦ ἐν"), tokens("τοὺ ἐν καὶ"), 187)
        self.assertEqual(rows, [
            {"operation": "replace", "sample_range": [0, 1],
             "witness_range": [187, 188], "marks_only": True},
            {"operation": "insert", "sample_range": [2, 2],
             "witness_range": [189, 190], "marks_only": False},
        ])
        self.assertEqual(differences(tokens("ἐν"), [], 5), [
            {"operation": "delete", "sample_range": [0, 1],
             "witness_range": [5, 5], "marks_only": False},
        ])

    def test_sample_and_receipt_integrity(self):
        source = json.loads(SAMPLES.read_bytes())
        report = json.loads(REPORT.read_bytes())
        self.assertEqual(report["samples_sha256"], hashlib.sha256(SAMPLES.read_bytes()).hexdigest())
        self.assertEqual(len(source["samples"]), len(report["samples"]))
        self.assertEqual(sum(len(rechecked(s)) for s in source["samples"]), 1696)
        for sample, row in zip(source["samples"], report["samples"]):
            self.assertEqual(len(tokens(sample["reading"])), row["print_tokens"])
            self.assertEqual((sample["edition"], sample["page"]), (row["edition"], row["page"]))
            for filename in row["witnesses"]:
                self.assertEqual(sample["edition"], source["inputs"][filename]["edition"])
            first = row["witnesses"].get("first.xml")
            if first:
                start, end = first["token_range"]
                for region in first["differences"]:
                    i, j = region["sample_range"]
                    k, l = region["witness_range"]
                    self.assertTrue(0 <= i <= j <= row["print_tokens"])
                    self.assertTrue(start <= k <= l <= end)
        result = report["separate_targeted_check"]["witnesses"]
        self.assertEqual(result["alex.xml"]["section"], "section-93410")
        self.assertTrue(result["alex.xml"]["matches_print"])
        self.assertFalse(result["old.xml"]["matches_print"])
        self.assertFalse(result["first.xml"]["matches_print"])


if __name__ == "__main__":
    unittest.main()
