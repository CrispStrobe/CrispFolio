"""Synthetic articles only. The optional extractor needs lxml."""
import importlib.util
import unittest

from chabadtext_local import paragraphs


@unittest.skipUnless(importlib.util.find_spec('lxml'), 'optional local importer')
class LocalExtraction(unittest.TestCase):
    def extract(self, body):
        return paragraphs(('<div class="mw-parser-output">'+body+'</div>').encode())

    def test_article_without_navigation(self):
        self.assertEqual(self.extract(
            '<table><tr><td><p>menu</p></td></tr></table>'
            '<div><p>אחד<br>שנים<sup>1</sup></p></div>'
            '<pre>שלושה</pre><p><b>ארבע</b> חמש</p>'),
            ['אחד שנים', 'שלושה', 'ארבע חמש'])

    def test_empty_or_ambiguous_source(self):
        for body in ('<p> </p>', '<div class="mw-parser-output"><p>text</p></div>'):
            with self.assertRaises(ValueError):
                self.extract(body)
