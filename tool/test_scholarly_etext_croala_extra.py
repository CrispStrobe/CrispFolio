"""Receipt-gated, disjoint additional CroALa source selections."""
import json
from pathlib import Path
import unittest
from mirror_scholarly_etexts import GRANTS

HERE = Path(__file__).parent


class CroalaExtra(unittest.TestCase):
    def test_explicit_grants_and_no_previous_witness(self):
        audit = json.loads((HERE / 'scholarly_etext_croala-extra_audit.json').read_text())
        entries = audit['editions']
        held = audit['held']
        prior = [row for path in HERE.glob('scholarly_etext*audit.json')
                 if path.name != 'scholarly_etext_croala-extra_audit.json'
                 for row in json.loads(path.read_text())['editions']]
        self.assertEqual(len(entries), 8)
        self.assertEqual(len(held), 36)
        self.assertEqual(len({r['id'] for r in entries + held}), 44)
        self.assertEqual(sum(r['body_units'] for r in entries), 12060)
        for field in ('id', 'path', 'source_sha256'):
            self.assertEqual(len({r[field] for r in entries}), len(entries))
            self.assertFalse({r[field] for r in entries} & {r[field] for r in prior})
        for row in entries:
            self.assertEqual(row['licence'], 'CC0-1.0')
            self.assertEqual(row['rights_uri'], GRANTS[row['licence']])
            self.assertIn('CC0 1.0 Universal Licence applies to this document', row['publication_statement'])
            self.assertEqual(row['decision'], 'publish-tier-a')
            self.assertEqual(row['language'], 'la')
            self.assertIn(audit['croala_revision'], row['url'])
            self.assertTrue(row['base_edition'] and row['notes'])
            for field in ('source_sha256', 'sha256', 'uncompressed_sha256'):
                self.assertRegex(row[field], r'^[0-9a-f]{64}$')
        self.assertTrue(all(r['decision'] == 'hold' for r in held))
