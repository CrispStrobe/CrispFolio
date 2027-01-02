"""Offline publication gates for the separately pinned TC supplement."""
import copy
import json
import unittest

import tc_supplement as tc


class Supplement(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.registry = json.loads(tc.REGISTRY.read_bytes())
        cls.rows = cls.registry["works"]

    def test_scopes_and_rights(self):
        self.assertEqual(len(self.rows), 31)
        self.assertEqual(len({r['id'] for r in self.rows}), 31)
        self.assertEqual(sum(r["nonempty_segments"] for r in self.rows), 20100)
        self.assertEqual(sum(r["tier"] == "B" for r in self.rows), 6)
        for row in self.rows:
            tc.records(row)
            if row["tier"] == "B":
                with self.assertRaises(ValueError):
                    tc.records(dict(row, tier="A"))
            if row["version"] == "Sefaria Community Translation":
                self.assertEqual(row["quality"], "unreviewed-community-translation")
                self.assertIn("partial", row["display_title"])
            if row["language"] == "de":
                self.assertEqual(row["export_language"], "en")
                self.assertIn("Wünsche", row["credit"])

    def test_wiki_not_ocr_or_complete(self):
        w, = [r for r in self.rows if r["kind"] == "wikisource-he"]
        self.assertEqual((w["tier"], w["licence"], w["nonempty_segments"]), ("B", "CC-BY-SA-4.0", 4))
        self.assertEqual([x["revision"] for x in w["index_pages"]+w["source_pages"]], [3086108, 3086109])
        self.assertEqual(len(self.registry["attachments"]), 2)
        with self.assertRaises(ValueError):
            tc.yalkut_text("==פסוק א׳==\nunreviewed")

    def test_duplicate_exports_and_immutable_merge(self):
        tables = {k: {} for k in tc.TABLES}
        manifest = {}
        tc.merge(tables, manifest, self.rows)
        original = copy.deepcopy((tables, manifest))
        tc.merge(tables, manifest, self.rows)
        self.assertEqual(original, (tables, manifest))
        self.assertEqual(len(manifest), len(self.rows))
        with self.assertRaises(ValueError):
            tc.merge(tables, manifest, [dict(self.rows[1], source_id="another")])
        with self.assertRaises(ValueError):
            tc.merge(tables, manifest, [dict(self.rows[1], credit="changed")])
        with self.assertRaises(ValueError):
            tc.merge(tables, manifest, [dict(self.rows[1], sha256=self.rows[0]["sha256"])])

    def test_unreviewed_grant_rejected(self):
        for label in ("unknown", "CC-BY-ND", "research-only"):
            with self.assertRaises(ValueError):
                tc.records(dict(self.rows[1], source_license=label))
