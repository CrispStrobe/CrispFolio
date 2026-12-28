import json
import hashlib
import unittest
from pathlib import Path

from build_hf_catalog import Catalog, add_peters_edition


class PetersCatalogue(unittest.TestCase):
    def test_receipt_and_catalogue_metadata_are_edition_local(self):
        registry = json.loads(Path("tool/aristotle_works.json").read_text())
        v = next(w for w in registry["works"] if w["id"] == "EN")["variants"]["peters"]
        raw = Path("tool/aristotle_peters_receipt.json").read_bytes()
        self.assertEqual(hashlib.sha256(raw).hexdigest(), v["receipt_sha256"])
        data = json.loads(raw)
        self.assertEqual(data["licence"], v["licence"])
        self.assertEqual(data["files"], [{"path": v["file"], "sha256": v["sha256"], "bytes": v["bytes"]}])
        c = Catalog("unused")
        add_peters_edition(c, "aristotle", "en", "oll-peters-1893", v, v["bytes"], v["sha256"])
        source = c.sources["aristotle/en/oll-peters-1893"]
        variant = c.variants["aristotle/en/oll-peters-1893/en-tei"]
        self.assertEqual(source["publisher"], "Online Library of Liberty")
        self.assertEqual(variant["format"], "xml")
        self.assertEqual(variant["quality"], "tei")
        self.assertEqual(variant["revision"], v["hf_revision"])
        with self.assertRaises(ValueError):
            add_peters_edition(c, "aristotle", "en", "oll-peters-1893", v, v["bytes"], "wrong")
