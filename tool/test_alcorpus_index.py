import json
from pathlib import Path
import unittest

from alcorpus_index import REGISTRY, REVISION, rows


class ReaderIndexTest(unittest.TestCase):
    def test_exact_generated_index(self):
        registry = json.loads(REGISTRY.read_text(encoding="utf-8"))
        entries = list(rows(registry))
        self.assertEqual(len(entries), 209)
        self.assertEqual(sum(r[1] == "ar" for r in entries), 53)
        self.assertEqual(sum(r[1] == "la" for r in entries), 156)
        self.assertTrue(all(r[6].endswith("|" + REVISION) for r in entries))
        self.assertTrue(all(r[7] == "CC-BY-SA-4.0" for r in entries))
        expected = ("// Made by tool/generate_works.py. Do not change by hand.\n\n"
                    "const rows = r'''\n" + "\n".join("\t".join(r) for r in entries) + "\n''';\n")
        file = REGISTRY.parent.parent / "packages/folio_import/lib/src/works/alcorpus.g.dart"
        self.assertEqual(file.read_text(encoding="utf-8"), expected)

    def test_reject_tier_and_revision_changes(self):
        for key, value in [("licence", "CC-BY-4.0"), ("revision", "main"), ("tier", "A")]:
            registry = json.loads(REGISTRY.read_text(encoding="utf-8"))
            registry[key] = value
            with self.subTest(key=key), self.assertRaises(ValueError):
                list(rows(registry))

    def test_reject_changed_variant_path(self):
        registry = json.loads(REGISTRY.read_text(encoding="utf-8"))
        registry["works"][0]["path"] = "../wrong.xml"
        with self.assertRaises(ValueError):
            list(rows(registry))


if __name__ == "__main__":
    unittest.main()
