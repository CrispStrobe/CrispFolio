import unittest

import ingerslev


class IngerslevTest(unittest.TestCase):
    def test_parse_keeps_line_and_page_markers(self):
        text = "\n".join([
            "front matter",
            "Vorklaff. — vorläufig. zweifelhaft.",
            "A.",
            "I A (vor Konsonanten), ab, praep.",
            "2",
            "Abactus, us, m. [abigo] (Spät.) das Wegtreiben.",
            "Abacus (a) [ab] m. ein Tisch.",
        ])
        rows = ingerslev.parse(text)
        self.assertEqual([r["headword"] for r in rows], ["A", "Abactus", "Abacus"])
        self.assertEqual(rows[1]["line"], 6)
        self.assertEqual(rows[1]["page"], 2)
        self.assertTrue(rows[1]["body"].startswith("Abactus"))
        self.assertEqual(rows[1]["status"], "needs_review")


if __name__ == "__main__":
    unittest.main()
