#!/usr/bin/env python3
"""Unit tests for tool/private_research_vault.py."""
from __future__ import annotations

import unittest

from tool.private_research_vault import (
    DEFAULT_PRIVATE_REPO,
    RESEARCH_TEXT_SOURCES,
    PrivateVaultSecurityError,
    html_to_clean_text,
    verify_private_target,
)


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
        self.assertGreaterEqual(len(RESEARCH_TEXT_SOURCES), 12)
        for src in RESEARCH_TEXT_SOURCES:
            self.assertEqual(src["rights_category"], "research_only_non_redistributable")
            self.assertIn(src["author"], ("meister-eckhart", "nicholas-of-cusa"))


if __name__ == "__main__":
    unittest.main()
