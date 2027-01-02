"""Synthetic no-model tests for the predeclared reject-only audit."""
import unittest
from copy import deepcopy
import numpy as np
from benchmark_ces_baseline_veto import audit, ordered_without_endpoint, veto, verify_replay
from unittest.mock import patch


class BaselineVetoTest(unittest.TestCase):
    def setUp(self):
        self.labels=[('opaque',0,j) for j in range(6)]
        self.valid=[np.ones(6,dtype=bool) for _ in range(6)]
        self.ordered=np.eye(6)
        self.scrambled=np.fliplr(np.eye(6))
        self.weak=.1*self.scrambled

    def test_endpoint_excluded_and_remaining_order(self):
        self.assertTrue(ordered_without_endpoint(self.ordered,0,0,*self.valid[:2]))
        only=np.zeros((6,6));only[0,0]=1
        self.assertFalse(ordered_without_endpoint(only,0,0,*self.valid[:2]))

    def test_reject_only_when_order_and_mini_disagree(self):
        b={(0,5)}
        self.assertEqual(veto(self.scrambled,self.scrambled,self.weak,
                              self.valid,self.labels,b),b)
        self.assertEqual(veto(self.scrambled,self.ordered,self.weak,
                              self.valid,self.labels,b),set())
        self.assertEqual(veto(self.scrambled,self.scrambled,self.scrambled,
                              self.valid,self.labels,b),set())
        self.assertEqual(veto(self.scrambled,self.scrambled,self.weak,
                              self.valid,self.labels,set()),set())

    def test_missing_evidence_and_short_parent_abstain(self):
        b={(0,5)}
        self.valid[-1][5]=False
        self.assertEqual(veto(self.scrambled,self.scrambled,self.weak,
                              self.valid,self.labels,b),set())
        self.valid[-1][5]=True
        labels=[('a',0,j) if j<3 else ('a',1,j) for j in range(6)]
        self.assertEqual(veto(self.scrambled,self.scrambled,self.weak,
                              self.valid,labels,b),set())

    def test_audit_counts_losses_and_both_null_endpoints(self):
        records={'a':dict(ids=[{0:0,1:1},{0:0,1:2}],null=[{1},{1}])}
        views={'a':{0:[[['s0','s1'],['s0','s1']],
                       [['t0','t1'],['t0','t1']]]}}
        vectors={s:np.array([1.,0.]) for s in ('s0','s1','t0','t1')}
        c=dict(w='a',gid=0,d=0,name='mixed',labels=[('a',0,0),('a',0,1)],
               source=[0,1],target=[('a',0),('a',1)],base={(0,0),(1,1)})
        with patch('benchmark_ces_baseline_veto.veto',return_value={(1,1)}):
            z=audit(records,[c],views,vectors,vectors)['totals']
            self.assertEqual((z['removedWrong'],z['lostCorrect'],
                              z['removedSourceNull'],z['removedTargetNull']),(1,0,1,1))
            self.assertTrue(z['useful'])
        with patch('benchmark_ces_baseline_veto.veto',return_value={(0,0)}):
            z=audit(records,[c],views,vectors,vectors)['totals']
            self.assertFalse(z['safe'])
            self.assertEqual(z['lostCorrect'],1)

    def test_exact_receipt_validation(self):
        keys=('revision','sourcePins','coverage','windowWidth','samplePeriod',
              'guardSha256','rescueSha256','guardPolicy','rescuePolicy',
              'originalPolicy','report','readerPromotion')
        expected={k:None for k in keys}
        expected['report']={'changedEdges':[['a',0]]}
        expected['encodings']={m:dict(inputSha256='a',vectorSha256='b') for m in ('e5','minilm')}
        actual=deepcopy(expected);actual['report']['changedEdges']=[('a',0)]
        verify_replay(actual,expected)
        actual['report']['changedEdges']=[('a',1)]
        with self.assertRaisesRegex(ValueError,'report'):verify_replay(actual,expected)
        actual=deepcopy(expected);actual['encodings']['minilm']['vectorSha256']='x'
        with self.assertRaisesRegex(ValueError,'minilm'):verify_replay(actual,expected)


if __name__=='__main__':unittest.main()
