#!/usr/bin/env python3
"""Unit tests for tool/private_research_vault.py."""
from __future__ import annotations

import unittest

from tool.private_research_vault import (
    DEFAULT_PRIVATE_REPO,
    RESEARCH_TEXT_SOURCES,
    PrivateVaultSecurityError,
    build_htr_pagemap,
    html_to_clean_text,
    verify_private_target,
)
from tool.iiif_manuscript_fetch import find_manuscript, load_registry


class PrivateResearchVaultTest(unittest.TestCase):
    def test_refuses_public_or_forbidden_repositories(self) -> None:
        with self.assertRaises(PrivateVaultSecurityError):
            verify_private_target("cstr/crispfolio-sources", True)
        with self.assertRaises(PrivateVaultSecurityError):
            verify_private_target("cstr/crispfolio-sources", False)
        with self.assertRaises(PrivateVaultSecurityError):
            verify_private_target(DEFAULT_PRIVATE_REPO, False)
        with self.assertRaises(PrivateVaultSecurityError):
            verify_private_target(DEFAULT_PRIVATE_REPO, None)

        # Explicitly private target passes
        verify_private_target(DEFAULT_PRIVATE_REPO, True)

    def test_html_to_clean_text_preserves_paragraphs_and_entities(self) -> None:
        raw = (
            "<html><head><title>X</title><style>body{color:red}</style></head>"
            "<body><h1>Quaestio I</h1><p>Utrum in Deo sit idem &laquo;esse&raquo; et intelligere?</p>"
            "<p>Respondeo dicendum quod sic.</p></body></html>"
        )
        cleaned = html_to_clean_text(raw)
        self.assertIn("Quaestio I", cleaned)
        self.assertIn("Utrum in Deo sit idem «esse» et intelligere?", cleaned)
        self.assertNotIn("color:red", cleaned)

    def test_research_sources_are_tagged_non_redistributable(self) -> None:
        self.assertGreaterEqual(len(RESEARCH_TEXT_SOURCES), 35)
        for src in RESEARCH_TEXT_SOURCES:
            self.assertEqual(src["rights_category"], "research_only_non_redistributable")
            self.assertIn(src["author"], ("meister-eckhart", "nicholas-of-cusa"))

    def test_build_htr_pagemap_is_manuscript_htr_compatible(self) -> None:
        ms = find_manuscript(load_registry(), "bav-vat-lat-1086")
        rows = [
            {
                "kind": "manuscript_folio_jpeg",
                "manuscript_id": "bav-vat-lat-1086",
                "canvas_index": 213,
                "folio_label": "117r",
                "path": "manuscripts/bav-vat-lat-1086/folios/0213_117r.jpg",
                "source_url": "https://digi.vatlib.it/example/117r.jpg",
            },
            {
                "kind": "manuscript_folio_jpeg",
                "manuscript_id": "bav-vat-lat-1086",
                "canvas_index": 212,
                "folio_label": "116v",
                "path": "manuscripts/bav-vat-lat-1086/folios/0212_116v.jpg",
                "source_url": "https://digi.vatlib.it/example/116v.jpg",
            },
        ]
        pm = build_htr_pagemap(ms, rows)
        self.assertEqual(pm["transcription_licence"], "CC0-1.0")
        self.assertEqual([p["id"] for p in pm["pages"]], ["canvas-00212", "canvas-00213"])
        self.assertEqual(pm["pages"][0]["image"], "images/0212_116v.jpg")


if __name__ == "__main__":
    unittest.main()
