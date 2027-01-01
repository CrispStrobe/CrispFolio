"""CPU-only unit tests for CAT-11 Arabic inventory reconciliation and 3-layer rights audit."""

import json
import unittest
from pathlib import Path

from reconcile_arabic_corpora import (
    build_report,
    evaluate_three_layer_rights,
    extract_openiti_keys,
)


class ReconcileArabicCorporaTest(unittest.TestCase):
    def test_three_layer_rights_gate(self):
        # Discovery-only reference (e.g. kashshaf.com) is never an ingestion grant.
        disc = evaluate_three_layer_rights(
            text_licence="CC-BY-NC-SA-4.0",
            annotation_licence="CC-BY-SA-4.0",
            metadata_licence="CC-BY-4.0",
            discovery_reference_only=True,
        )
        self.assertFalse(disc["eligible_open"])
        self.assertEqual(disc["effective_tier"], "discovery_only")

        # PD text paired with CC-BY-SA annotations must downgrade to Tier B only.
        pd_with_sa = evaluate_three_layer_rights(
            text_licence="LicenseRef-Public-Domain",
            annotation_licence="CC-BY-SA-4.0",
            metadata_licence="CC0-1.0",
        )
        self.assertTrue(pd_with_sa["eligible_open"])
        self.assertFalse(pd_with_sa["eligible_store"])
        self.assertEqual(pd_with_sa["effective_tier"], "tier_b")

        # Missing text licence is blocked even if metadata is CC0.
        blocked = evaluate_three_layer_rights(
            text_licence=None,
            annotation_licence=None,
            metadata_licence="CC0-1.0",
        )
        self.assertFalse(blocked["eligible_open"])
        self.assertEqual(blocked["effective_tier"], "blocked")

    def test_extract_openiti_keys(self):
        full, work = extract_openiti_keys("0505Ghazali.Munqidh.Shamela0009246-ara1")
        self.assertEqual(full, "0505ghazali.munqidh.shamela0009246-ara1")
        self.assertEqual(work, "0505ghazali.munqidh")

    def test_live_repo_reconciliation_receipt_matches(self):
        repo_root = Path(__file__).resolve().parents[1]
        report = build_report(repo_root)
        self.assertGreaterEqual(report["held_inventories"]["total_records"], 700)
        self.assertFalse(report["policy"]["blanket_import_allowed"])
        self.assertFalse(report["policy"]["author_death_resolves_edition_rights"])
        receipt_path = repo_root / "docs" / "benchmarks" / "cat11-arabic-inventory-reconciliation.json"
        self.assertTrue(receipt_path.exists())
        saved = json.loads(receipt_path.read_text(encoding="utf-8"))
        self.assertEqual(saved["held_inventories"]["total_records"], report["held_inventories"]["total_records"])


if __name__ == "__main__":
    unittest.main()
