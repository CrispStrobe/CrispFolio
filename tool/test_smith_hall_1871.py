"""Unit tests for tool/smith_hall_1871.py."""
from __future__ import annotations

import unittest

import smith_hall_1871 as sh


class SmithHall1871Test(unittest.TestCase):
    def test_parse_entries_pos_variants_and_senses(self) -> None:
        sample = """
abacus: Abacus: Pers.

abaft (adv.), in the hinder part of a
ship. Phr.: to sit ab., in puppi sedere.

abandon: I. To forsake, leave behind:
relinquo, 3. II. To give up wholly:
desero, 3.

abandoning, abandonment: 1. desertio.

cf: should not start a new entry.
"""
        entries = sh.parse_smith_hall(sample)
        self.assertEqual([e["headword"] for e in entries], ["abacus", "abaft", "abandon", "abandoning"])
        self.assertEqual(entries[1]["pos"], "adv")
        self.assertEqual(len(entries[2]["senses"]), 2)
        self.assertEqual(entries[2]["senses"][0]["n"], "I")
        self.assertEqual(entries[2]["senses"][1]["n"], "II")
        self.assertEqual(entries[3]["variants"], ["abandonment"])
        self.assertEqual(entries[3]["status"], "needs_review")

    def test_stops_before_index_of_proper_names(self) -> None:
        sample = """
abacus: Abacus: Pers.

INDEX OF PROPER NAMES.

aaron: Aaron, onis.
"""
        entries = sh.parse_smith_hall(sample)
        self.assertEqual([e["headword"] for e in entries], ["abacus"])


if __name__ == "__main__":
    unittest.main()
