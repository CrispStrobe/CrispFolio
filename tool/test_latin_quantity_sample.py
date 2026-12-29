import hashlib
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

from latin_quantity_sample import BOOKS, sample


class QuantitySampleTest(unittest.TestCase):
    def test_requires_pinned_quantity_holdout(self):
        with TemporaryDirectory() as folder:
            book = Path(folder) / 'silius2.html'
            book.write_bytes(b'changed')
            with self.assertRaisesRegex(ValueError, 'Unexpected edition'):
                list(sample([book]))
            with self.assertRaisesRegex(ValueError, 'Not a latin_quantity book'):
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
            with patch.dict(BOOKS['latin_quantity'], example=hashlib.sha256(data).hexdigest()):
                self.assertEqual(list(sample([book])), [
                    dict(form='regina', index=1, mark='ē'),
                    dict(form='regina', index=3, mark='ĭ'),
                    dict(form='regina', index=5, mark='ă'),
                ] * 5)
