"""Lightweight regressions, no network/model inference or new CI jobs."""
import unittest
import json
from pathlib import Path
from hashlib import sha256
import numpy as np
from benchmark_labse_historical_recovery import (DEV_WORKS, QUAL_WORKS, admit, evaluate, geometry, project, human_excerpt, GRID, HUMAN_GRID, DOC_GRID, HUMAN_WORKS, HUMAN_QUAL_WORKS)
from benchmark_verse_window_expansion import WORKS as FIRST_WORKS


class LabseRecoveryTest(unittest.TestCase):
    def test_projection_is_dense_tanh_then_unit_norm(self):
        x=np.array([[1.,-2.]])
        w=np.array([[.2,.3],[.4,.5]])
        b=np.array([.1,.3]);expected=np.tanh(x@w.T+b);expected/=np.linalg.norm(expected,axis=1)[:,None]
        np.testing.assert_allclose(project(x,w,b),expected)

    def test_strict_order_excludes_self_and_crossing(self):
        self.assertTrue(geometry([(10,30),(14,34)],12,32,4,0,'flank'))
        self.assertFalse(geometry([(12,32),(14,34)],12,32,4,0,'flank'))
        self.assertFalse(geometry([(10,34),(14,30)],12,32,8,2,'chain'))
        self.assertFalse(geometry([(10,29),(14,34)],12,32,4,0,'flank'))
        self.assertTrue(geometry([(8,28),(10,30),(16,36)],12,32,4,0,'chain'))
        self.assertFalse(geometry([(8,28),(10,30)],12,32,4,0,'chain'))

    def test_collision_and_new_errors_are_not_net_errors(self):
        def f(s,v,t,truth):
            return dict(edge=(s,v,t),truth=truth,raw=.8,margin=.1,rawDeficit=0.,e5=.9,mini=.7,agreement=.02,anchors=[(s-1,t-1),(s+1,t+1)])
        p=(.60,.015,.05,.35,'flank',4,0);a=f(12,'w',32,'correct');b=f(12,'v',42,'wrong');c=f(13,'w',32,'wrong')
        self.assertEqual(admit([a,b,c],p),[]);self.assertEqual(admit([a],p),[a])
        case=dict(w='w',g=0,d=0,name='shifted',fullGold=20,poolGold=0,expandedGold=20,base={(1,'w',2):'wrong',(2,'w',3):'correct'},offers=[a,f(15,'v',40,'wrong')])
        r=evaluate([case],p);self.assertEqual((r['baselineWrong'],r['baselineCorrect'],r['addCorrect'],r['newWrong'],r['lostCorrect']),(1,1,1,1,0));self.assertFalse(r['safe'])
        case['offers']=[f(12,'w',32,'unknown')];self.assertFalse(evaluate([case],p)['safe'])

    def test_independent_excerpt_does_not_count_clipped_group_as_gold(self):
        docs=[list(map(str,range(10))),list(map(str,range(10)))];groups=[((0,),(0,)),((1,2),(1,3)),((3,),(2,))]+[((i,),(i,)) for i in range(4,10)]
        # Starts at 2, clipping the group.
        r=human_excerpt(docs,groups,3,{},width=6)
        self.assertIn(0,r['unknown'][0]);self.assertIn(1,r['unknown'][1]);self.assertEqual(r['opposite'][0][0],0);self.assertEqual(r['counts']['nullGroups'],0)

    def test_receipt_freeze_and_exact_accounting(self):
        root=Path(__file__).resolve().parents[1]/'docs'/'benchmarks'
        raw=(root/'labse-historical-development.json').read_bytes();dev=json.loads(raw)
        q=json.loads((root/'labse-historical-qualification.json').read_bytes())
        h=json.loads((root/'labse-historical-human-transfer.json').read_bytes())
        self.assertEqual(len(dev['grid']),len(GRID));self.assertEqual({tuple(r[0]) for r in dev['grid']},set(GRID))
        self.assertEqual(dev['selected'],[.40,.005,.15,.20,'chain',8,1]);self.assertEqual(dev['displacedSha256'],sha256((root/'window-expansion-displaced-verse.json').read_bytes()).hexdigest())
        for receipt in (q,h):
            self.assertEqual(receipt['frozenSha256'],sha256(raw).hexdigest());self.assertEqual(receipt['selected'],dev['selected']);self.assertIsNone(receipt['grid'])
        for receipt in (dev,q,h):
            self.assertFalse(receipt['readerPromotion']);r=receipt['report'];t=r['totals'];prior=receipt['priorTotals']
            for k in ('Correct','Wrong','Unknown'):
                self.assertEqual(t['baseline'+k],prior['baseline'+k]+prior['add'+k]);self.assertEqual(t['add'+k],sum(e[-1]==k.lower() for e in r['changedEdges']))
                self.assertEqual(t['add'+k],sum(x['add'+k] for x in r['perWork'].values()));self.assertEqual(t['add'+k],sum(x['add'+k] for x in r['perScenario'].values()))
            self.assertEqual(t['lostCorrect'],0);self.assertEqual(t['safe'],not(t['newWrong'] or t['newUnknown']))
            self.assertEqual(len(r['changedEdges']),len({tuple(e) for e in r['changedEdges']}))
            unique={(w,s,k) if d==0 else (w,k,s) for w,g,d,n,s,v,k,truth in r['changedEdges'] if truth=='correct'}
            self.assertEqual(t['uniqueCorrect'],len(unique))
        self.assertEqual((dev['report']['totals']['addCorrect'],dev['report']['totals']['uniqueCorrect']),(508,128))
        self.assertEqual((q['report']['totals']['addCorrect'],q['report']['totals']['uniqueCorrect']),(549,143))
        for receipt in (dev,q):self.assertTrue(receipt['report']['totals']['safe'])
        self.assertFalse((set(dev['sourcePins'])&set(q['sourcePins']))-{'StatResGNT'})
        self.assertEqual((h['report']['totals']['addCorrect'],h['report']['totals']['newWrong'],h['report']['totals']['newUnknown']),(443,177,4))
        self.assertFalse(h['report']['totals']['safe'])
        hr=(root/'labse-historical-human-refinement.json').read_bytes();hd=(root/'labse-historical-human-document-development.json').read_bytes();hraw=(root/'labse-historical-human-transfer.json').read_bytes()
        for receipt,grid in ((json.loads(hr),HUMAN_GRID),(json.loads(hd),DOC_GRID)):
            self.assertEqual(receipt['humanPriorSha256'],sha256(hraw).hexdigest());self.assertEqual(receipt['historicalFrozenSha256'],sha256(raw).hexdigest());self.assertEqual({tuple(r[0]) for r in receipt['grid']},set(grid));self.assertIsNone(receipt['selected']);self.assertFalse(any(row[1] and row[3]==row[4]==0 for row in receipt['grid']));self.assertEqual(receipt['report']['totals']['addCorrect'],0);self.assertFalse(receipt['readerPromotion'])
        self.assertEqual(json.loads(hd)['failedLocalSha256'],sha256(hr).hexdigest())
        self.assertFalse(set(HUMAN_WORKS)&set(HUMAN_QUAL_WORKS))

    def test_holdout_translators_and_passages_are_disjoint(self):
        old={**FIRST_WORKS,**DEV_WORKS}
        self.assertFalse(set(old)&set(QUAL_WORKS))
        def ranges(works):return {(book,ch) for book,*spans in works.values() for lo,hi in spans for ch in range(lo,hi+1)}
        self.assertFalse(ranges(old)&ranges(QUAL_WORKS))


if __name__=='__main__':unittest.main()
