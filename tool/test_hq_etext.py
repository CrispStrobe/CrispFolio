import copy
import json
import unittest
from pathlib import Path

import mirror_hq_etext as m


class HighQualityEtextTests(unittest.TestCase):
    def setUp(self):
        self.registry = json.loads(m.REGISTRY.read_text())
        self.rows = self.registry["books"] + self.registry["tei"]

    def test_pins_and_paths(self):
        self.assertEqual(len(self.rows), 124)
        self.assertEqual(len({r["path"] for r in self.rows}), len(self.rows))
        for row in self.rows:
            self.assertRegex(row["sha256"], r"^[0-9a-f]{64}$")
            self.assertGreater(row["bytes"], 1000)
            m.records(row)
            if "pointing" in row:
                p = row["pointing"]
                self.assertLessEqual(p["marked_words"], p["arabic_words"])
                self.assertGreater(p["arabic_words"], 100)
            if "booknr" in row:
                self.assertIn(m.PD_PHRASE, row["rights_evidence"])
                self.assertEqual(row["metadata"]["translation"], "FALSE")
        self.assertNotIn("53084742", {r["booknr"] for r in self.registry["books"]})

    def test_prose_supplement(self):
        supplement = json.loads(m.REGISTRY.with_name("hq_arabic_prose_supplement.json").read_text())
        self.assertEqual(len(supplement["books"]), 4)
        self.assertFalse(supplement["tei"])
        self.assertEqual(set(supplement["inputs"]), {"metadata", "html", "txt"})
        for row in supplement["books"]:
            self.assertIn(m.PD_PHRASE, row["rights_evidence"])
            self.assertNotIn(row["path"], {r["path"] for r in self.rows})
            m.records(row)
        p = supplement["books"][0]["pointing"]
        self.assertGreater(p["marked_words"] / p["arabic_words"], .99)

    def test_rights_scope(self):
        prefix = "جميع حقوق النشر الخاصة بتصميم هذا الكتاب وتصميم الغلاف محفوظة لمؤسسة هنداوي. "
        good = f'<div class="copyright"><div>{prefix}{m.PD_PHRASE}</div></div>'.encode()
        self.assertEqual(m.rights(good), prefix + m.PD_PHRASE)
        for bad in (good.replace(b"copyright", b"body"), good+good,
                    good.replace(m.PD_PHRASE.encode(), "جميع حقوق النشر محفوظة.".encode())):
            with self.assertRaises(ValueError):
                m.rights(bad)

    def test_tei_license_and_projection(self):
        data = (f'<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><fileDesc>'
                f'<publicationStmt><availability><licence target="{m.CC}"/></availability>'
                f'</publicationStmt></fileDesc></teiHeader><text><body><div1><head>رأس</head>'
                f'<p>قَالَ <pb/> هذا</p><quote>نص</quote></div1></body></text></TEI>').encode()
        self.assertEqual(m.tei_plain(data).decode(), "رأس\n\nقَالَ هذا\n\nنص\n")
        with self.assertRaises(ValueError):
            m.tei_plain(data.replace(b"/by/", b"/by-sa/"))
        with self.assertRaises(ValueError):
            m.tei_plain(data.replace(b"<pb/>", b"<note>comment</note>"))

    def test_pointing_and_byte_pin(self):
        self.assertEqual(m.pointing("قَالَ نص 123"), {"arabic_words":2, "marked_words":1})
        with self.assertRaises(ValueError):
            m.verify(b"changed", self.rows[0], "test")

    def test_catalog_merge_preserves_and_idempotent(self):
        tables = {t: {} for t in m.TABLES}
        manifest = {"existing": {"id":"existing", "untouched":True}}
        tables["authors"]["existing"] = {"id":"existing"}
        m.merge_catalog(tables, manifest, self.rows)
        self.assertEqual(len(manifest), 125)
        self.assertTrue(manifest["existing"]["untouched"])
        before = copy.deepcopy((tables, manifest))
        m.merge_catalog(tables, manifest, self.rows)
        self.assertEqual((tables, manifest), before)
        conflict = copy.deepcopy(self.rows[0])
        conflict["sha256"] = "0"*64
        with self.assertRaises(ValueError):
            m.merge_catalog(tables, manifest, [conflict])


if __name__ == "__main__":
    unittest.main()
