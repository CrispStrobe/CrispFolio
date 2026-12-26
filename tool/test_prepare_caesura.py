import contextlib
import hashlib
import io
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from prepare_caesura import BOOKS, GREEK, LATIN, prepare, reference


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

    def test_poem_boundary_survives_excluded_first_line(self):
        def line(letter):
            syllable = f'<span class="syll long">{letter}</span>'
            return '<div class="line"><span class="word">' + syllable * 12 + '</span></div>'

        data = '\n'.join([line("a"), '<div class="poem hexameter">',
                          line("a"), line("e"), line("o")]).encode()
        with tempfile.TemporaryDirectory() as folder:
            root = Path(folder)
            (root / "sample.html").write_bytes(data)
            for name in ("dev.tsv", "test.tsv"):
                (root / name).touch()
            output = io.StringIO()
            sample = {"sample": hashlib.sha256(data).hexdigest()}
            with patch.dict(BOOKS, {"la": sample}), contextlib.redirect_stdout(output):
                with contextlib.redirect_stderr(io.StringIO()):
                    prepare(root, "la")
        rows = [json.loads(row) for row in output.getvalue().splitlines()]
        self.assertEqual([r["ref"] for r in rows], ["sample.1", "sample.3", "sample.4"])
        self.assertEqual([r.get("newPoem", False) for r in rows], [False, True, False])

    def test_incomplete_or_corrupt_input(self):
        self.assertIsNone(reference("<div/>", "grc"))
        self.assertIsNone(reference("<div>", "la"))
