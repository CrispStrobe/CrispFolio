"""Large source-pinned historical expansion; exact, disjoint reading boundaries."""
import collections
import json
from pathlib import Path
import unittest
from mirror_scholarly_etexts import PD, GRANTS

HERE = Path(__file__).parent
NAME = 'scholarly_etext_documentary-expansion_audit.json'
CROALA_REVISION = '729f0ee28de9d35c94009e877e500fae5e971299'


class DocumentaryExpansionReview(unittest.TestCase):
    def test_exact_disjoint_granted_readings(self):
        rows = json.loads((HERE / NAME).read_text())['editions']
        previous = [r for p in HERE.glob('scholarly_etext*audit.json')
                    if p.name != NAME for r in json.loads(p.read_text())['editions']]
        self.assertEqual(len(rows), 135)
        self.assertEqual(len({r['url'] for r in rows}), 17)
        self.assertEqual(collections.Counter(r['language'] for r in rows), {'enm': 131, 'la': 4})
        self.assertEqual(sum(r['body_units'] for r in rows), 197025)
        for key in ('id', 'path', 'uncompressed_sha256'):
            self.assertEqual(len({r[key] for r in rows}), len(rows))
            self.assertFalse({r[key] for r in rows} & {r.get(key) for r in previous})
        self.assertFalse({r['source_sha256'] for r in rows} & {r.get('source_sha256') for r in previous})
        paths = {}
        for r in rows:
            self.assertEqual(r['rights_uri'], GRANTS[r['licence']])
            self.assertEqual(r['decision'], 'publish-tier-a')
            self.assertTrue(r['base_edition'] and r['notes'])
            self.assertGreaterEqual(r['body_units'], 100)
            if r['provider'] == 'cme':
                self.assertEqual(r['language'], 'enm')
                self.assertEqual(r['licence'], PD)
                self.assertEqual(r['rights_evidence'], r['url'])
                self.assertIn('public domain, free of known restrictions', r['publication_statement'])
                self.assertIn('copy, modify, distribute and perform the work, even for commercial purposes', r['publication_statement'])
                seen = paths.setdefault(r['source_sha256'], [])
                for p in r['reading_paths']:
                    self.assertFalse(any(p == q[:len(p)] or q == p[:len(q)] for q in seen))
                    seen.append(p)
            else:
                self.assertEqual(r['provider'], 'croala')
                self.assertEqual(r['language'], 'la')
                self.assertIn(r['licence'], ('CC-BY-4.0', 'CC0-1.0'))
                self.assertIn('/'+CROALA_REVISION+'/txts/', r['url'])
                self.assertEqual(r['source_sha256'], r['uncompressed_sha256'])
            for key in ('source_sha256', 'uncompressed_sha256', 'sha256'):
                self.assertRegex(r[key], r'^[a-f0-9]{64}$')
