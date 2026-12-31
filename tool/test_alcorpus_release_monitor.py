#!/usr/bin/env python3
"""Unit tests for tool/alcorpus_release_monitor.py (ALC-15)."""

from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

TOOL_DIR = Path(__file__).resolve().parent
if str(TOOL_DIR) not in sys.path:
    sys.path.insert(0, str(TOOL_DIR))

import alcorpus_release_monitor as monitor


class ReleaseMonitorTests(unittest.TestCase):
    def test_classifies_licence_tiers(self) -> None:
        self.assertEqual(monitor.classify_licence_tier("CC0-1.0"), "tier_a")
        self.assertEqual(monitor.classify_licence_tier("CC-BY-4.0"), "tier_a")
        self.assertEqual(monitor.classify_licence_tier("PD"), "tier_a")
        self.assertEqual(monitor.classify_licence_tier("CC-BY-SA-4.0"), "tier_b")
        self.assertEqual(monitor.classify_licence_tier("CC-BY-NC-4.0"), "tier_b")
        self.assertEqual(monitor.classify_licence_tier("CC-BY-NC-ND-4.0"), "excluded")
        self.assertEqual(monitor.classify_licence_tier("All rights reserved"), "excluded")
        self.assertEqual(monitor.classify_licence_tier(""), "excluded")

    def test_detects_additions_deletions_renames_changes_and_rights_drift(self) -> None:
        baseline = {
            "records": [
                {
                    "id": "alc.causis.ar",
                    "title": "Kitab al-Idah",
                    "author": "Ps.-Aristotle",
                    "language": "ar",
                    "licence": "CC-BY-4.0",
                    "sha256": "1" * 64,
                    "revision": "aaaa",
                },
                {
                    "id": "alc.avicenna.old",
                    "title": "De anima",
                    "author": "Ibn Sina",
                    "language": "la",
                    "licence": "CC-BY-SA-4.0",
                    "sha256": "2" * 64,
                },
                {
                    "id": "alc.removed",
                    "title": "Withdrawn Work",
                    "author": "Unknown",
                    "language": "la",
                    "licence": "CC0-1.0",
                    "sha256": "3" * 64,
                },
            ]
        }
        current = {
            "records": [
                {
                    # Same stable ID, updated sha256 + licence drifted from Tier A to Tier B!
                    "id": "alc.causis.ar",
                    "title": "Kitab al-Idah",
                    "author": "Ps.-Aristotle",
                    "language": "ar",
                    "licence": "CC-BY-SA-4.0",
                    "sha256": "9" * 64,
                    "revision": "bbbb",
                },
                {
                    # Renamed edition (matched by identical SHA-256), licence drifted to excluded ND!
                    "id": "alc.avicenna.de-anima.la",
                    "title": "De anima (revised title)",
                    "author": "Ibn Sina",
                    "language": "la",
                    "licence": "CC-BY-NC-ND-4.0",
                    "sha256": "2" * 64,
                },
                {
                    # Brand new addition.
                    "id": "alc.averroes.mcint",
                    "title": "Middle Commentary on De Interpretatione",
                    "author": "Ibn Rushd",
                    "language": "ar",
                    "licence": "CC0-1.0",
                    "sha256": "4" * 64,
                },
            ]
        }

        report = monitor.compare_release_snapshots(baseline, current)
        self.assertTrue(report["has_changes"])
        self.assertTrue(report["has_rights_drift"])
        self.assertEqual(report["summary"]["added"], 1)
        self.assertEqual(report["summary"]["deleted"], 1)
        self.assertEqual(report["summary"]["renamed"], 1)
        self.assertEqual(report["summary"]["changed"], 1)
        self.assertEqual(report["summary"]["rights_drift"], 2)

        self.assertEqual(report["added"][0]["id"], "alc.averroes.mcint")
        self.assertEqual(report["deleted"][0]["id"], "alc.removed")
        self.assertEqual(report["renamed"][0]["old_id"], "alc.avicenna.old")
        self.assertEqual(report["renamed"][0]["new_id"], "alc.avicenna.de-anima.la")
        self.assertEqual(report["renamed"][0]["matched_by"], "sha256")
        self.assertIn("sha256", report["changed"][0]["changes"])

        # CLI exits 2 when --fail-on-rights-drift is passed and rights drift exists.
        with tempfile.TemporaryDirectory() as tmp:
            b_path = Path(tmp) / "base.json"
            c_path = Path(tmp) / "curr.json"
            b_path.write_text(json.dumps(baseline), encoding="utf-8")
            c_path.write_text(json.dumps(current), encoding="utf-8")
            rc = monitor.main(["--baseline", str(b_path), "--current", str(c_path), "--fail-on-rights-drift", "--json"])
            self.assertEqual(rc, 2)

    def test_live_local_alcorpus_snapshot_is_deterministic(self) -> None:
        repo_root = TOOL_DIR.parent
        s1 = monitor.snapshot_local_alcorpus(repo_root)
        s2 = monitor.snapshot_local_alcorpus(repo_root)
        self.assertEqual(s1["fingerprint_sha256"], s2["fingerprint_sha256"])
        self.assertGreater(s1["record_count"], 0)
        diff = monitor.compare_release_snapshots(s1, s2)
        self.assertFalse(diff["has_changes"])
        self.assertFalse(diff["has_rights_drift"])


if __name__ == "__main__":
    unittest.main()
