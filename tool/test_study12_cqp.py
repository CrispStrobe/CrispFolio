import copy
import json
from pathlib import Path
import tempfile
import unittest

from study12_cqp import VERSION, REVISION, checked_cases, compare, write_json


class CqpComparisonTest(unittest.TestCase):
    def setUp(self):
        self.inputs = {
            "corpora": [{
                "language": "la", "treebank": "test", "source": "test",
                "licence": "CC0-1.0", "revision": "test", "sample_sha256": "test",
                "source_sha256": "test", "forms": ["a", "b", "c"],
                "refs": ["s1", "s2"], "sentence_index": [0, 0, 1],
            }],
            "queries": [{"id": "test", "folio": "test", "cqp": "test"}],
        }
        self.payload = {
            "revision": REVISION, "version": VERSION,
            "cases": [{"language": "la", "id": "test",
                       "spans": [{"start": 0, "end": 1, "ref": "s1"}]}],
        }

    def test_exact_and_same_count_wrong_position(self):
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp)
            write_json(out / "inputs.json", self.inputs)
            write_json(out / "cqp.json", self.payload)
            write_json(out / "folio.json", self.payload)
            self.assertTrue(compare(out))
            changed = copy.deepcopy(self.payload)
            changed["cases"][0]["spans"] = [{"start": 1, "end": 2, "ref": "s1"}]
            write_json(out / "folio.json", changed)
            self.assertFalse(compare(out))
            receipt = json.loads((out / "receipt.json").read_text())
            self.assertEqual(receipt["cases"][0]["missing"], [["s1", 0, 1]])
            self.assertEqual(receipt["cases"][0]["extra"], [["s1", 1, 2]])

    def test_multiplicity_is_not_discarded(self):
        changed = copy.deepcopy(self.payload)
        changed["cases"][0]["spans"] *= 2
        self.assertNotEqual(checked_cases(changed, self.inputs),
                            checked_cases(self.payload, self.inputs))

    def test_missing_case_is_not_zero_hits(self):
        with self.assertRaisesRegex(ValueError, "Missing result"):
            checked_cases({"cases": []}, self.inputs)
        changed = copy.deepcopy(self.payload)
        changed["cases"][0]["spans"] = []
        self.assertFalse(checked_cases(changed, self.inputs)["la", "test"])

    def test_duplicate_case_is_rejected(self):
        with self.assertRaisesRegex(ValueError, "duplicate result"):
            checked_cases({"cases": self.payload["cases"] * 2}, self.inputs)

    def test_ref_and_sentence_boundaries_are_checked(self):
        for bad in [{"start": 0, "end": 3, "ref": "s1"},
                    {"start": 0, "end": 1, "ref": "s2"},
                    {"start": -1, "end": 1, "ref": "s1"}]:
            changed = copy.deepcopy(self.payload)
            changed["cases"][0]["spans"] = [bad]
            with self.assertRaises(ValueError):
                checked_cases(changed, self.inputs)


if __name__ == "__main__":
    unittest.main()
