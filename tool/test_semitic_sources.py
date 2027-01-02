import json
from pathlib import Path
import unittest

from colab_build_semitic_meanings import validate_sources


class SemiticSourcesTest(unittest.TestCase):
    def test_receipt_reconciliation(self):
        manifest = json.loads(Path(__file__).with_name("semitic_meanings_receipt.json").read_text())
        rows = manifest["items"]
        held = set(manifest["review"]["held"])
        admitted = [row for row in rows if row["id"] not in held]
        self.assertEqual(len(admitted), 27)
        self.assertEqual(sum(row["pieces"] for row in admitted), manifest["review"]["admitted_pieces"])
        validate_sources(admitted)
        with self.assertRaises(ValueError):
            validate_sources(rows)

    def test_missing_placeholder_and_duplicate_licences(self):
        row = dict(id="sample", licence="CC-BY-4.0")
        for batch in ([], [row, row], [dict(id="sample")],
                      [dict(row, licence="Instance of 'Licence'")], [dict(row, licence="CC-BY-SA-4.0")]):
            with self.assertRaises(ValueError):
                validate_sources(batch)
