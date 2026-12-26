import copy
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import mirror_belgian_fragments as belgian


class BelgianFragments(unittest.TestCase):
    def setUp(self):
        self.rows = json.loads(belgian.RECORDS.read_bytes())['images']
        self.entries = {w['id']: w for w in json.loads(
            belgian.iiif.REGISTRY.read_bytes())['witnesses'] if w['id'] in belgian.PRIMARY}

    def test_inventory(self):
        self.assertEqual(len(self.rows), 8)
        self.assertEqual(len({r['sha256'] for r in self.rows}), 8)
        self.assertEqual(sum(r['bytes'] for r in self.rows), 23596391)
        for key, entry in self.entries.items():
            items = [r for r in self.rows if r['institution_manifest'] == belgian.PRIMARY[key]]
            self.assertEqual(len(items), entry['canvases'])
            self.assertEqual(entry['archive_canvases'], [r['canvas'] for r in items])
            for i, row in enumerate(items, 1):
                self.assertEqual(row['path'], f'digitizations/fragmentarium/{key}/{i:05d}.jpg')
                self.assertEqual(row['manifest_sha256'], entry['manifest_sha256'])
                self.assertEqual(row['credit'], entry['credit'])
                self.assertEqual(row['rights_uri'], entry['image_rights'])
                self.assertGreater(min(row['width'], row['height']), 0)

    def test_changed_sources_rejected(self):
        for key, entry in self.entries.items():
            raw = b'{}'
            w = dict(entry, manifest_sha256=belgian.iiif.sha(raw))
            row = dict(next(r for r in self.rows if r['institution_manifest'] == w['rights_evidence']),
                       manifest_sha256=w['manifest_sha256'])
            page = dict(index=1, canvas=row['canvas'], url=row['download_url'],
                        width=row['width'], height=row['height'], label=row['label'])
            body = dict(id=row['download_url'], service=[dict(id=row['download_url'].split('/full/')[0])])
            canvas = dict(id=row['institution_canvas'], width=row['width'], height=row['height'],
                          items=[dict(items=[dict(body=body)])])
            terms = {'none': ['This object is available as open data']}
            statement = {'none': ['PUBLIC DOMAIN even for commercial purposes']}
            institution = dict(items=[canvas], metadata=[dict(value=terms)],
                               requiredStatement=dict(value=statement))

            def check(source, record):
                return list(belgian.checked_images(w, [record], raw, source))

            with patch.object(belgian.iiif, 'page_records', return_value=[page]):
                self.assertEqual(check(institution, row), [(row, row['download_url'])])
                changed = copy.deepcopy(institution)
                changed['metadata'][0]['value']['none'][0] = 'restricted'
                changed['requiredStatement']['value']['none'][0] = 'restricted'
                with self.assertRaises(ValueError):
                    check(changed, row)
                with self.assertRaises(ValueError):
                    check(dict(institution, rights='https://creativecommons.org/licenses/by-nc/4.0/'), row)
                with self.assertRaises(ValueError):
                    check(institution, dict(row, credit=''))
                with self.assertRaises(ValueError):
                    check(institution, dict(row, download_url='https://other.invalid/file'))
                with self.assertRaises(ValueError):
                    check(dict(institution, items=[]), row)

    def test_no_upload_on_changed_manifest(self):
        with tempfile.TemporaryDirectory() as tmp, \
                patch.object(belgian.mirror, 'manifest_bytes', return_value=b'changed'), \
                patch.object(belgian.mirror, 'fetch', return_value=b'{}'), \
                patch.object(belgian.mirror, 'publish') as publish:
            with self.assertRaisesRegex(ValueError, 'unreviewed or changed'):
                belgian.acquire(Path(tmp), True)
            publish.assert_not_called()

    def test_only_ghent_image_cache_redirects(self):
        handler = belgian.GhentCache()
        request = belgian.Request(self.rows[-1]['download_url'])
        target = ('https://s3.eu-central-1.amazonaws.com/eu-st01.ext.exlibrisgroup.com/'
                  'iiif-cache/' + 'af/' * 16 + 'default.jpg?signature=test')
        redirected = handler.redirect_request(request, None, 303, '', {}, target)
        self.assertEqual(redirected.full_url, target)
        for invalid in [target.replace('https:', 'http:'), target.replace('eu-st01', 'other'),
                        target.replace('amazonaws.com', 'amazonaws.com.invalid'),
                        target.replace('default.jpg', 'other.jpg')]:
            with self.assertRaises(ValueError):
                handler.redirect_request(request, None, 303, '', {}, invalid)
        with self.assertRaises(ValueError):
            handler.redirect_request(redirected, None, 303, '', {}, target)
