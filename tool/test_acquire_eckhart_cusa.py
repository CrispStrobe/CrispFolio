#!/usr/bin/env python3
"""Unit tests for Eckhart & Cusa acquisition & cleaning utilities (EC-03)."""
import json
import unittest
from pathlib import Path

from tool.acquire_eckhart_cusa import (
    REGISTRY,
    clean_wikisource_html,
    extract_section_by_markers,
)


class AcquireEckhartCusaTest(unittest.TestCase):
    def test_registry_schema_and_rights_tiers(self):
        items = json.loads(REGISTRY.read_text(encoding="utf-8"))
        self.assertGreaterEqual(len(items), 12)
        seen_ids = set()
        for item in items:
            self.assertNotIn(item["id"], seen_ids)
            seen_ids.add(item["id"])
            self.assertIn(item["author"], {"meister-eckhart", "nicholas-of-cusa"})
            self.assertIn(item["tier"], {"A", "B"})
            self.assertTrue(item["rights_basis"])
            self.assertTrue(item["credit"])
            if item["provider"] == "eebo-tcp":
                self.assertEqual(item["licence"], "CC0-1.0")
                self.assertEqual(item["tier"], "A")

    def test_clean_wikisource_html_strips_headers_and_navigation(self):
        sample = (
            '<div class="ws-header">Navigation Header</div>'
            '<p>De beryllo liber incipit.<span class="mw-editsection">[edit]</span></p>'
            '<p>Qui legerit ea quae in variis scripsi libellis.</p>'
            '<div class="printfooter">Retrieved from la.wikisource.org</div>'
        )
        cleaned = clean_wikisource_html(sample)
        self.assertNotIn("Navigation Header", cleaned)
        self.assertNotIn("[edit]", cleaned)
        self.assertNotIn("Retrieved from", cleaned)
        self.assertIn("De beryllo liber incipit.", cleaned)
        self.assertIn("Qui legerit ea quae", cleaned)

    def test_extract_section_by_markers(self):
        raw = "Preface stuff. Meister Eckeharts lateinische Schriften ... body ... Das Cusanische Exemplar ... end note."
        out = extract_section_by_markers(raw, "Meister Eckeharts lateinische Schriften", "Das Cusanische Exemplar", tail_chars=30)
        self.assertTrue(out.startswith("Meister Eckeharts lateinische Schriften"))
        self.assertIn("Das Cusanische Exemplar", out)
        self.assertNotIn("Preface stuff", out)
        with self.assertRaises(ValueError):
            extract_section_by_markers(raw, "NON_EXISTENT_MARKER")


if __name__ == "__main__":
    unittest.main()
