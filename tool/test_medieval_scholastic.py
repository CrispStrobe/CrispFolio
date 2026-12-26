import json
import unittest
from unittest.mock import patch

import medieval_acquire as iiif
import mirror_medieval_texts as mirror
import mirror_scholastic as scholastic


class Scholastic(unittest.TestCase):
    def test_scholastic(self):
        rows = []
        for source in (mirror.REGISTRY, mirror.SUPPLEMENT, scholastic.REGISTRY):
            rows.extend(json.loads(source.read_bytes())["texts"])
        for row in rows:
            mirror.validate_path(row)
            self.assertEqual(mirror.canonical_rights(row["rights_uri"]), mirror.PDM)
        self.assertEqual(len(rows), len({r["path"] for r in rows}))
        tables, manifest = mirror.merge_catalog({k: {} for k in mirror.TABLES}, {}, rows)
        mirror.merge_catalog(tables, manifest, rows)
        self.assertEqual(len(manifest), len(rows))

    def test_incremental_publication_and_conflicts(self):
        row = json.loads(scholastic.REGISTRY.read_bytes())['texts'][-1]
        record = mirror.records(row)['variants']
        index = {record['id']: record}
        self.assertEqual(scholastic.missing_rows([row], {row['path']}, index), [])
        self.assertEqual(scholastic.missing_rows([row], set(), index), [row])
        self.assertEqual(scholastic.missing_rows([row], {row['path']}, {}), [row])
        record['sha256'] = 'changed'
        with self.assertRaises(ValueError):
            scholastic.missing_rows([row], {row['path']}, index)

    def test_storage_host_and_directory(self):
        item = dict(d1='evil.example', d2='ia800505.us.archive.org', dir='/26/items/test')
        with patch.object(mirror, 'fetch_once', return_value=b'ocr') as request:
            self.assertEqual(mirror.storage_copy(item, 'test', 'file.txt'), b'ocr')
            request.assert_called_once_with(
                'https://ia800505.us.archive.org/26/items/test/file.txt', 'archive.org')
            for invalid in [dict(item, d2='archive.org.evil.example'),
                            dict(item, dir='/26/items/different')]:
                with self.assertRaises(ValueError):
                    mirror.storage_copy(invalid, 'test', 'file.txt')
            self.assertEqual(request.call_count, 1)

    def test_manuscript_ranges(self):
        witnesses = {w["id"]: w for w in json.loads(iiif.REGISTRY.read_bytes())["witnesses"]}
        munich = witnesses["bsb00140532"]
        self.assertEqual((munich["opening_scan"], munich["last_text_scan"]), (28, 158))
        self.assertEqual(munich["editorial_status"], "unknown")
        self.assertEqual(witnesses["bsb00106067"]["opening_scan"], 7)
        self.assertIn("Bernardus Lombardi", munich["author"])
        self.assertIn("disputed", munich["note"])
        self.assertEqual([int(n) for n in munich["landmarks"]], [28, 48, 78, 97, 158, 160])
        scotus = witnesses["bsb00083909"]
        self.assertEqual(scotus["opening_scan"], 5)
        self.assertEqual(scotus["canvases"], 217)
        self.assertEqual(scotus["editorial_status"], "unknown")
        pins = json.loads(mirror.REGISTRY.with_name("medieval_scan_pins.json").read_bytes())
        for witness in (munich, scotus):
            for scan, label in witness["landmarks"].items():
                self.assertTrue(1 <= int(scan) <= witness["canvases"])
                self.assertTrue(label.strip())
        for scan in scotus["landmarks"]:
            self.assertRegex(pins[scotus["id"]][f"{int(scan):05d}.jpg"], r"^[0-9a-f]{64}$")
        for w in witnesses.values():
            if "opening_scan" in w:
                self.assertTrue(1 <= w["opening_scan"] <= w.get("last_text_scan", w["canvases"]) <= w["canvases"])

    def test_munich_checksums(self):
        record = json.loads(mirror.REGISTRY.with_name("medieval_clm13501.json").read_bytes())
        witness, = [w for w in json.loads(iiif.REGISTRY.read_bytes())["witnesses"]
                    if w["id"] == record["id"]]
        for field in ("manifest", "manifest_sha256", "credit", "image_rights"):
            self.assertEqual(record[field], witness[field])
        scans = record["scans"]
        self.assertEqual([x["scan"] for x in scans],
                         list(range(witness["opening_scan"], witness["last_text_scan"] + 1)))
        pins = json.loads(mirror.REGISTRY.with_name("medieval_scan_pins.json").read_bytes())[record["id"]]
        for row in scans:
            self.assertGreater(row["bytes"], 0)
            self.assertRegex(row["sha256"], r"^[0-9a-f]{64}$")
            name = f'{row["scan"]:05d}.jpg'
            if name in pins:
                self.assertEqual(row["sha256"], pins[name])
