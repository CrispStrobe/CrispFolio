import unittest
from unittest.mock import patch

from screen_tusi import COUNTS, Page, screen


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
