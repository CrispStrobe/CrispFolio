import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from screen_tusi import COUNTS, Page, run, screen


class TusiScreenTests(unittest.TestCase):
    def test_inventory(self):
        self.assertEqual(len(COUNTS), 24)
        self.assertEqual(list(map(sum, zip(*COUNTS))), [1541, 464])

    def test_commentary_only(self):
        page = Page()
        page.feed('<a href="/commentary/41/1/0/1">Commentary #1</a><p>كتاب</p>')
        result = screen(page, 0)
        self.assertEqual(result['hadith']['blocks'], 0)
        self.assertEqual(result['commentary']['words'], 1)

    @patch('screen_tusi.COUNTS', [(1, 1)])
    def test_separate_roles_and_ignore_grades(self):
        page = Page()
        page.feed('<a href="/hadith/41/1/0/1">Hadith #1</a><p>قَالَ</p><p>صحيح</p>')
        with self.assertRaises(ValueError):
            screen(page, 0)
        page.feed('<a href="/commentary/41/1/0/1">Commentary #1</a><p>قال الشيخ</p>')
        result = screen(page, 0)
        self.assertEqual(result['hadith']['words'], 1)
        self.assertEqual(result['hadith']['marked_words'], 1)
        self.assertEqual(result['commentary']['marked_words'], 0)
        self.assertEqual(result['commentary']['words'], 2)

    def test_missing_and_duplicate(self):
        page = Page()
        link = '<a href="/commentary/41/1/2/1">Commentary</a>'
        page.feed(link)
        with self.assertRaises(ValueError):
            screen(page, 2)
        with self.assertRaises(ValueError):
            page.feed(link)

    @patch('screen_tusi.time.sleep')
    @patch('screen_tusi.COUNTS', [(0, 1), (0, 1)])
    def test_partial_review_retains_later_chapters_and_fails(self, _sleep):
        index, missing, complete = Page(), Page(), Page()
        index.hrefs = ['/chapter/41/1/0', '/chapter/41/1/1']
        complete.feed('<a href="/commentary/41/1/1/1">Commentary #1</a><p>كتاب</p>')
        pages = [(index, 'index'), (missing, 'first'), (complete, 'second')]
        with tempfile.TemporaryDirectory() as folder:
            out = Path(folder)
            with patch('screen_tusi.fetch', side_effect=pages), patch('screen_tusi.Path', return_value=out):
                with self.assertRaisesRegex(ValueError, 'incomplete chapter inventory'):
                    run()
            result = json.loads((out / 'coverage.json').read_text(encoding='utf-8'))
            first, second = result['chapters']
            self.assertIn('error', first)
            self.assertEqual(second['sample']['commentary']['blocks'], 1)
            self.assertNotIn('كتاب', json.dumps(result, ensure_ascii=False))

    @patch('screen_tusi.COUNTS', [(1, 1)])
    def test_translation_only_commentary_and_inline_arabic(self):
        from acquire_tusi_41 import reports
        page = Page()
        page.feed('<a href="/commentary/41/1/0/1">Commentary</a><p>English only.</p>'
                  '<a href="/hadith/41/1/0/1">Hadith #1</a><p>قَالَ <b>زَيْدٌ</b></p>'
                  '<p>Translation.</p><p>صحيح</p>')
        entries, sample = reports(page, 0, None)
        self.assertEqual(entries[0]['arabic'], 'قَالَ زَيْدٌ')
        self.assertEqual(sample['commentary']['without_arabic'], ['/commentary/41/1/0/1'])

    @patch('screen_tusi.COUNTS', [(1, 0)])
    def test_missing_translation_boundary_rejected(self):
        from acquire_tusi_41 import reports
        page = Page()
        page.feed('<a href="/hadith/41/1/0/1">Hadith #1</a><p>قَالَ</p>')
        with self.assertRaises(ValueError):
            reports(page, 0, None)

    @patch('screen_tusi.COUNTS', [(1, 0)])
    def test_citation_before_arabic(self):
        from acquire_tusi_41 import reports
        page = Page()
        page.feed('<a href="/hadith/41/1/0/1">Hadith #1</a>Cited in <a href="/book/2">Book</a>'
                  '<p>قَالَ زَيْدٌ</p><p>Translation.</p><p>صحيح</p>')
        self.assertEqual(reports(page, 0, None)[0][0]['arabic'], 'قَالَ زَيْدٌ')
