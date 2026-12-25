import tempfile
import unittest
from pathlib import Path

from prepare_latin_hexameter import existing, key, parse_line, prepare


def row(weights):
    parts = []
    for weight in weights:
        tag = {"-": "long", "u": "short", "_": "elided"}[weight]
        parts.append(f'<span class="syll {tag}">ā</span>')
    return '<div class="line"><span class="word">' + "".join(parts) + "</span></div>"


class LatinSourceTest(unittest.TestCase):
    def test_strips_quantity_but_retains_elided_text_and_fifth_spondee(self):
        pattern = "-uu" * 4 + "----"
        scheme, text = parse_line(row("_" + pattern))
        self.assertEqual(scheme, "DDDDS")
        self.assertEqual(text, "a" * 17)

    def test_excludes_damaged_or_flagged_lines(self):
        valid = row("-uu" * 5 + "--")
        self.assertIsNone(parse_line(valid[:-8]))
        self.assertIsNone(parse_line(row("--" * 5)))
        self.assertIsNone(parse_line(valid.replace("syll long", "syll long fixme", 1)))

    def test_existing_lines_are_excluded_independent_of_spelling(self):
        self.assertEqual(key("Jūnō, Jovis"), key("iuno iovis"))
        self.assertEqual(len(existing()), 121)
        self.assertIn(key("Arma virumque cano Troiae qui primus ab oris"), existing())

    def test_changed_source_is_rejected(self):
        with tempfile.TemporaryDirectory() as folder:
            Path(folder, "aen3.html").write_text("different", encoding="utf-8")
            with self.assertRaises(ValueError):
                prepare(Path(folder), "dev")
