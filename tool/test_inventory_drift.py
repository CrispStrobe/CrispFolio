#!/usr/bin/env python3
"""Unit tests for tool/check_inventory_drift.py (COR-01)."""

from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import check_inventory_drift as drift


def _make_pointed_rows(count: int) -> str:
    lines = [f"ben-yehuda-pointed.p-{i}\the\t5\tAuthor\tTitle {i}\tEd\tp/{i}|{'a' * 64}" for i in range(count)]
    return "const rows = r'''\n" + "\n".join(lines) + "\n''';\n"


class InventoryDriftTests(unittest.TestCase):
    def test_clean_fixture_passes(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            works = root / "packages" / "folio_import" / "lib" / "src" / "works"
            tool = root / "tool"
            works.mkdir(parents=True)
            tool.mkdir(parents=True)
            (works / "ben_yehuda_pointed.g.dart").write_text(_make_pointed_rows(21), encoding="utf-8")
            (works / "sample_a.g.dart").write_text(
                "const rows = r'''\n"
                f"sample-a.one\ten\t10\tAuthor\tWork\tEd\tp/a.xml|{'1' * 40}|{'b' * 64}\tCC0-1.0\tAttr\tplain\n"
                "''';\n",
                encoding="utf-8",
            )
            (tool / "judaica_rights_holds.json").write_text(
                json.dumps({"items": [{"reader_id": "held.work", "status": "hold"}]}),
                encoding="utf-8",
            )
            (tool / "sample_pins.json").write_text(
                json.dumps(
                    {
                        "items": [
                            {
                                "id": "sample-a.one",
                                "sha256": "c" * 64,
                                "url": f"https://huggingface.co/datasets/cstr/repo/resolve/{'d' * 40}/a.folio",
                            }
                        ]
                    }
                ),
                encoding="utf-8",
            )

            report = drift.run_drift_check(root)
            self.assertTrue(report["ok"], report["errors"])
            self.assertEqual(report["pointed_hebrew_records"], 21)
            self.assertEqual(report["digests_checked"], 1)

    def test_detects_duplicates_tier_a_violations_holds_and_floating_pins(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            works = root / "packages" / "folio_import" / "lib" / "src" / "works"
            tool = root / "tool"
            works.mkdir(parents=True)
            tool.mkdir(parents=True)
            (works / "ben_yehuda_pointed.g.dart").write_text(_make_pointed_rows(5), encoding="utf-8")
            (works / "bad_a.g.dart").write_text(
                "const rows = r'''\n"
                f"held.work\ten\t10\tA\tT\tE\tp|main|{'z' * 64}\tCC-BY-SA-4.0\tAttr\tplain\n"
                f"held.work\ten\t10\tA\tT\tE\tp|main|{'a' * 64}\tCC0-1.0\tAttr\tplain\n"
                "''';\n",
                encoding="utf-8",
            )
            (tool / "judaica_rights_holds.json").write_text(
                json.dumps({"items": [{"reader_id": "held.work", "status": "hold"}]}),
                encoding="utf-8",
            )
            (tool / "bad_release.json").write_text(
                json.dumps(
                    {
                        "id": "x",
                        "sha256": "not-a-sha",
                        "url": "https://huggingface.co/datasets/cstr/repo/resolve/main/a.folio",
                    }
                ),
                encoding="utf-8",
            )

            report = drift.run_drift_check(root)
            self.assertFalse(report["ok"])
            codes = {e["code"] for e in report["errors"]}
            self.assertIn("duplicate_id_local", codes)
            self.assertIn("rights_hold_leak", codes)
            self.assertIn("tier_a_licence_violation", codes)
            self.assertIn("invalid_sha256", codes)
            self.assertIn("floating_revision", codes)
            self.assertIn("floating_hf_url", codes)
            self.assertIn("pointed_hebrew_shrinkage", codes)

    def test_live_repository_is_drift_free(self) -> None:
        repo_root = TOOL_DIR.parent
        report = drift.run_drift_check(repo_root)
        self.assertTrue(report["ok"], f"Live inventory drift detected: {report['errors'][:10]}")
        self.assertGreaterEqual(report["pointed_hebrew_records"], 21)


if __name__ == "__main__":
    unittest.main()
