import json
import unittest
from dcgas_family_pins import ROOT, FAMILIES, resolve
from dcgas_index import rows


class FamilyPinsTest(unittest.TestCase):
    def test_exact_families_and_replay(self):
        data = resolve(json.loads(FAMILIES.read_bytes()), rows())
        self.assertEqual(data, json.loads((ROOT / "docs/benchmarks/dcgas-family-pins.json").read_bytes()))
        self.assertEqual((data["summary"]["families"], data["summary"]["witnesses"]), (33, 85))
        self.assertTrue(all(not f["reader_passage_promotion"] for f in data["families"]))

    def test_stale_path_refused(self):
        data = json.loads(FAMILIES.read_bytes())
        data["families"][0]["members"][0]["path"] = "changed"
        with self.assertRaises(ValueError):
            resolve(data, rows())
