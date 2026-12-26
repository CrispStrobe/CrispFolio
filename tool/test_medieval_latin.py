import hashlib
import json
import unittest

import mirror_medieval_latin as latin


class LatinVariants(unittest.TestCase):
    def setUp(self):
        self.rows = json.loads(latin.REGISTRY.read_bytes())

    def test_sibling_variants_are_additive(self):
        flat, manifest = {}, {}
        for row in self.rows:
            key = f'{row["author_id"]}/{row["work_id"]}/vetera-novis/grc-tei'
            manifest[key] = {"id": key, "variant": {"language": "grc"}}
        latin.merge(self.rows, flat, manifest)
        latin.merge(self.rows, flat, manifest)
        self.assertEqual(len(flat), 3)
        self.assertEqual(len(manifest), 6)
        for key in flat:
            self.assertEqual(manifest[key]["variant"]["language"], "la")
        flat[key]["sha256"] = "changed"
        with self.assertRaises(ValueError):
            latin.merge(self.rows, flat, manifest)

    def test_export_date_and_rights(self):
        original = self.rows[0]
        raw = (f'<TEI xml:lang="la"><idno type="slug">{original["slug"]}</idno>'
               '<date when="2026-12-26" /><licence>public_domain</licence>'
               '<body><p>Text</p></body></TEI>').encode()
        row = dict(original, bytes=len(raw), sha256=hashlib.sha256(raw).hexdigest())
        self.assertEqual(latin.verify(row, raw.replace(b"2026", b"2027")), raw)
        for bad in (raw.replace(b"Text", b"Edit"), raw.replace(b"public_domain", b"NC")):
            with self.assertRaises(ValueError):
                latin.verify(row, bad)
        with self.assertRaises(ValueError):
            latin.variant(dict(row, file="../outside"))
