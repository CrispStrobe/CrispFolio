from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from build_hf_catalog import Catalog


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
