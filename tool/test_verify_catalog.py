import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

import verify_catalog


class CatalogAudit(unittest.TestCase):
    def test_entries_resolve_to_pins(self):
        rows = list(verify_catalog.entries())
        self.assertTrue(rows)
        self.assertTrue(any(key.startswith("vetera-novis.") and key.endswith(".la")
                            for _, key, *_ in rows))

    def test_clarke_ocr_revisions_and_digests(self):
        rows = {key: (rev, path, digest) for rev, key, path, digest, _ in verify_catalog.entries()}
        works = json.loads(Path("tool/persian_translations_works.json").read_text())["works"]
        witnesses = [work for work in works if work["id"].startswith("persian-en.hafez-divan-clarke-ocr-")]
        self.assertEqual(len(witnesses), 2)
        for work in witnesses:
            self.assertEqual(rows[work["id"]], (work["revision"], work["file"], work["sha256"]))

    def test_medieval_witness_pins_agree_with_receipt(self):
        rows = {key: (rev, path, digest) for rev, key, path, digest, _ in verify_catalog.entries()}
        batches = json.loads(Path("tool/medieval_witness_published.json").read_text())
        for batch in batches:
            for file in batch["files"]:
                with self.subTest(work=file["id"]):
                    self.assertEqual(rows[file["id"]], (batch["revision"], file["path"], file["sha256"]))

    def test_wroot_pins_and_licences_match_publication_receipt(self):
        receipt = json.loads(Path("tool/wroot_bonaventure_published.json").read_text())
        rows = {key: (rev, path, digest, licence)
                for rev, key, path, digest, licence in verify_catalog.entries()
                if key.startswith("wroot-bonaventure.")}
        self.assertEqual(rows, {
            item["id"]: (receipt["revision"], item["path"], item["sha256"], item["licence"])
            for item in receipt["files"]
        })

    def test_catalogue_rejects_mismatched_pin_data(self):
        rev, path = "a" * 40, "authors/a"
        with tempfile.TemporaryDirectory() as d:
            cache = Path(d)
            variant = dict(path=path, sha256="1" * 64, licence="CC0-1.0")
            (cache / rev).write_text(json.dumps({"variant": variant}))
            for field in variant:
                with self.subTest(field=field):
                    bad = dict(variant, **{field: "different"})
                    row = (rev, "work", bad["path"], bad["sha256"], bad["licence"])
                    with patch.object(verify_catalog, "entries", return_value=[row]):
                        with self.assertRaisesRegex(SystemExit, "work differs"):
                            verify_catalog.audit(cache)
