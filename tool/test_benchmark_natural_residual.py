"""Model-free coverage and exact safety tests for the CES residual benchmark."""
import unittest
from collections import Counter
import hashlib
import json
from pathlib import Path
import numpy as np

from benchmark_natural_residual import (exclusive,features,propose, gold_for,
    group_count,evaluate,safe,normalize,residual_margin,tokenize,chunks)

from benchmark_natural_residual_historical import components,ordered

POLICY=dict(brackets=2,rawFloor=.68,gain=0,pooledGap=0,evidence='both')


def unit(v,*terms):
    return dict(vector=np.array(v),words=8,terms=set(terms))


class NaturalResidualTest(unittest.TestCase):
    def test_complementary_content_with_two_ordered_brackets(self):
        basis=np.eye(4)
        a=[unit(v,t) for v,t in zip(basis,['first','anchor','unique','last'])]
        b=[unit(basis[0],'premier'),unit(normalize(.72*basis[1]+.694*basis[2]),
                                       'ancre','unique'),unit(basis[3],'final')]
        pairs=[('anchor','ancre')]
        base,feat=features(a,b,pairs)
        self.assertEqual(base,{(0,0),(1,1),(3,2)})
        self.assertEqual(propose(base,feat,POLICY),base|{(2,1)})
        # A non-complementary lexical term cannot corroborate the addition.
        a[1]['terms'].add('unique')
        p,f=features(a,b,pairs)
        self.assertEqual(propose(p,f,POLICY),p)

    def test_residual_requires_nonzero_complement_and_full_pool(self):
        basis=np.eye(3)
        score,margin=residual_margin(basis[0],basis[1],np.array([basis[0],basis[1],basis[2]]),1)
        self.assertAlmostEqual(score,1)
        self.assertGreater(margin,0)
        self.assertEqual(residual_margin(basis[0],basis[0],np.eye(3),1),(-1.,-1.))
        # Two parents with equal complementary content must not qualify.
        self.assertAlmostEqual(residual_margin(basis[0],basis[1],
            np.array([basis[1],basis[1],basis[2]]),0)[1],0)

    def test_exclusive_associations_and_cognates(self):
        self.assertEqual(exclusive([{'alpha'},{'beta'}],{'z'},
                                  {'alpha':{'z'},'beta':{'z'}}),[0,0])
        self.assertEqual(exclusive([{'alpha'},{'cognate'}],{'z','cognate'},
                                  {'alpha':{'z'}}),[1,1])

    def test_conflict_and_nested_blocks(self):
        base={(0,0),(3,3)}
        attrs=dict(brackets=2,rawFloor=.85,gain=.01,pooledGap=.03,
                   residual=.5,residualGap=.03,lexical=2)
        small=frozenset({(0,0),(1,0)})
        big=small|{(2,0)}
        conflict=frozenset({(3,3),(2,3)})
        f=[dict(attrs,edges=e) for e in (small,big)]
        self.assertEqual(propose(base,f,POLICY),base|big)
        self.assertEqual(propose(base,f+[dict(attrs,edges=conflict)],POLICY),base)

    def test_truth_distinguishes_absence_partial_and_crosswork(self):
        works={'w':{'clipped':[dict(units=[[0,1],[0]],status='covered'),
                               dict(units=[[2],[]],status='absent'),
                               dict(units=[[3],[1]],status='partial')]},
               'z':{'clipped':[dict(units=[[0],[0]],status='covered')]}}
        a=[('w',i) for i in range(4)]
        b=[('w',0),('w',1),('z',0)]
        good,unknown,closed=gold_for(works,a,b)
        self.assertEqual(good,{(0,0),(1,0)})
        self.assertNotIn((2,0),unknown)
        self.assertNotIn((3,2),unknown)
        self.assertIn((3,0),unknown)
        self.assertIn((0,1),unknown)
        self.assertEqual(group_count({(0,0)},closed),0)
        self.assertEqual(group_count(good,closed),1)
        self.assertEqual(group_count(good|{(0,2)},closed),0)

    def test_unknown_addition_fails_gate(self):
        a=[('w',0),('w',1)];b=[('w',0),('w',1)]
        base={(0,0)}
        feat=[dict(edges=frozenset(base|{(1,0)}),brackets=2,rawFloor=.9,
                   gain=.01,pooledGap=.03,residual=.5,residualGap=.03,lexical=2)]
        result=evaluate([('case',a,b,{(0,0)},{(1,0)},[({0},{0})],base,feat)],POLICY,True)
        self.assertEqual(result['totals']['newUnknown'],1)
        self.assertFalse(safe(result['totals']))

    def test_historical_order_uses_actual_offsets_and_components(self):
        rows=[('text1',frozenset({1}),'x'),('text2',frozenset({2}),'y')]
        self.assertEqual(ordered(rows,{'x':23,'y':5}),rows[::-1])
        with self.assertRaises(ValueError):
            ordered(rows,{'x':5,'y':5})
        self.assertEqual(components({(0,0),(1,0),(1,1),(3,3)}),
                         [({0,1},{0,1}),({3},{3})])

    def test_chunks_cover_every_word(self):
        text=' '.join('w'+str(i) for i in range(163))
        self.assertEqual(' '.join(chunks(text)),text)
        self.assertTrue(all(len(c.split())<=80 for c in chunks(text)))

    def test_public_frozen_receipts(self):
        root=Path(__file__).resolve().parents[1]
        docs=root/'docs/benchmarks'
        devraw=(docs/'natural-residual-development.json').read_bytes()
        dev=json.loads(devraw)
        guardraw=(docs/'natural-residual-guards.json').read_bytes()
        guard=json.loads(guardraw)
        transfer=json.loads((docs/'natural-residual-transfer.json').read_bytes())
        historic=json.loads((docs/'natural-residual-historical.json').read_bytes())
        digest=lambda b:hashlib.sha256(b).hexdigest()
        self.assertEqual(dev['identity']['scorerSha256'],digest(
            (root/'tool/benchmark_natural_residual.py').read_bytes()))
        self.assertEqual(guard['developmentSha256'],digest(devraw))
        self.assertEqual(guard['adapterSha256'],digest((root/'tool/benchmark_natural_residual_guards.py').read_bytes()))
        self.assertEqual(historic['cesDevelopmentSha256'],digest(devraw))
        self.assertEqual(historic['cesGuardSha256'],digest(guardraw))
        self.assertEqual(historic['adapterSha256'],digest((root/'tool/benchmark_natural_residual_historical.py').read_bytes()))
        self.assertFalse(transfer['readerPromotion'])
        self.assertTrue(transfer['selectedQualifiedOnTestedLiteraryPanels'])
        self.assertEqual(dev['result']['totals']['gainedCorrect'],16)
        pins=json.loads((root/'tool/natural_residual_sources.json').read_bytes())
        def check(view):
            totals=Counter()
            for row in view['cases'].values():
                totals.update({k:v for k,v in row.items() if isinstance(v,int)})
                self.assertEqual(row['gainedCorrect'],len(row['addedCorrect']))
                self.assertEqual(row['newWrong'],len(row['addedWrong']))
                self.assertEqual(row['newUnknown'],len(row['addedUnknown']))
                self.assertEqual(row['correct'],row['baselineCorrect']+row['gainedCorrect']-row['lostCorrect'])
                self.assertEqual(row['wrong'],row['baselineWrong']+row['newWrong'])
                self.assertEqual(row['unknown'],row['baselineUnknown']+row['newUnknown'])
                self.assertEqual(row['groups'],row['baselineGroups']+row['gainedGroups'])
            self.assertEqual(dict(totals),view['totals'])
        check(dev['result'])
        for stage,entry in transfer['stages'].items():
            primary=entry['primary']
            self.assertEqual(primary['frozenSha256'],digest(devraw))
            self.assertEqual(primary['identity'],dev['identity'])
            self.assertEqual(primary['selected'],dev['selected'])
            self.assertEqual(entry['guards']['guardSha256'],digest(guardraw))
            for path,pin in primary['pins'].items():
                self.assertEqual(pins['files'][path],pin)
            chosen=primary['result']
            strict=entry['guards']['results']['stricterResidualLexical']
            rejected=entry['guards']['results']['twoBracketLexical']
            for view in (chosen,strict,rejected):
                check(view)
            self.assertTrue(safe(chosen['totals']))
            self.assertTrue(safe(strict['totals']))
            self.assertFalse(safe(rejected['totals']))
            self.assertEqual(chosen['totals']['gainedWithDevelopmentTextRepeat'],0)
            self.assertEqual(chosen['totals']['gainedCorrect'],8 if stage=='fresh' else 11)
            self.assertEqual(entry['intactNatural']['gainedCorrect'],2 if stage=='fresh' else 3)
        for stage in historic['stages'].values():
            for view in stage['scores'].values():
                check(view)
                self.assertTrue(safe(view['totals']))
                self.assertEqual(view['totals']['gainedCorrect'],0)


if __name__=='__main__':
    unittest.main()
