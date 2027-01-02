"""Check the TEI dictionary, its citation anchors and optionally the ETH source bytes."""

from collections import Counter
import hashlib
import json
import os
from pathlib import Path
import unittest
from xml.etree import ElementTree as ET


HERE = Path(__file__).resolve().parent
SAMPLE = HERE.parents[1] / 'app' / 'assets' / 'georges-1843-sample.xml'
IMAGES = json.loads((HERE / 'images.json').read_text(encoding='utf-8'))
XML = '{http://www.w3.org/XML/1998/namespace}'
TEI = '{http://www.tei-c.org/ns/1.0}'
PDM = 'https://creativecommons.org/publicdomain/mark/1.0/'


class SampleTest(unittest.TestCase):
    def setUp(self):
        self.tei = ET.parse(SAMPLE)
        self.entries = self.tei.findall(f'{TEI}text/{TEI}body/{TEI}entry')

    def test_dictionary(self):
        self.assertEqual(self.tei.find(f'.//{TEI}licence').get('target'), PDM)
        source = self.tei.find(f'.//{TEI}sourceDesc/{TEI}bibl')
        self.assertIn('ETH-Bibliothek Zürich, Rar 45845', source.text)
        self.assertEqual(source.find(f'{TEI}ref').get('target'), 'https://doi.org/10.3931/e-rara-102286')
        self.assertEqual(len(self.entries), 22)
        self.assertEqual(len({entry.attrib[XML+'id'] for entry in self.entries}), len(self.entries))
        keys = Counter()
        for entry in self.entries:
            orth = entry.find(f'{TEI}form/{TEI}orth')
            self.assertEqual(orth.get(XML+'lang'), 'la')
            keys[orth.text.casefold()] += 1
            self.assertTrue(entry.findtext(f'{TEI}gramGrp'))
            definitions = entry.findall(f'{TEI}sense/{TEI}def')
            self.assertTrue(definitions)
            for definition in definitions:
                self.assertEqual(definition.get(XML+'lang'), 'de')
                self.assertTrue(definition.text.strip())
        self.assertEqual({k for k, n in keys.items() if n == 2}, {'creo', 'dido', 'lutum', 'verbero'})
        self.assertTrue({'principium', 'creo', 'deus', 'caelum', 'terra', 'lux', 'nox', 'verbum'} <= keys.keys())

    def test_evidence(self):
        images = {item['url']: item for item in IMAGES.values()}
        used = set()
        for entry in self.entries:
            url, region = entry.attrib['facs'].split('#xywh=')
            used.add(url)
            image = images[url]
            self.assertEqual(image['canvas'], entry.get('corresp'))
            vol, col = entry.attrib[XML+'id'].split('.')[1:3]
            volume_id = {'1': '28179890', '2': '28180910'}[vol]
            self.assertIn('/' + volume_id + '/canvas/', image['canvas'])
            self.assertIn(col, image['columns'].split('-'))
            self.assertIn(f'Sp. {col}', entry.findtext(f'{TEI}note'))
            x, y, w, h = map(int, region.split(','))
            self.assertTrue(0 <= x < x+w <= 1000 and 0 <= y < y+h <= 1900)
        self.assertEqual(used, images.keys())
        anchor = json.loads((HERE.parent / 'data/lexicon_evidence.json').read_bytes())['georges-1843']
        for original in anchor['entries']:
            entry, = [e for e in self.entries if e.get(XML+'id') == original['id']]
            self.assertEqual(entry.get('n'), original['head'])
            self.assertEqual(entry.get('corresp'), anchor['canvas'])
            for text in original['excerpts']:
                self.assertIn(text, ''.join(entry.itertext()))

    @unittest.skipUnless(os.getenv('ETH_SOURCES'), 'Set ETH_SOURCES to verify the downloaded facsimiles')
    def test_source_bytes(self):
        folder = Path(os.environ['ETH_SOURCES'])
        for name, image in IMAGES.items():
            digest = hashlib.sha256((folder / name).read_bytes()).hexdigest()
            self.assertEqual(digest, image['sha256'], name)
            volume = image['canvas'].split('/')[-3]
            self.assertIn('creativecommons.org/publicdomain/mark/1.0/',
                          (folder / f'{volume}.html').read_text(encoding='utf-8'))
            manifest = json.loads((folder / f'{volume}.json').read_bytes())
            canvas, = [c for c in manifest['sequences'][0]['canvases'] if c['@id'] == image['canvas']]
            self.assertEqual(canvas['label'], image['columns'])
            resource = canvas['images'][0]['resource']
            self.assertTrue(image['url'] == resource['@id'] or
                            image['url'].startswith(resource['service']['@id'] + '/'))


if __name__ == '__main__':
    unittest.main()
