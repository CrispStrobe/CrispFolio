"""Disjoint, explicitly labelled historical Latin witnesses."""
import json
from pathlib import Path
import unittest
from mirror_scholarly_etexts import GRANTS

HERE = Path(__file__).parent
NAME = 'scholarly_etext_croala-more_audit.json'


class CroalaMore(unittest.TestCase):
    def test_rights_identity_and_translation_labels(self):
        audit = json.loads((HERE / NAME).read_text())
        rows = audit['editions']
        prior = [row for path in HERE.glob('scholarly_etext*audit.json')
                 if path.name != NAME
                 for row in json.loads(path.read_text())['editions']]
        self.assertEqual(len(rows), 17)
        self.assertEqual(sum(r['body_units'] for r in rows), 228838)
        self.assertEqual(sum(r['bytes'] for r in rows), 808731)
        self.assertEqual(len([r for r in rows if r['witness_kind'] == 'translation']), 4)
        self.assertEqual(len([r for r in rows if r['witness_kind'] == 'original']), 13)
        for field in ('id', 'path', 'source_sha256'):
            self.assertEqual(len({r[field] for r in rows}), len(rows))
            self.assertFalse({r[field] for r in rows} & {r[field] for r in prior})
        for row in rows:
            self.assertIn(row['licence'], ('CC0-1.0', 'CC-BY-4.0'))
            self.assertEqual(row['rights_uri'], GRANTS[row['licence']])
            self.assertEqual(row['decision'], 'publish-tier-a')
            self.assertEqual(row['language'], 'la')
            self.assertIn(audit['croala_revision'], row['url'])
            self.assertTrue(row['base_edition'] and row['notes'] and row['rights_evidence'])
            if row['witness_kind'] == 'translation':
                self.assertEqual(row['original_language'], 'grc')
                self.assertIn(row['translator'], row['edition'])
            for field in ('source_sha256', 'sha256', 'uncompressed_sha256'):
                self.assertRegex(row[field], r'^[0-9a-f]{64}$')
        self.assertTrue(all(r['decision'] == 'hold' for r in audit['held']))
