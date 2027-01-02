"""Exact recovered Middle English reading selections; no live I/O in unit tests."""
import json
from pathlib import Path
import unittest
from mirror_scholarly_etexts import PD, GRANTS

HERE = Path(__file__).parent
NAME = 'scholarly_etext_cme-recovered_audit.json'


class RecoveredReview(unittest.TestCase):
    def test_exact_disjoint_granted_readings(self):
        rows = json.loads((HERE / NAME).read_text())['editions']
        previous = [r for p in HERE.glob('scholarly_etext*audit.json')
                    if p.name != NAME for r in json.loads(p.read_text())['editions']]
        self.assertEqual(len(rows), 18)
        self.assertEqual(len({r['url'] for r in rows}), 12)
        self.assertEqual(sum(r['body_units'] for r in rows), 586217)
        for key in ('id', 'path', 'uncompressed_sha256'):
            self.assertEqual(len({r[key] for r in rows}), len(rows))
            self.assertFalse({r[key] for r in rows} & {r.get(key) for r in previous})
        self.assertFalse({r['source_sha256'] for r in rows} & {r.get('source_sha256') for r in previous})
        paths = {}
        for r in rows:
            self.assertEqual(r['licence'], PD)
            self.assertEqual(r['rights_uri'], GRANTS[PD])
            self.assertEqual(r['language'], 'enm')
            self.assertEqual(r['decision'], 'publish-tier-a')
            self.assertEqual(r['rights_evidence'], r['url'])
            self.assertIn('public domain, free of known restrictions', r['publication_statement'])
            self.assertIn('copy, modify, distribute and perform the work, even for commercial purposes', r['publication_statement'])
            self.assertTrue(r['base_edition'] and r['catalogue_citation'] and r['notes'])
            seen = paths.setdefault((r['source_sha256'], r.get('group_path'), r.get('group_index')), [])
            for p in r['reading_paths']:
                self.assertFalse(any(p == q[:len(p)] or q == p[:len(q)] for q in seen))
                seen.append(p)
            for key in ('source_sha256', 'uncompressed_sha256', 'sha256'):
                self.assertRegex(r[key], r'^[a-f0-9]{64}$')
        grouped = [r for r in rows if 'group_index' in r]
        self.assertEqual({r['group_path'] for r in grouped}, {'EEBO/GROUP'})
        self.assertEqual(sorted(r['group_index'] for r in grouped), [0, 1, 2])
