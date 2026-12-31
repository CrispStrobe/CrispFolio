import unittest

import doederlein


class DoederleinTest(unittest.TestCase):
    def test_parse_splits_heading_synonyms_and_redirects(self):
        text = "\n".join([
            "Heading",
            "",
            "HANDBOOK",
            "",
            "A.",
            "",
            "ABESSE; DEESSE; DEFICERE. 1. +Abesse+ denotes absence.",
            "",
            "ABDERE, see _Celare_.",
            "",
            "INDEX OF GREEK WORDS.",
        ])
        rows = doederlein.parse(text)
        self.assertEqual([r["headword"] for r in rows], ["ABESSE", "DEESSE", "DEFICERE", "ABDERE"])
        self.assertIn("Abesse denotes absence", rows[0]["body"])
        self.assertNotIn("+", rows[0]["body"])


if __name__ == "__main__":
    unittest.main()
