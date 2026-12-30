"""Tiny no-model checks for independently positioned CES parent windows."""
import unittest
import json
from hashlib import sha256
from pathlib import Path

from benchmark_ces_blind_windows import projected, plans, verdict, evaluate, WIDTH, PERIOD


class BlindWindowTest(unittest.TestCase):
    def test_projected_windows_do_not_use_gold(self):
        self.assertEqual(projected(0,40,80),0)
        self.assertEqual(projected(1,40,80),2)
        self.assertEqual(projected(2,40,80),4)
        self.assertEqual(projected(0,1,1),0)
        def record():
            return dict(docs=[['x']*40,['y']*80],panels=[{0:list(range(16)),1:list(range(16,32)),2:list(range(32,40))},{i:list(range(i*16,(i+1)*16)) for i in range(5)}],selected=[[1],[]],ids=[{},{}])
        records={'a':record(),'b':record()};a=list(plans(records))
        records['a']['ids']=[{16:999},{16:999}]
        self.assertEqual(a,list(plans(records)))
        for w,g,d,name,labels in a:
            if name=='neighbors':self.assertEqual({h for v,h,j in labels},{1,2,3})
            if name=='withheld':self.assertEqual(len(labels),47)

    def test_full_denominator_includes_gold_outside_pool_and_native_null(self):
        records={'a':dict(ids=[{0:0,1:1,2:2},{0:1,1:1,2:2}],null=[{0},set()],opposite=[{0:0,1:2,2:1},{}])}
        c=dict(w='a',gid=0,d=0,name='projected',source=[0,1,2],target=[('a',0),('b',0)],base={(0,0)},guard=[],rescue=[])
        self.assertFalse(verdict(records,c,0,0));self.assertTrue(verdict(records,c,1,0));self.assertFalse(verdict(records,c,1,1))
        t=evaluate(records,[c],None,None)['totals']
        self.assertEqual((t['fullGold'],t['poolGold'],t['baseWrong'],t['baseNaturalNull']),(3,1,1,1))

    def test_receipt_freezes_and_full_denominators(self):
        p=Path(__file__).resolve().parents[1]/'docs'/'benchmarks';d=json.loads((p/'ces-blind-windows-corroboration.json').read_bytes())
        self.assertEqual(d['guardSha256'],sha256((p/'alibi-leaf-guard-development.json').read_bytes()).hexdigest())
        self.assertEqual(d['rescueSha256'],sha256((p/'alibi-leaf-rescue-development.json').read_bytes()).hexdigest())
        self.assertEqual((d['windowWidth'],d['samplePeriod']),(WIDTH,PERIOD))
        t=d['report']['totals'];self.assertGreater(t['fullGold'],t['poolGold']);self.assertEqual(t['lostCorrect'],0)
        self.assertEqual(t['newWrong'],sum(not e[-1] for e in d['report']['changedEdges']))
        self.assertEqual(t['newCorrect'],sum(e[-1] for e in d['report']['changedEdges']))
        self.assertEqual(t['safe'],t['newWrong']==0)
        self.assertFalse(d['readerPromotion'])


if __name__=='__main__':unittest.main()
