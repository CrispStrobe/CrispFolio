import gzip
import json
import unittest
from pathlib import Path
from mirror_eiw import coverage, snapshot, COUNTED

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

    def test_offline_reader_snapshot(self):
        path = Path(__file__).resolve().parents[1] / "app/assets/eiw_quran_coverage.json.gz"
        with gzip.open(path, "rt", encoding="utf-8") as source:
            data = json.load(source)
        self.assertEqual((data["credit"], data["licence"]), ("Early Islamic Works", "CC-BY-4.0"))
        self.assertEqual((len(data["v"]), sum(data["v"])), (114, 6236))
        self.assertEqual(len(data["mss"]), len({m["id"] for m in data["mss"]}))
        for witness in data["mss"]:
            self.assertRegex(witness["id"], r"^[a-z0-9][a-z0-9-]*$")
            self.assertLessEqual(witness["early"], witness["late"])
            for first, last in witness["r"]:
                self.assertTrue(0 <= first <= last < 6236)
        counts, selected = coverage(data)
        self.assertEqual(sum(n > 0 for n in counts), 6236)
        self.assertEqual(counts[2], sum(any(a <= 2 <= b for a, b in m["r"]) for m in selected))
        self.assertTrue(all(not m.get("pen") and m["p"] in COUNTED for m in selected))

    def test_actual_snapshot_if_present(self):
        folder=Path('eiw')
        if not (folder/'coverage.html').exists(): self.skipTest('live snapshot not cached')
        rows,cov,counts=snapshot(folder)
        self.assertEqual(sum(counts.values()),len(rows))
        c,m=coverage(cov)
        self.assertEqual(sum(x>0 for x in c),6236)
        self.assertTrue(all(x['p'] in COUNTED for x in m))

if __name__=='__main__': unittest.main()
