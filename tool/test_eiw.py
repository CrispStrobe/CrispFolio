import gzip
import json
import unittest
from pathlib import Path
from mirror_eiw import coverage, snapshot, COUNTED
from eiw_openiti_candidates import audit

class CoverageTest(unittest.TestCase):
    def test_overlap_date_precision(self):
        cov={'mss':[
            {'id':'a','p':'exact','early':600,'late':650,'script':['Hijazi'],'material':'Parchment','region':'UK','r':[[0,2],[1,3]]},
            {'id':'b','p':'bounds','early':600,'late':650,'script':['Hijazi'],'material':'Parchment','region':'UK','r':[[0,6235]]},
            {'id':'c','p':'partial','early':620,'late':750,'script':[],'material':'Paper','region':'FR','r':[[3,4]]},
            {'id':'d','p':'exact','early':610,'late':650,'script':[],'material':'Paper','region':'FR','r':[[0,0]],'pen':True},
        ]}
        c,m=coverage(cov,650)
        self.assertEqual(c[:5],[1,1,1,1,0])
        self.assertEqual([x['id'] for x in m],['a'])
        self.assertEqual(coverage(cov,650,earliest=True)[0][:5],[1,1,1,2,1])
        self.assertEqual(coverage(cov,script='Hijazi')[0][:5],[1,1,1,1,0])
        self.assertEqual(coverage(cov,region='FR')[0][:5],[0,0,0,1,1])

    def test_link_is_not_edition(self):
        rows=[{"id":i,"title":i,"links":[{"label":"Fihrist","url":"https://raw.githubusercontent.com/OpenITI/0400AH/master/data/0385IbnNadim/0385IbnNadim.Fihrist/0385IbnNadim.Fihrist.JK000001-ara1"}]} for i in ("lost-a","lost-b")]
        r=audit(rows)
        self.assertEqual(r["counts"]["shared_uris"],1)
        for lead in r["leads"]:
            self.assertEqual(lead["state"],"candidate-only")
            self.assertIn("bibliographic-or-quotation-witness",lead["review_flags"])

    def test_actual_snapshot_if_present(self):
        folder=Path('eiw')
        if not (folder/'coverage.html').exists(): self.skipTest('live snapshot not cached')
        rows,cov,counts=snapshot(folder)
        self.assertEqual(sum(counts.values()),len(rows))
        c,m=coverage(cov)
        self.assertEqual(sum(x>0 for x in c),6236)
        self.assertTrue(all(x['p'] in COUNTED for x in m))

if __name__=='__main__': unittest.main()
