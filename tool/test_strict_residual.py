import json
from pathlib import Path
import unittest

import numpy as np

from benchmark_strict_residual import edge_delta, evidence, predict, safe, full_rank, margin, policies
from benchmark_window_support import apply_policy, support
from audit_window_edge_safety import summarize
from prepare_strict_residual import norm

ROOT = Path(__file__).resolve().parent.parent/'docs'/'benchmarks'


class StrictResidualTests(unittest.TestCase):
    def test_equal_counts_can_hide_a_new_wrong_and_lost_correct(self):
        gold={(0,0),(1,1)}
        old={(0,0),(2,1)}; new={(1,1),(2,0)}
        self.assertEqual(len(old & gold),len(new & gold))
        self.assertEqual(len(old-gold),len(new-gold))
        d=edge_delta(old,new,gold)
        self.assertEqual(d['newWrong'],[(2,0)])
        self.assertEqual(d['lostCorrect'],[(0,0)])
        self.assertFalse(safe(d))
        self.assertEqual(summarize([{'edgeChanges':d}])['newWrong'],1)

    def test_wrong_removed_does_not_compensate_for_new_wrong(self):
        gold={(0,0),(1,1)}
        old={(0,0),(2,0),(2,1)}; new={(0,0),(1,1),(3,2)}
        self.assertGreater(len(new & gold),len(old & gold))
        self.assertLess(len(new-gold),len(old-gold))
        self.assertFalse(safe(edge_delta(old,new,gold)))

    def test_add_correct_keep_old_wrong_is_relative_not_absolute(self):
        d=edge_delta({(0,0),(2,0)},{(0,0),(2,0),(1,1)},{(0,0),(1,1)})
        self.assertTrue(safe(d)); self.assertEqual(d['addedCorrect'],[(1,1)])

    def test_tied_rank_is_pessimistic(self):
        m=np.array([[.9,.9,.4],[.8,.2,.3],[.1,.2,.1]])
        self.assertEqual(full_rank(m,0,0),2)
        self.assertEqual(margin(m,0,0),0.)

    def test_conflicts_abstain_and_baseline_preserved(self):
        def c(edge):return dict(edge=edge,raw=.92,vote_count=3,margin=.02,full_rank=2,alternative=True)
        policy=dict(floor=.84,votes=3,margin=.005,rank=3,anchors=2,coverage=0.,alternative=True)
        ev=({(0,0),(1,1)},2,5,5,[c((2,2)),c((2,3)),c((4,4))])
        self.assertEqual(predict(ev,policy),{(0,0),(1,1),(4,4)})
        self.assertEqual(predict(ev,dict(policy,anchors=3)),ev[0])
        self.assertEqual(predict(ev,None),ev[0])

    def test_label_blind_baseline_parity_and_transpose(self):
        rng=np.random.default_rng(42)
        for _ in range(12):
            v=rng.normal(size=(11,9));v/=np.linalg.norm(v,axis=1,keepdims=True)
            a=[dict(ref=str(i),windows=[i]) for i in range(5)]
            b=[dict(ref=str(i),windows=[i+5]) for i in range(6)]
            ev=evidence(a,b,v)
            self.assertEqual(ev[0],apply_policy(support(a,b,v),None))
            a2=[dict(r,ref='unrelated') for r in a]
            self.assertEqual(ev,evidence(a2,b,v))
            rev=evidence(b,a,v)
            policy=dict(floor=.70,votes=2,margin=0.,rank=5,anchors=2,coverage=0.,alternative=False)
            self.assertEqual(predict(ev,policy),{(j,i) for i,j in predict(rev,policy)})

    def test_normalization_cross_witness(self):
        self.assertEqual(norm('ά   ἄ'),norm('ά ἄ'))

    def _check_receipts(self, prefix, generation):
        dev_raw=(ROOT/(prefix+'-development.json')).read_bytes()
        qual_raw=(ROOT/(prefix+'-qualification.json')).read_bytes()
        from hashlib import sha256
        dev,qual=map(json.loads,(dev_raw,qual_raw))
        self.assertEqual(qual['developmentReceiptSha256'],sha256(dev_raw).hexdigest())
        self.assertEqual(dev['selected'],qual['selected'])
        self.assertIn(dev['selected'],policies(generation))
        self.assertEqual(dev['gridSize'],len(policies(generation)))
        self.assertTrue(dev['result']['safe'])
        self.assertGreater(dev['result']['addedCorrect'],0)
        self.assertFalse(dev['readerPromotion']); self.assertFalse(qual['readerPromotion'])
        for rec in (dev,qual):
            result=rec['result']; cases=result['cases']
            self.assertEqual(result['safe'],all(safe(c['edgeChanges']) for c in cases))
            for k in ('lostCorrect','newWrong','addedCorrect','removedWrong'):
                self.assertEqual(result[k],sum(len(c['edgeChanges'][k]) for c in cases))
            self.assertEqual(result['correct']-rec['baseline']['correct'],result['addedCorrect']-result['lostCorrect'])
            self.assertEqual(result['wrong']-rec['baseline']['wrong'],result['newWrong']-result['removedWrong'])
            self.assertTrue(all(a['truncated']==0 for a in rec['audits']))
            for panel in rec['panels']:
                self.assertNotIn('cases',panel);self.assertNotIn('rows',panel)
        self.assertEqual(qual['qualified'],qual['result']['safe'] and qual['result']['addedCorrect']>0)
        self.assertFalse(set(p['id'] for p in dev['panels']) & set(p['id'] for p in qual['panels']))
        return dev,qual

    def test_first_frozen_retrieval_result(self):
        dev,qual=self._check_receipts('strict-residual',1)
        self.assertFalse(qual['qualified'])
        self.assertEqual(qual['result']['addedCorrect'],13)
        self.assertEqual(qual['result']['newWrong'],5)
        rows=[c for c in qual['result']['cases'] if c['panel'].startswith('ugarit-')]
        self.assertEqual(sum(len(c['edgeChanges']['addedCorrect']) for c in rows),11)
        self.assertTrue(all(safe(c['edgeChanges']) for c in rows))

    def test_second_frozen_retrieval_result(self):
        dev,qual=self._check_receipts('strict-residual-v2',2)
        self.assertFalse(qual['qualified'])
        self.assertEqual(qual['result']['addedCorrect'],0)
        self.assertEqual(qual['result']['newWrong'],7)
        replay=json.loads((ROOT/'strict-residual-v1-second-replay.json').read_bytes())
        self.assertFalse(replay['qualified'])
        self.assertEqual(replay['result']['newWrong'],13)
        self.assertEqual(replay['audits'],qual['audits'])

    def test_frozen_prior_policy_replay(self):
        data=json.loads((ROOT/'window-exact-edge-replay.json').read_bytes())
        self.assertFalse(data['readerPromotion'])
        sentence=data['bundles'][1]['results']['directional_vs_baseline']
        self.assertTrue(sentence['passed']);self.assertEqual(sentence['addedCorrect'],1)
        historical=data['bundles'][2]['results']
        self.assertTrue(historical['raw_split_vs_baseline']['passed'])
        self.assertEqual(historical['raw_split_vs_baseline']['addedCorrect'],13)
        self.assertEqual(historical['hybrid_vs_raw']['newWrong'],2)
        self.assertFalse(historical['hybrid_vs_raw']['passed'])


if __name__=='__main__':unittest.main()
