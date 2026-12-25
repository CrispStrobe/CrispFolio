import unittest

from prepare_caesura import BOOKS, GREEK, LATIN, reference


class CaesuraTest(unittest.TestCase):
    def test_every_split_has_an_overlap_order(self):
        self.assertCountEqual((*GREEK, *LATIN), BOOKS.keys())
        books = [name for split in BOOKS.values() for name in split]
        self.assertEqual(len(books), len(set(books)))

    def test_blind_text_excludes_punctuation_and_elided_break(self):
        def word(pattern):
            labels = {"-": "long", "u": "short", "_": "elided"}
            parts = "".join(f'<span class="syll {labels[c]}">ā</span>' for c in pattern)
            return f'<span class="word">{parts}</span>'

        row = "<div>" + word("-uu-uu-_") + word("u").replace(
            "ā", "ā,"
        ) + word("u-uu-uu--") + "</div>"
        across_lines = "<div>" + word("-uu-uu-uu-uu-uu--_") + "</div>"
        self.assertIsNone(reference(across_lines, "la"))
        data = reference(row, "la")
        self.assertEqual(data["elisions"], [0])
        self.assertNotIn("elisions", reference(row, "grc"))
        self.assertEqual(data["scheme"], "DDDDD")
        self.assertEqual(data["cuts"], ["3.2.8.1"])
        self.assertEqual(data["punctuated"], data["cuts"])
        self.assertNotIn(",", data["text"])
        self.assertEqual(len(data["text"].replace(" ", "")), 18)

    def test_incomplete_or_corrupt_input(self):
        self.assertIsNone(reference("<div/>", "grc"))
        self.assertIsNone(reference("<div>", "la"))
