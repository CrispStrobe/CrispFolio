#!/usr/bin/env python3
"""Unit tests for tool/publish_assets.py."""

from __future__ import annotations

import gzip
import hashlib
import json
import struct
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import publish_assets as publish


def pack(folder: Path, name: str, **info: str) -> Path:
    header = json.dumps(
        {"info": {"licence": "CC-BY-4.0", "attribution": "Someone", "source": "https://x", **info}}
    ).encode()
    path = folder / f"{name}.folio.gz"
    path.write_bytes(gzip.compress(publish.MAGIC + struct.pack("<I", len(header)) + header + b"rest"))
    return path


class PublishAssetsTest(unittest.TestCase):
    def setUp(self) -> None:
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.folder = Path(tmp.name)
        for name in ("packs", "models", "other"):
            (self.folder / name).mkdir()

    def test_a_pack_is_listed_with_its_licence_and_credit(self) -> None:
        path = pack(self.folder / "packs", "bible", id="bible", title="Bible")
        self.assertEqual(
            publish.index_row(path),
            {
                "path": "packs/bible.folio.gz",
                "title": "Bible",
                "licence": "CC-BY-4.0",
                "credit": "Someone",
                "source": ["https://x"],
                "bytes": path.stat().st_size,
                "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
            },
        )

    def test_what_is_no_pack_or_another_one_is_refused(self) -> None:
        with self.assertRaises(ValueError):
            publish.index_row(pack(self.folder / "packs", "a", id="b", title="B"))
        broken = self.folder / "packs" / "c.folio.gz"
        broken.write_bytes(gzip.compress(b"<html>not found</html>"))
        with self.assertRaises(ValueError):
            publish.index_row(broken)

    def test_the_index_keeps_the_other_packs(self) -> None:
        old = '{"path": "packs/z", "bytes": 1}\n{"path": "packs/b", "title": "Ä", "bytes": 1}\n'
        merged = publish.merged_index(old, [{"path": "packs/z", "bytes": 2}, {"path": "packs/a"}])
        self.assertEqual(
            [json.loads(line) for line in merged.splitlines()],
            [
                {"path": "packs/a"},
                {"path": "packs/b", "title": "Ä", "bytes": 1},
                {"path": "packs/z", "bytes": 2},
            ],
        )
        self.assertIn("Ä", merged)

    def test_only_the_three_folders_are_taken(self) -> None:
        (self.folder / "meaning").mkdir()
        for path in (
            "models/m.zip.1", "models/m.whl", "models/m.zip.part", "other/x",
            "packs/p.folio.gz", "packs/p.folio.gz.part", "packs/index.jsonl",
            "packs/.private.folio.gz", "models/.env", "meaning/nt.meaning", "meaning/log",
        ):
            (self.folder / path).write_bytes(b"1")
        self.assertEqual(
            [p.name for p in publish.files_of(self.folder)],
            ["p.folio.gz", "m.whl", "m.zip.1", "nt.meaning"],
        )

    def test_links_cannot_publish_outside_the_staging_area(self) -> None:
        secret = self.folder / "other" / "secret"
        secret.write_bytes(b"private")
        link = self.folder / "models" / "m.whl"
        link.symlink_to(secret)
        with self.assertRaisesRegex(ValueError, "symbolic link"):
            publish.files_of(self.folder)
        link.unlink()
        (self.folder / "meaning").symlink_to(secret.parent, target_is_directory=True)
        with self.assertRaisesRegex(ValueError, "symbolic link"):
            publish.files_of(self.folder)


if __name__ == "__main__":
    unittest.main()
