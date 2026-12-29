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

    def test_hf_readback_verifies_digests_and_detects_failures(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            works = root / "packages" / "folio_import" / "lib" / "src" / "works"
            tool = root / "tool"
            works.mkdir(parents=True)
            tool.mkdir(parents=True)
            (works / "ben_yehuda_pointed.g.dart").write_text(_make_pointed_rows(21), encoding="utf-8")
            rev = "1" * 40
            sha_ok = "b" * 64
            sha_pin = "c" * 64
            (works / "sample_a.g.dart").write_text(
                "const rows = r'''\n"
                f"sample-a.one\ten\t10\tAuthor\tWork\tEd\tp/a.xml|{rev}|{sha_ok}\tCC0-1.0\tAttr\tplain\n"
                "''';\n",
                encoding="utf-8",
            )
            pin_url = f"https://huggingface.co/datasets/cstr/repo/resolve/{'d' * 40}/a.folio"
            (tool / "sample_pins.json").write_text(
                json.dumps({"items": [{"id": "sample-a.one", "sha256": sha_pin, "url": pin_url}]}),
                encoding="utf-8",
            )

            expected_urls = {
                pin_url: (200, "application/octet-stream", sha_pin, 128),
                f"https://huggingface.co/datasets/{drift.HF_DEFAULT_DATASET}/resolve/{rev}/p/a.xml": (
                    200,
                    "application/xml",
                    sha_ok,
                    256,
                ),
            }

            ok_report = drift.run_drift_check(
                root,
                verify_hf=True,
                hf_sample=0,
                fetcher=lambda url, _timeout: expected_urls[url],
            )
            self.assertTrue(ok_report["ok"], ok_report["errors"])
            self.assertEqual(ok_report["hf_targets_checked"], 2)
            self.assertEqual(ok_report["hf_targets_verified"], 2)

            # Deterministic sample=1 checks exactly 1 target.
            sampled = drift.run_drift_check(
                root,
                verify_hf=True,
                hf_sample=1,
                fetcher=lambda url, _timeout: expected_urls[url],
            )
            self.assertTrue(sampled["ok"])
            self.assertEqual(sampled["hf_targets_checked"], 1)

            # Failure modes: SHA-256 mismatch, HTTP 404, HTML error page.
            bad_targets = [
                {"file": "p.json", "id": "a", "url": pin_url, "sha256": sha_pin},
                {"file": "p.json", "id": "b", "url": "https://huggingface.co/datasets/cstr/r/resolve/" + rev + "/404.bin", "sha256": sha_ok},
                {"file": "p.json", "id": "c", "url": "https://huggingface.co/datasets/cstr/r/resolve/" + rev + "/gate.bin", "sha256": sha_ok},
            ]

            def bad_fetcher(url: str, _timeout: float) -> tuple[int, str, str, int]:
                if url.endswith("a.folio"):
                    return (200, "application/octet-stream", "0" * 64, 128)
                if url.endswith("404.bin"):
                    return (404, "text/plain", "", 0)
                return (200, "text/html; charset=utf-8", sha_ok, 1024)

            stats, errors = drift.verify_hf_readback(bad_targets, fetcher=bad_fetcher)
            self.assertEqual(stats["hf_targets_checked"], 3)
            self.assertEqual(stats["hf_targets_verified"], 0)
            codes = {e["code"] for e in errors}
            self.assertEqual(
                codes,
                {"hf_readback_sha256_mismatch", "hf_readback_http_error", "hf_readback_html_error"},
            )

    def test_live_repository_is_drift_free(self) -> None:
        repo_root = TOOL_DIR.parent
        report = drift.run_drift_check(repo_root)
        self.assertTrue(report["ok"], f"Live inventory drift detected: {report['errors'][:10]}")
        self.assertGreaterEqual(report["pointed_hebrew_records"], 21)
        self.assertGreater(len(drift.collect_hf_readback_targets(repo_root, max_targets=5)), 0)


if __name__ == "__main__":
    unittest.main()
