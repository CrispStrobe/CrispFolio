"""Unit tests for tool/ducange_1736.py."""
from __future__ import annotations

import unittest

import ducange_1736 as dc


class DuCange1736Test(unittest.TestCase):
    def test_normalize_headword(self) -> None:
        self.assertEqual(dc.normalize_headword("FELPARlA"), "FELPARIA")
        self.assertEqual(dc.normalize_headword("ABACINARE"), "ABACINARE")

    def test_parse_volume_filters_running_headers_and_roman_numerals(self) -> None:
        vol = {
            "label": "vol1_A-B",
            "tomus": "Tomus I (A–B, 1736)",
            "ia_id": "bub_gb_Jc3BYN5IZ30C",
            "letters": "AB",
            "min_line": 1,
        }
        sample = "\n".join([
            "LATINITATIS.",
            "VIII. Tametsi poetica verba.",
            "123 A B A",
            "^ AALAGIA, Agri villarum viciniores.",
            "Continuatio articuli.",
            "ABACINARE, Abbacinare, Oculis privare.",
            "ZURB, out-of-range letter should stay attached, not start entry.",
            "BYZANTIUS, Nummus aureus.",
        ])
        entries = dc.parse_volume(sample, vol)
        self.assertEqual([e["headword"] for e in entries], ["AALAGIA", "ABACINARE", "BYZANTIUS"])
        self.assertEqual(entries[0]["col_hint"], "123")
        self.assertIn("Continuatio articuli.", entries[0]["body"])
        self.assertIn("ZURB, out-of-range", entries[1]["body"])
        self.assertEqual(entries[0]["status"], "needs_review")


if __name__ == "__main__":
    unittest.main()
