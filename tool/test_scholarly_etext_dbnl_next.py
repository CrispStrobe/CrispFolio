import json
from pathlib import Path
import unittest
from mirror_scholarly_etexts import PD


class DbnlNextAudit(unittest.TestCase):
    def test_exact_disjoint_reviewed_selections(self):
        root = Path(__file__).parent
        current = root / 'scholarly_etext_dbnl-next_audit.json'
        audit = json.loads(current.read_text())
        rows = audit['editions']
        self.assertEqual(len(rows), 17)
        self.assertEqual(len({r['cache'] for r in rows}), 16)
        self.assertEqual(len({r['path'] for r in rows}), 17)
        self.assertEqual(len({r['uncompressed_sha256'] for r in rows}), 17)
        self.assertTrue(all(r['provider']=='dbnl' and r['decision']=='publish-tier-a'
                            and r['language']=='dum' and r['licence']==PD for r in rows))
        for r in rows:
            self.assertTrue(r['base_edition'] and r['edition_statement'])
            self.assertEqual(r['indices'], sorted(set(r['indices'])))
            for k in ('rights_sha256','source_sha256','uncompressed_sha256','sha256'):
                self.assertRegex(r[k], r'^[0-9a-f]{64}$')
            self.assertGreater(r['body_units'], 100)
            self.assertTrue(r['edition_url'].endswith('/colofon.php'))
        previous = [r for f in root.glob('scholarly_etext*_audit.json') if f!=current
                    for r in json.loads(f.read_text()).get('editions',[])]
        for k in ('id','path','source_sha256','uncompressed_sha256'):
            self.assertFalse({r[k] for r in rows} & {r.get(k) for r in previous})
        paired = [r for r in rows if r['cache']=='_bea001beat10.xml']
        self.assertEqual([r['indices'] for r in paired], [[2],[4]])
        lancelot = next(r for r in rows if r['id']=='dbnl-roman-van-lancelot-jonckbloet-iii-iv')
        self.assertEqual(lancelot['indices'], list(range(26,125)))
        self.assertEqual(sum(r['quality']=='historical-edition-transcription' for r in rows), 2)
        self.assertEqual(sum('transitional' in r['notes'] for r in rows), 2)


if __name__ == '__main__':
    unittest.main()
