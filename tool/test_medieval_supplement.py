import gzip
import hashlib
import json
from pathlib import Path
import tempfile
import unittest

import mirror_medieval_codices as codices
import mirror_medieval_texts as mirror
from test_medieval_acquire import ENTRY, MANIFEST


class Supplement(unittest.TestCase):
    def test_texts(self):
        rows = json.loads(mirror.SUPPLEMENT.read_bytes())["texts"]
        for row in rows:
            mirror.validate_path(row)
        all_rows = json.loads(mirror.REGISTRY.read_bytes())["texts"] + rows
        tables, manifest = mirror.merge_catalog({t:{} for t in mirror.TABLES}, {}, all_rows)
        self.assertEqual(len(all_rows), len(manifest))
        self.assertNotEqual(mirror.snapshot(b"a"), mirror.snapshot(b"b"))

    def test_gzip(self):
        data = gzip.compress(b"text")
        row = dict(source_bytes=len(data), source_sha1=hashlib.sha1(data).hexdigest(), bytes=4)
        self.assertEqual(mirror.unpack_search_text(row, data), b"text")
        with self.assertRaises(ValueError):
            mirror.unpack_search_text(row, data[:-1])

    def test_batch(self):
        with tempfile.TemporaryDirectory() as tmp:
            directory = Path(tmp)
            raw = json.dumps(MANIFEST).encode()
            (directory / "manifest.json").write_bytes(raw)
            (directory / "00001.jpg").write_bytes(b"\xff\xd8test\xff\xd9")
            entry = dict(ENTRY, id=codices.REVIEWED[0], manifest_sha256=hashlib.sha256(raw).hexdigest())
            receipt = dict(entry, canvas_count=1)
            args = entry, directory, receipt, 1, 1
            image, = codices.batch(*args, {})["images"]
            self.assertEqual(image["index"], 1)
            for pins in [{"00001.jpg":"incorrect"}, {}]:
                with self.assertRaises(ValueError):
                    codices.batch(*args, pins)
                receipt["manifest_sha256"] = "changed"
