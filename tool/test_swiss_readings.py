"""Small offline regression tests for Glaubensstimme extraction."""
import unittest
from unittest.mock import patch
from xml.etree import ElementTree as ET

import swiss_readings as gs


class SwissReadingsTests(unittest.TestCase):
    def setUp(self):
        self.row = next(r for r in gs.DATA if r[0] == 'schlussreden-67-artikel')
        self.page = (f'<link rel="canonical" href="{gs.BASE}{self.row[3]}"/>'
                     '<div class="mikio-article-content"><h1>Die 67 Artikel Zwinglis</h1>'
                     '<h2>Überschrift</h2>'
                     + ''.join('<p>' + str(i) + ('' if i == 38 else '.') +
                               ' Beispiel &amp; Beispiel.</p>' for i in range(1, 68))
                     + '<p>Quelle: <a data-wiki-id="verzeichnisse:quellen:thraendorf">Ausgabe</a></p>'
                     '<div class="footnotes">Excluded</div>'
                     f'<a href="{gs.RIGHTS}" rel="license" class="urlextern">Public Domain</a>')

    def test_rights_and_integrity(self):
        for page in [self.page.replace('Public Domain', 'Restricted'),
                     self.page.replace(gs.RIGHTS, 'https://example.org'),
                     self.page.replace('thraendorf', 'unreviewed'),
                     self.page.replace('<p>38 ', '<p>39. '),
                     self.page.replace('<h2>', '<h2>© '),
                     self.page.replace('<h2>', 'Unparsed<h2>')]:
            with patch.object(gs, '_read', return_value=page.encode()):
                with self.assertRaises(ValueError):
                    gs._extract(self.row, None)

    def test_articles(self):
        with patch.object(gs, '_read', return_value=self.page.encode()):
            meta, data = gs._extract(self.row, None)
        self.assertNotIn(b'Excluded', data)
        self.assertNotIn(b'Quelle:', data)
        body = ET.fromstring(data).find('.//{*}body')
        self.assertEqual(len(body), 68)
        self.assertEqual(body[38].text, '38 Beispiel & Beispiel.')
        self.assertEqual(body[38].get('{http://www.w3.org/XML/1998/namespace}id'), 'article-38')
        self.assertEqual(meta['tier'], 'A')

    def test_missing_chapters(self):
        for work in ('medulla-animae', 'bibelstunden-erster-johannesbrief'):
            with self.assertRaises(ValueError):
                gs._chapters(work, 'autoren:sample:start', '')
