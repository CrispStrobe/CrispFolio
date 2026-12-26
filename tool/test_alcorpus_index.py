import json
from copy import deepcopy
from unittest.mock import patch
import unittest

from alcorpus_marks import counts
from alcorpus_index import REGISTRY, REVISION, rows, verify_reader


class ReaderIndexTest(unittest.TestCase):
    def test_mark_categories_and_editorial_exclusions(self):
        xml = """<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
        <head>مَتْنٌ</head><p>نصّ قَالَ أَمر <choice><sic>علم</sic><corr>عِلْمٌ</corr></choice>
        <note>مَتْنٌ</note></p><note><p>مَتْنٌ</p></note>
        <p>عِلْمٌ</p></body></text></TEI>"""
        self.assertEqual(counts(xml.encode()), dict(words=5, marked=4, vowel_or_sukun=3,
                                                   internal=3, final=2, shadda=1, hamza=1))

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

    def test_reader_matches_pinned_audit_field_for_field(self):
        expected = json.loads(REGISTRY.read_text(encoding="utf-8"))
        with self.assertRaisesRegex(ValueError, "unverified ALCorpus audit"):
            verify_reader(b"{}")
        # No network or bulk TEI fixture in CI. Isolate the comparison after
        # the release digest and source projection have been checked.
        with patch("alcorpus_index.registry_from_audit", return_value=expected):
            self.assertEqual(verify_reader(b"fixture"), 209)
            for key, value in [("sha256", "0" * 64), ("credit", "lost"), ("language", "ar"),
                               ("licence", "CC-BY-4.0"), ("bytes", 1), ("title", "changed")]:
                changed = deepcopy(expected)
                changed["works"][0][key] = value
                with self.subTest(key=key), self.assertRaisesRegex(ValueError, key):
                    verify_reader(b"fixture", changed)
            changed = deepcopy(expected)
            changed["works"].pop()
            with self.assertRaisesRegex(ValueError, "count"):
                verify_reader(b"fixture", changed)

    def test_reject_valid_but_unrelated_work_path(self):
        registry = json.loads(REGISTRY.read_text(encoding="utf-8"))
        first = registry["works"][0]
        first["id"] = "alcorpus-unrelated.la"
        with self.assertRaisesRegex(ValueError, "disagree"):
            list(rows(registry))

    def test_reject_changed_variant_path(self):
        registry = json.loads(REGISTRY.read_text(encoding="utf-8"))
        registry["works"][0]["path"] = "../wrong.xml"
        with self.assertRaises(ValueError):
            list(rows(registry))


if __name__ == "__main__":
    unittest.main()
