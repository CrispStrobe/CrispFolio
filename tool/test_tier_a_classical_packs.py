"""Unit tests for tool/tier_a_classical_packs.py."""
from __future__ import annotations

import unittest

import tier_a_classical_packs as tap


class TierAClassicalPacksTest(unittest.TestCase):
    def test_forcellini_has_all_five_az_pdm_volumes(self) -> None:
        fc = tap.LEXICA["forcellini-devit-ocr"]
        self.assertEqual(fc["language"], "la")
        self.assertEqual(fc["licence"], "LicenseRef-Public-Domain")
        self.assertEqual(len(fc["volumes"]), 5)
        self.assertEqual(
            [v["item_id"] for v in fc["volumes"]],
            ["forcellini2", "forcellini3", "forcellini4", "5forcellini", "forcellini6"],
        )
        for v in fc["volumes"]:
            self.assertEqual(v["licence"], "PDM-1.0")
            self.assertEqual(len(v["sha256"]), 64)
            self.assertGreater(v["bytes"], 1_000_000)

    def test_payne_smith_and_steingass_are_tier_a_independent(self) -> None:
        ps = tap.LEXICA["payne-smith-1903-ocr"]
        st = tap.LEXICA["steingass-1892-ocr"]
        self.assertEqual(ps["language"], "syc")
        self.assertEqual(ps["licence"], "LicenseRef-Public-Domain")
        self.assertEqual(st["language"], "fa")
        self.assertEqual(st["licence"], "CC0-1.0")
        self.assertNotIn("dsal.uchicago.edu", st["source"].lower())


if __name__ == "__main__":
    unittest.main()
