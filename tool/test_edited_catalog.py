import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from build_hf_catalog import Catalog, add_edited_texts
import mirror_hq_hebrew as hebrew


class EditedCatalogTests(unittest.TestCase):
    def test_existing_manifest_cannot_be_truncated_by_partial_rebuild(self):
        with TemporaryDirectory() as out:
            path = Path(out, "manifest.jsonl")
            original = b'{"id":"other/published/edition/file"}\n'
            path.write_bytes(original)
            with self.assertRaisesRegex(ValueError, "would drop"):
                Catalog(out).write()
            self.assertEqual(path.read_bytes(), original)
            self.assertFalse(Path(out, "catalog").exists())

    def test_staged_registry_requires_every_file_and_matching_digests(self):
        rows = json.loads(hebrew.REGISTRY.read_bytes())["works"]
        with TemporaryDirectory() as out:
            c = Catalog(out)
            self.assertEqual(add_edited_texts(c), 0)
            first = Path(out, rows[0]["path"])
            first.parent.mkdir(parents=True)
            first.write_bytes(b"corrupt")
            with self.assertRaisesRegex(ValueError, "checksum"):
                add_edited_texts(c)
            pins = {r["path"]: (r["bytes"], r["sha256"]) for r in rows}
            with patch.object(c, "file_info", side_effect=pins.__getitem__):
                self.assertEqual(add_edited_texts(c), len(rows))
            c.write()
            saved = [json.loads(line) for line in Path(out, "manifest.jsonl").read_text().splitlines()]
            self.assertEqual({r["variant"]["path"] for r in saved}, set(pins))
