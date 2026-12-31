"""Recovered historical Middle English readings, with disjoint divisions."""
import json
from pathlib import Path
import unittest
from mirror_scholarly_etexts import PD, GRANTS

HERE = Path(__file__).parent
NAME = 'scholarly_etext_cme-followup_audit.json'


class FollowupReview(unittest.TestCase):
    def test_disjoint_granted_readings(self):
        audit = json.loads((HERE / NAME).read_text())
        rows = audit['editions']
        previous = [r for p in HERE.glob('scholarly_etext*audit.json')
                    if p.name != NAME
                    for r in json.loads(p.read_text())['editions']]
        self.assertEqual(len(rows), 20)
        self.assertEqual(len({r['url'] for r in rows}), 8)
        self.assertEqual(sum(r['body_units'] for r in rows), 441256)
        self.assertEqual(sum(r['bytes'] for r in rows), 939984)
        for key in ('id', 'path', 'uncompressed_sha256'):
            self.assertEqual(len({r[key] for r in rows}), len(rows))
            self.assertFalse({r[key] for r in rows} & {r[key] for r in previous})
        self.assertFalse({r['source_sha256'] for r in rows} & {r['source_sha256'] for r in previous})
        paths = {}
        for r in rows:
            self.assertEqual(r['licence'], PD)
            self.assertEqual(r['rights_uri'], GRANTS[PD])
            self.assertEqual(r['language'], 'enm')
            self.assertEqual(r['decision'], 'publish-tier-a')
            self.assertIn('public domain, free of known restrictions', r['publication_statement'])
            self.assertIn('copy, modify, distribute and perform the work, even for commercial purposes', r['publication_statement'])
            self.assertEqual(r['rights_evidence'], r['url'])
            self.assertTrue(r['base_edition'] and r['catalogue_citation'] and r['notes'])
            seen = paths.setdefault(r['source_sha256'], [])
            for p in r['reading_paths']:
                self.assertFalse(any(p == q[:len(p)] or q == p[:len(q)] for q in seen))
                seen.append(p)
            for key in ('source_sha256', 'uncompressed_sha256', 'sha256'):
                self.assertRegex(r[key], r'^[a-f0-9]{64}$')
        self.assertTrue(all(r['decision'] == 'hold' for r in audit['held']))
