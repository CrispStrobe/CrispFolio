import json
from pathlib import Path
import unittest
from mirror_scholarly_etexts import PD

class DbnlFurtherAudit(unittest.TestCase):
    def test_exact_disjoint_reviewed_selections(self):
        root=Path(__file__).parent
        current=root/'scholarly_etext_dbnl-further_audit.json'
        audit=json.loads(current.read_text())
        rows=audit['editions']
        self.assertEqual(len(rows),16)
        self.assertEqual(len(audit['held']),13)
        self.assertEqual(len({r['cache'] for r in rows}),16)
        self.assertEqual(sum(r['language']=='dum' for r in rows),15)
        self.assertEqual(sum(r['language']=='gml' for r in rows),1)
        self.assertEqual(sum(r['body_units'] for r in rows),2098814)
        self.assertTrue(all(r['provider']=='dbnl' and r['decision']=='publish-tier-a'
                            and r['licence']==PD for r in rows))
        for r in rows:
            self.assertTrue(r['base_edition'] and r['edition_statement'])
            self.assertEqual(r['indices'],sorted(set(r['indices'])))
            for k in ('rights_sha256','source_sha256','uncompressed_sha256','sha256'):
                self.assertRegex(r[k],r'^[0-9a-f]{64}$')
            self.assertGreater(r['body_units'],100)
            self.assertTrue(r['edition_url'].endswith('/colofon.php'))
        previous=[r for f in root.glob('scholarly_etext*_audit.json') if f!=current
                  for r in json.loads(f.read_text()).get('editions',[])]
        for k in ('id','path','source_sha256','uncompressed_sha256'):
            self.assertEqual(len({r[k] for r in rows}),len(rows))
            self.assertFalse({r[k] for r in rows}&{r.get(k) for r in previous})
        by_id={r['id']:r for r in rows}
        self.assertEqual(by_id['dbnl-spieghel-historiael-v1']['indices'],list(range(2,12)))
        self.assertEqual(by_id['dbnl-merlijn-van-vloten']['indices'],list(range(2,87)))
        self.assertEqual(by_id['dbnl-rymkronyk-woeringen-willems']['indices'],[10,11])
        self.assertEqual(by_id['dbnl-historia-souen-wysen-meisteren-lubeck']['language'],'gml')
        self.assertNotIn('_ren001reno01',{r['cache'].removesuffix('.xml') for r in rows})

if __name__=='__main__': unittest.main()
