import copy
import json
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

from medieval_acquire import REGISTRY, acquire, page_records, validate_registry

PD = 'https://creativecommons.org/publicdomain/mark/1.0/'
NC = 'https://rightsstatements.org/vocab/NoC-NC/1.0/'
BASE = 'https://api.digitale-sammlungen.de'
ENTRY = {
    'id': 'test', 'status': 'cleared', 'provider': 'mdz',
    'manifest': BASE+'/manifest', 'image_rights': PD, 'canvases': 1,
    'source': 'https://www.digitale-sammlungen.de/de/details/test', 'credit': 'BSB',
}
PAGE = {
    '@id': BASE+'/canvas/1', 'label': '1r', 'width': 100, 'height': 200,
    'images': [{'motivation': 'sc:painting', 'resource': {
        '@id': BASE+'/image.jpg', 'format': 'image/jpeg'}}],
}
MANIFEST = {'@id': ENTRY['manifest'], 'license': PD, 'sequences': [{'canvases': [PAGE]}]}


class MedievalAcquisition(unittest.TestCase):
    def test_registry(self):
        doc = json.loads(REGISTRY.read_bytes())
        validate_registry(doc)
        sources = {w['id']: w for w in doc['witnesses']}
        self.assertEqual('cleared', sources['ald-fragment']['status'])
        self.assertEqual('restricted', sources['bsb10634441']['status'])
        self.assertEqual('restricted', sources['pal156']['status'])
        self.assertEqual('unknown', sources['bsb00140532']['editorial_status'])

    def test_pdf_is_cleared_separately_and_pinned(self):
        doc = json.loads(REGISTRY.read_bytes())
        pdf, = [e for e in doc['witnesses'] if e['id'] == 'wroclaw-if724']
        self.assertEqual(pdf['status'], 'cleared')
        with self.assertRaisesRegex(ValueError, 'non-IIIF'):
            acquire(pdf, Path('.'))
        for key in ['pdf_url', 'source', 'rights_evidence', 'image_rights', 'pdf_sha256',
                    'pdf_pages', 'shelfmark', 'manifest']:
            with self.subTest(key=key), self.assertRaises(ValueError):
                validate_registry(dict(doc, witnesses=[dict(pdf, **{key: 'changed'})]))

    def test_v2_and_v3(self):
        self.assertEqual('1r', page_records(ENTRY, MANIFEST)[0]['label'])
        v3 = {'id': ENTRY['manifest'], 'rights': PD, 'items': [{
            'id': BASE+'/canvas/1', 'label': {'en': ['1r']}, 'items': [{
                'items': [{'motivation': 'painting', 'body': {
                    'id': BASE+'/image.jpg', 'format': 'image/jpeg'}}]}]}]}
        self.assertEqual(BASE+'/image.jpg', page_records(ENTRY, v3)[0]['url'])

    def test_fail_closed(self):
        for mutation in ('missing', 'NC', 'nested', 'conflicting', 'origin', 'identity', 'count',
                         'empty-rights', 'sequences', 'duplicate', 'missing-image'):
            with self.subTest(mutation=mutation):
                m = copy.deepcopy(MANIFEST)
                e = copy.deepcopy(ENTRY)
                if mutation == 'missing':
                    del m['license']
                elif mutation == 'NC':
                    m['license'] = NC
                elif mutation == 'nested':
                    m['sequences'][0]['canvases'][0]['rights'] = NC
                elif mutation == 'conflicting':
                    m['rights'] = NC
                elif mutation == 'origin':
                    m['sequences'][0]['canvases'][0]['images'][0]['resource']['@id'] = 'https://example.test/a.jpg'
                elif mutation == 'identity':
                    m['@id'] = BASE+'/different'
                elif mutation == 'count':
                    e['canvases'] = 2
                elif mutation == 'empty-rights':
                    m['sequences'][0]['canvases'][0]['rights'] = []
                elif mutation == 'sequences':
                    m['sequences'].append(copy.deepcopy(m['sequences'][0]))
                elif mutation == 'duplicate':
                    e['canvases'] = 2
                    m['sequences'][0]['canvases'].append(copy.deepcopy(PAGE))
                elif mutation == 'missing-image':
                    m['sequences'][0]['canvases'][0]['images'] = []
                with self.assertRaises(ValueError):
                    page_records(e, m)

    def test_acquire_and_resume(self):
        raw = json.dumps(MANIFEST).encode()
        with tempfile.TemporaryDirectory() as d:
            output = Path(d)
            with patch('medieval_acquire.fetch', side_effect=[raw, b'\xff\xd8image']) as fetch:
                result = acquire(ENTRY, output, number=1, pause=0)
                self.assertEqual(2, fetch.call_count)
                self.assertEqual(1, len(result['images']))
            with patch('medieval_acquire.fetch', return_value=raw) as fetch:
                acquire(ENTRY, output, number=1, pause=0)
                self.assertEqual(1, fetch.call_count)
            (output/'test/00001.jpg').write_bytes(b'changed')
            with patch('medieval_acquire.fetch', side_effect=[raw, b'\xff\xd8image']) as fetch:
                acquire(ENTRY, output, number=1, pause=0)
                self.assertEqual(2, fetch.call_count)

    def test_no_fetch_for_blocked(self):
        with tempfile.TemporaryDirectory() as d, patch('medieval_acquire.fetch') as fetch:
            with self.assertRaises(ValueError):
                acquire({**ENTRY, 'status': 'restricted'}, Path(d), number=1)
            fetch.assert_not_called()


if __name__ == '__main__':
    unittest.main()
