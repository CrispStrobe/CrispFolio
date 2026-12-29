import hashlib
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from latin_quantity_sample import BOOKS, sample
import latin_prose_sample as prose


class QuantitySampleTest(unittest.TestCase):
    def test_requires_pinned_quantity_holdout(self):
        with TemporaryDirectory() as folder:
            book = Path(folder) / 'silius2.html'
            book.write_bytes(b'changed')
            with self.assertRaisesRegex(ValueError, 'Unexpected edition'):
                list(sample([book]))
            with self.assertRaisesRegex(ValueError, 'Not a latin_quantity or latin_evidence book'):
                list(sample([Path(folder) / 'aen6.html']))

    def test_keeps_token_evidence_once_per_line(self):
        # Five dactyls, then a long by position and an uninformative final.
        word = ('<span class="word"><span class="syll long">Rē</span>'
                '<span class="syll short">gi</span><span class="syll short">na</span></span>')
        end = ('<span class="word"><span class="syll long">ar</span>'
               '<span class="syll short">ma</span></span>')
        line = '<div class="line">' + word * 5 + end + '</div>\n'
        data = (line + line).encode('utf-8')
        with TemporaryDirectory() as folder:
            book = Path(folder) / 'example.html'
            book.write_bytes(data)
            for split in ('latin_quantity', 'latin_evidence'):
                with patch.dict(BOOKS[split], example=hashlib.sha256(data).hexdigest()):
                    rows = list(sample([book]))
                self.assertEqual(rows, [
                    dict(form='regina', index=1, mark='ē'),
                    dict(form='regina', index=3, mark='ĭ'),
                    dict(form='regina', index=5, mark='ă'),
                ] * 5)


class ProseSampleTest(unittest.TestCase):
    def test_requires_pinned_gutenberg_edition(self):
        with TemporaryDirectory() as folder:
            text = Path(folder) / 'book.txt'
            text.write_bytes(b'changed')
            with self.assertRaisesRegex(ValueError, 'Gutenberg 18251'):
                list(prose.sample(text))

    def test_story_only_and_plain_unmarked_vowels(self):
        text = """LESSON LXI

LXI. PUBLIUS IS BORN NEAR POMPEII

Māre[1].

    [Footnote 1: Sea.]

LXVI. A HEADING

SCENE IN SCHOOL

DISCIPULĪ. Salvē.

LXVII. PUBLIUS GOES TO ROME

Ā tē.

LXIX. PUBLIUS JOINS

Ignored.
"""
        self.assertEqual(list(prose.observations(text)), [
            dict(form='mare', index=1, mark='ā'),
            dict(form='mare', index=3, mark='e'),
            dict(form='a', index=0, mark='ā'),
            dict(form='te', index=1, mark='ē'),
        ])
