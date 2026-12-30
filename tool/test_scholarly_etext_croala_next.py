"""Additional rights-reviewed historical Latin witnesses."""
import json
from pathlib import Path
import unittest
from mirror_scholarly_etexts import GRANTS

HERE = Path(__file__).parent
NAME = 'scholarly_etext_croala-next_audit.json'


class CroalaNext(unittest.TestCase):
    def test_disjoint_granted_original_witnesses(self):
        audit = json.loads((HERE / NAME).read_text())
        rows = audit['editions']
        prior = [row for path in HERE.glob('scholarly_etext*audit.json')
                 if path.name != NAME
                 for row in json.loads(path.read_text())['editions']]
        self.assertEqual(len(rows), 20)
        self.assertEqual(sum(r['body_units'] for r in rows), 38980)
        self.assertEqual(sum(r['bytes'] for r in rows), 191847)
        for field in ('id', 'path', 'source_sha256'):
            self.assertEqual(len({r[field] for r in rows}), len(rows))
            self.assertFalse({r[field] for r in rows} & {r[field] for r in prior})
        for row in rows:
            self.assertIn(row['licence'], ('CC0-1.0', 'CC-BY-4.0'))
            self.assertEqual(row['rights_uri'], GRANTS[row['licence']])
            self.assertEqual(row['decision'], 'publish-tier-a')
            self.assertEqual(row['language'], 'la')
            self.assertEqual(row['witness_kind'], 'original')
            self.assertIn(audit['croala_revision'], row['url'])
            self.assertTrue(row['base_edition'] and row['notes'] and row['rights_evidence'])
            for field in ('source_sha256', 'sha256', 'uncompressed_sha256'):
                self.assertRegex(row[field], r'^[0-9a-f]{64}$')
        self.assertTrue(all(r['decision'] == 'hold' for r in audit['held']))
