import json
from pathlib import Path
import unittest
import xml.etree.ElementTree as ET

import numpy as np

from prepare_natural_boundary_gold import groups
from benchmark_natural_boundary_gold import (accepts, align, evaluate_groups, parent_support,
                                             select_gate, span_scores, fallback_accepts, extend_baseline)


class NaturalBoundaryTest(unittest.TestCase):
    def test_receipt_keeps_full_parent_and_short_parent_outcomes_separate(self):
        receipt=json.loads(Path(__file__).with_name('ari06_natural_boundary_receipt.json').read_text())
        self.assertEqual(sum(r['unique_vectors'] for r in receipt['local_artifacts'].values()),821)
        result=receipt['results']
        for split in ('development','qualification','confirmation'):
            evidence=result[f'fallback_{split}']
            self.assertEqual(evidence['parent_lost'],0)
            self.assertFalse(any('parent_absent' in k or 'cross_work' in k for k in evidence['parent_only']))
        self.assertEqual(result['fallback_confirmation']['fallback_lost'],1)
        self.assertGreater(result['short_parent_16']['qualification']['parent_only']['missing_work:parent_absent'],0)
        self.assertGreater(result['boundaries']['qualification']['Emma']['extension_new_wrong'],0)

    def test_group_cut_preserves_natural_null_and_distinguishes_unknown(self):
        source = dict.fromkeys(('a','b','c','d','e','f'))
        target = dict.fromkeys(('x','y','z','u','v','w'))
        root = ET.fromstring('''<cesAlign><link xtargets="a;x y"/>
          <link xtargets="b;"/><link xtargets=";z"/>
          <link xtargets="c d;u v"/><link xtargets="e f;w"/></cesAlign>''')
        self.assertEqual(groups(root,[source,target],4), [
            {'units':[[0],[0,1]],'status':'covered'},
            {'units':[[1],[]],'status':'absent'},
            {'units':[[],[2]],'status':'absent'},
            {'units':[[2,3],[3]],'status':'partial'},
        ])
        self.assertEqual(groups(root,[source,target],5)[-1], {'units':[[4],[]],'status':'unknown'})

    def test_duplicate_annotation_rejected(self):
        root = ET.fromstring('<cesAlign><link xtargets="a;x"/><link xtargets="a;"/></cesAlign>')
        with self.assertRaises((ValueError, AssertionError)):
            groups(root,[{'a':''},{'x':''}],1)

    def test_parent_support_order_repetitions_and_gaps(self):
        self.assertEqual(parent_support(np.eye(4)), 1.)
        self.assertEqual(parent_support(np.fliplr(np.eye(4))), .25)
        self.assertEqual(parent_support(np.ones((4,4))), 0.)
        self.assertEqual(parent_support(np.eye(4)[[0,2,3]]), 1.)

    def test_gate_calibrates_rejection_without_sacrificing_compatible(self):
        base = dict(score=.88, margin=.04, contrast=None, support=1, reciprocal=True)
        positive = dict(base, outcome='compatible',parent=.45)
        negative = dict(base, outcome='parent_absent',parent=.1)
        policy = select_gate([positive,negative])
        self.assertTrue(accepts(positive,policy))
        self.assertFalse(accepts(negative,policy))

    def test_reciprocal_fallback_never_bypasses_parent_gate(self):
        base=dict(parent=.5,support=0,reciprocal=True,margin=.02)
        self.assertTrue(fallback_accepts(base,.15,.01))
        self.assertFalse(fallback_accepts(dict(base,parent=.1),.15,.01))
        self.assertFalse(fallback_accepts(dict(base,margin=.001),.15,.01))

    def test_extension_preserves_existing_anchors_and_abstains_on_competition(self):
        base=[((0,),(0,)),((2,),(1,))]
        sim=np.array([[.99,.1],[.93,.91],[.1,.99]])
        self.assertEqual(extend_baseline(sim,base,.9,.01),[((0,1),(0,)),((2,),(1,))])
        # Distinct eligible left/right proposals for one anchor are ambiguous.
        sim=np.array([[.95],[.99],[.96]])
        self.assertEqual(extend_baseline(sim,[((1,),(0,))],.9,.01),[((1,),(0,))])

    def test_group_exact_is_not_edge_or_partial_accuracy(self):
        gold = [{'units':[[0],[0,1]],'status':'covered'},
                {'units':[[1],[]],'status':'absent'},
                {'units':[[2],[2]],'status':'partial'}]
        scores = evaluate_groups(gold,[((0,),(0,)),((1,),(1,)),((2,),(2,))])
        self.assertEqual(scores['exact'],0)
        self.assertEqual(scores['correct_edges'],{(0,0)})
        self.assertEqual(scores['wrong_edges'],{(1,1)})
        self.assertEqual(scores['absent_units'],1)
        self.assertEqual(scores['uncertain'],1)
        self.assertEqual(evaluate_groups(gold,[((0,),(0,1))])['exact_multi'],1)

    def test_dp_recovers_split_and_leaves_omission(self):
        x = np.array([[1.,0.],[0.,-1.],[0.,1.]])
        y = np.array([[.9,.1],[.9,-.1],[0.,1.]])
        scores = span_scores(x,y,3)
        result = align(scores,3,3,.8,.02,3)
        self.assertEqual(result,[((0,),(0,1)),((2,),(2,))])


if __name__ == '__main__':
    unittest.main()
