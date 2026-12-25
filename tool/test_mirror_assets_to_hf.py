#!/usr/bin/env python3
"""Unit tests for tool/mirror_assets_to_hf.py."""

from __future__ import annotations

import hashlib
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import mirror_assets_to_hf as mirror


class MirrorAssetsToHfTest(unittest.TestCase):
    def test_sha256_file_matches_hashlib(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            p = Path(tmp) / "sample.bin"
            data = b"CrispFolio binary payload" * 100
            p.write_bytes(data)
            self.assertEqual(mirror.sha256_file(p), hashlib.sha256(data).hexdigest())

    def test_build_manifest_records_sorted_entries_and_readme(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            staging = Path(tmp)
            (staging / "packs").mkdir()
            (staging / "models" / "sub").mkdir(parents=True)
            (staging / "ignored").mkdir()

            pack_bytes = b"\x1f\x8bpack-data"
            model_bytes = b"gguf-weights"
            (staging / "packs" / "sblgnt.folio.gz").write_bytes(pack_bytes)
            (staging / "models" / "sub" / "odycy.bin").write_bytes(model_bytes)
            (staging / "ignored" / "skip.txt").write_text("not an asset dir", encoding="utf-8")

            rows = mirror.build_manifest(staging)
            self.assertEqual(len(rows), 2)
            self.assertEqual(
                [r["path"] for r in rows],
                ["packs/sblgnt.folio.gz", "models/sub/odycy.bin"],
            )
            self.assertEqual(rows[0]["category"], "packs")
            self.assertEqual(rows[0]["bytes"], len(pack_bytes))
            self.assertEqual(rows[0]["sha256"], hashlib.sha256(pack_bytes).hexdigest())
            self.assertEqual(rows[1]["category"], "models")
            self.assertEqual(rows[1]["bytes"], len(model_bytes))

            manifest_lines = (staging / "manifest.jsonl").read_text(encoding="utf-8").splitlines()
            self.assertEqual(len(manifest_lines), 2)
            self.assertEqual(json.loads(manifest_lines[0]), rows[0])

            readme = (staging / "README.md").read_text(encoding="utf-8")
            self.assertIn("Files: 2", readme)
            self.assertIn("manifest.jsonl", readme)

    def test_extract_from_gh_pages_archives_asset_dirs_and_skips_missing(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            remote = root / "remote.git"
            work = root / "work"
            clone = root / "clone"
            staging = root / "staging"
            staging.mkdir()

            def git(cwd: Path, *args: str) -> None:
                subprocess.run(
                    ["git", *args],
                    cwd=cwd,
                    check=True,
                    stdout=subprocess.PIPE,
                    stderr=subprocess.PIPE,
                )

            remote.mkdir()
            git(remote, "init", "--bare")

            work.mkdir()
            git(work, "init", "-b", "gh-pages")
            git(work, "config", "user.email", "test@example.invalid")
            git(work, "config", "user.name", "Test")
            (work / "packs").mkdir()
            (work / "sources").mkdir()
            (work / "packs" / "demo.folio.gz").write_bytes(b"demo-pack")
            (work / "sources" / "demo.xml").write_text("<TEI/>", encoding="utf-8")
            (work / "index.html").write_text("<html>app</html>", encoding="utf-8")
            git(work, "add", "-A")
            git(work, "commit", "-m", "seed gh-pages")
            git(work, "remote", "add", "origin", str(remote))
            git(work, "push", "origin", "gh-pages")

            clone.mkdir()
            git(clone, "init")
            git(clone, "remote", "add", "origin", str(remote))

            mirror.extract_from_gh_pages(clone, staging)
            self.assertEqual((staging / "packs" / "demo.folio.gz").read_bytes(), b"demo-pack")
            self.assertEqual((staging / "sources" / "demo.xml").read_text(encoding="utf-8"), "<TEI/>")
            self.assertFalse((staging / "index.html").exists())

            rows = mirror.build_manifest(staging)
            self.assertEqual(
                {r["path"] for r in rows},
                {"packs/demo.folio.gz", "sources/demo.xml"},
            )


if __name__ == "__main__":
    unittest.main()
