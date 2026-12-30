"""Tests for held-out translator and exact-edge semantic qualification."""
import unittest
import hashlib
import json
from pathlib import Path
from collections import Counter
import numpy as np

from benchmark_cited_semantic import (
    TRAIN, DEV, TEST, GRID, cases, choose, evidence_features, evaluate,
    node, propose, scenarios, text_fingerprints, natural_scenarios, choose_guard, check_fresh,
)
from semantic_lexical_corroboration import Lexicon


class CitedSemanticTest(unittest.TestCase):
    def test_strictly_disjoint_translator_families(self):
        self.assertFalse(set(TRAIN)&set(DEV))
        self.assertFalse(set(TRAIN)&set(TEST))
        self.assertFalse(set(DEV)&set(TEST))
        for translator in TEST.values():
            self.assertNotIn(translator, TRAIN.values())
            self.assertNotIn(translator, DEV.values())

    def test_full_pool_competition_and_permutation(self):
        a=np.array([[1.,0.,0.],[0.,1.,0.],[0.,0.,1.]])
        b=np.array([[.8,.6,0.],[0.,0.,1.]])
        empty=Lexicon((),(),0)
        terms=[frozenset() for _ in a], [frozenset() for _ in b]
        prev,f=evidence_features(a,b,*terms,empty)
        pol=dict(family='semantic',cosine=.55,gap=.001,rankGap=.001,unionGain=0.,lexCount=1)
        out=propose(prev,f,pol)
        self.assertEqual(prev,{(0,0),(2,1)})
        self.assertEqual(out,{(0,0),(1,0),(2,1)})
        self.assertEqual(propose(prev,f,pol|{'family':'lexical'}),prev)
        # Reordering independent candidate pools cannot change reference edges.
        ix,iy=[2,0,1],[1,0]
        pp,ff=evidence_features(a[ix],b[iy],*([terms[0][i] for i in ix],
                                [terms[1][j] for j in iy]),empty)
        self.assertEqual({(ix[i],iy[j]) for i,j in propose(pp,ff,pol)},out)
        # A close additional competitor prevents a unique top-two claim.
        aa=np.vstack([a,[0.,1.,0.]])
        p2,f2=evidence_features(aa,b,[frozenset()]*4,[frozenset()]*2,empty)
        self.assertEqual(propose(p2,f2,pol),p2)

    def test_baseline_preserved_and_additions_abstain_on_conflict(self):
        p={(0,0)}
        f=dict(kind='split',cosine=.9,gap=.1,rankGap=.1,unionGain=.1,lexGap=1.,lexCount=2)
        pol=GRID[0]
        self.assertEqual(propose(p,[dict(f,edge=(1,0)),dict(f,edge=(2,0))],pol),p)
        self.assertEqual(propose(p,[dict(f,edge=(1,0))],pol),p|{(1,0)})

    def test_exact_edge_selection_not_net_false_count(self):
        # Even with two correct opportunities, one additional false edge
        # makes every policy that accepts that edge ineligible.
        a=[('a',frozenset({1}),'1:1'),('b',frozenset({2}),'2:2')]
        b=[('x',frozenset({1}),'1:1'),('y',frozenset({2}),'2:2')]
        feats=[dict(kind='split',edge=(1,0),cosine=.99,gap=.2,rankGap=.2,
                    unionGain=.2,lexGap=.2,lexCount=10)]
        c=[('case',a,b,{(0,0),(1,1)},{(0,0)},feats)]
        policy,_=choose(c)
        self.assertIsNone(policy)
        nums,_=evaluate(c,GRID[0],True)
        self.assertEqual((nums['newWrong'],nums['lostCorrect']),(1,0))

    def test_no_order_or_label_in_scorer_and_gold_for_omission(self):
        def row(i,j):
            return dict(id=f'{i}:{j}',source=f'ar{i}:{j}',target=f'la{i}:{j}')
        panel={'blocks':[[row(i,i),row(i+1,i+1),row(i,i+1)] for i in (0,2,4,6)]}
        sc={k:(a,b) for k,a,b in scenarios(panel)}
        for name,(a,b) in sc.items():
            n=sum(bool(x[1]&y[1]) for x in a for y in b)
            if 'disjoint' in name:
                self.assertEqual(n,0)
            elif name.startswith('split-') and 'missing' not in name:
                self.assertEqual(n,8)
        self.assertEqual(node(row(0,1),'source')[1],frozenset({0,1}))

    def test_real_shared_arabic_coordinates_are_reference_only(self):
        def row(i,start,end):
            return dict(id=f'{i}:{i}',arabic=[start,end],source=f'ar{i}',target=f'la{i}')
        h,j=TEST
        coarse=[[row(i,i*4,i*4+4)] for i in range(4)]
        fine=[[row(i*2,i*4,i*4+2),row(i*2+1,i*4+2,i*4+4)] for i in range(4)]
        data={'pairs':{h:{'latinId':h,'naturalBlocks':coarse},
                       j:{'latinId':j,'naturalBlocks':fine}}}
        for name,a,b in natural_scenarios(data):
            gold=sum(bool(x[1]&y[1]) for x in a for y in b)
            if name.endswith('/complete'):
                self.assertEqual(gold,8)
            if name.endswith('/disjoint'):
                self.assertEqual(gold,0)

    def test_published_transfer_receipts(self):
        root=Path(__file__).resolve().parents[1]/'docs/benchmarks'
        dev_path=root/'ari06-cited-semantic-development.json'
        dev=json.loads(dev_path.read_text())
        self.assertIn(dev['selected'],GRID)
        guard_path=root/'ari06-cited-semantic-guard.json'
        guard=json.loads(guard_path.read_text())
        self.assertEqual(guard['selected'],choose_guard(dev['grid'])['policy'])
        self.assertEqual(guard['developmentReceiptSha256'],hashlib.sha256(dev_path.read_bytes()).hexdigest())
        for stage in ('holdout','natural','confirmation'):
            path=root/f'ari06-cited-semantic-{stage}.json'
            data=json.loads(path.read_text())
            self.assertEqual(data['developmentReceiptSha256'],hashlib.sha256(dev_path.read_bytes()).hexdigest())
            self.assertEqual(data['selected'],guard['selected'] if stage=='confirmation' else dev['selected'])
            if stage=='confirmation':
                self.assertEqual(data['guardReceiptSha256'],hashlib.sha256(guard_path.read_bytes()).hexdigest())
                self.assertEqual(data['priorCoordinateOverlap'],0)
                self.assertEqual(data['priorNormalizedTextOverlap'],0)
            self.assertFalse(data['readerPromotion'])
            self.assertEqual(data['normalizedTextOverlap'],0)
            self.assertFalse(set(data['holdout']['packs']) & (set(dev['train']['packs'])|set(dev['development']['packs'])))
            total=Counter()
            for row in data['cases'].values():
                total.update({k:v for k,v in row.items() if isinstance(v,int)})
                self.assertEqual(row['gainedCorrect'],len(row['addedCorrect']))
                self.assertEqual(row['newWrong'],len(row['addedWrong']))
                self.assertEqual(row['correct'],row['baselineCorrect']+row['gainedCorrect']-row['lostCorrect'])
                self.assertEqual(row['wrong'],row['baselineWrong']+row['newWrong'])
            self.assertEqual(dict(total),data['summary'])
            self.assertEqual(data['qualified'],total['gainedCorrect']>0 and total['lostCorrect']==total['newWrong']==0)

    def test_confirmation_disallows_reused_source_intervals(self):
        def data(a,b,text):
            return {'pairs':{'p':{'rows':[{'arabic':[a,b],'source':text,'target':text+' x'}]}}}
        check_fresh(data(4,8,'fresh'),[data(0,4,'old')])
        with self.assertRaises(ValueError):
            check_fresh(data(3,8,'fresh'),[data(0,4,'old')])
        with self.assertRaises(ValueError):
            check_fresh(data(4,8,'old'),[data(0,4,'old')])

    def test_normalized_exact_overlap(self):
        one={'pairs':{'a':{'rows':[{'source':'أبج','target':'LÁTIN'}]}}}
        two={'pairs':{'b':{'rows':[{'source':'ابج','target':'Latin'}]}}}
        self.assertEqual(text_fingerprints(one),text_fingerprints(two))


if __name__=='__main__':
    unittest.main()
