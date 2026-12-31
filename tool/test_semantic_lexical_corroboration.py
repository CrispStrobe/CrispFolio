"""Model-free tests for lexical induction, overlap and exact abstention."""
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
try:
    import numpy as np
    import scipy
except ModuleNotFoundError as e:
    if e.name not in ('numpy','scipy'):raise
    raise unittest.SkipTest('Optional NumPy/SciPy diagnostics unavailable') from e

from semantic_lexical_corroboration import (Lexicon,LexicalEvidence,tokens,induce,evidence,supported,
    candidate_features,predict,grid,expanded_grid)
from prepare_lexical_historical import KINDI,fresh_specs
from benchmark_paired_historical import edge_delta,safe
from benchmark_lexical_historical import select
from lexical_historical_candidates import prepare_input,qualified_policy,DEV,CONFIRM,ROOT


class LexicalTests(unittest.TestCase):
    def test_analysis_stems_and_isolation(self):
        self.assertIn('علم',tokens('الْعِلْمُ', 'ar'))
        self.assertEqual(tokens('والعلم', 'ar'),tokens('العلم','ar'))
        self.assertEqual(tokens('animalibus', 'la'),tokens('animal','la'))
        self.assertEqual(tokens('ani- malibus', 'la'),tokens('animal','la'))
        with self.assertRaises(ValueError):tokens('a','en')

    def test_training_requires_cross_work_corroboration_and_frequency(self):
        rows=[('a',{'x'},{'y'}),('a',{'x'},{'y'}),('b',{'x'},{'y'}),
              ('b',{'z'},{'q'}),('c',{'z'},{'q'}),('c',{'z'},{'q'}),
              ('a',{'u'},{'v'}),('a',{'u'},{'v'}),('a',{'u'},{'v'})]
        e=induce(rows)
        self.assertIn(('x','y'),{(a,b) for a,b,*_ in e.pairs})
        self.assertIn(('z','q'),{(a,b) for a,b,*_ in e.pairs})
        self.assertNotIn(('u','v'),{(a,b) for a,b,*_ in e.pairs})
        self.assertEqual(e.train_works,('a','b','c'))
        self.assertEqual(induce(rows),induce(reversed(rows)))

    def test_lexical_pair_cannot_reuse_source_or_target_term(self):
        lex=Lexicon((('a','b',3.,3,2),('a','c',2.,3,2),('d','b',1.,3,2)),('u','v'),4)
        ev=evidence([{'a','d'},{'e'}],[{'b','c'},{'f'}],lex)
        # Greedy deterministic correspondence, not all three pair combinations.
        self.assertLessEqual(ev.count[0,0],2)
        self.assertEqual(ev.count[0,1],0)
        self.assertEqual(ev.exclusive[0,0],ev.count[0,0])
        ev=evidence([{'a'},{'a'}],[{'b'},{'c'}],lex)
        self.assertEqual(ev.exclusive.sum(),0)

    def test_support_uses_outside_full_pool_and_strict_margin(self):
        counts=np.ones((3,3),dtype=int);ex=counts.copy();scores=np.array([[4.,0.,4.],[0.,3.,1.],[0.,0.,1.]])
        ev=LexicalEvidence(counts,ex,scores);pol={'lexCount':1,'exclusive':1,'lexMargin':0.}
        self.assertFalse(supported(ev,0,0,(0,),(0,),pol))
        self.assertTrue(supported(ev,1,1,(1,),(1,),pol))
        self.assertFalse(supported(ev,1,1,(1,),(1,),{**pol,'lexMargin':3.}))
        self.assertFalse(supported(ev,1,1,(0,1,2),(1,),pol))
        self.assertFalse(supported(ev,1,1,(1,),(1,),{**pol,'lexRatio':3.}))
        self.assertFalse(supported(ev,1,1,(1,),(1,),{**pol,'minEvidence':4.}))

    def test_exact_independent_semantic_split_requires_lexical_support(self):
        z=np.eye(5);a=[z[:1],z[1:3],z[3:4],z[4:]];b=[z[:1],z[1:2],z[2:3],z[3:4],z[4:]]
        sem=candidate_features(a,b,a,b);base=sem[0];gold={(0,0),(1,1),(1,2),(2,3),(3,4)}
        count=np.zeros((4,5),dtype=int);score=count.astype(float)
        for i,j in gold:count[i,j]=1;score[i,j]=1.
        ev=LexicalEvidence(count,count.copy(),score)
        p=next(x for x in grid() if x['lexCount']==x['exclusive']==1 and 'pairVotes' in x['semantic'] and not x['single'] and not x['cross'])
        self.assertEqual(predict(*sem,ev,p),gold)
        zero=np.zeros((4,5));self.assertEqual(predict(*sem,LexicalEvidence(zero,zero,zero),p),base)
        self.assertEqual(predict(*sem,ev,None),base)

    def test_actual_overlap_not_cartesian_and_no_cross_work_gold(self):
        ar,la,edges=fresh_specs()['kindi-sleep-natural'][1:4]
        self.assertIn((7,6),edges);self.assertIn((7,7),edges);self.assertIn((8,7),edges)
        self.assertNotIn((8,6),edges)  # independently verified partial 2x2
        self.assertEqual(len(edges),38)
        row=dict(refs={'7:7'},terms={'t'},raw=np.eye(1),norm=np.eye(1));a=select([row],[(0,)],'a');b=select([row],[(0,)],'b')
        self.assertFalse(a[0]['refs']&b[0]['refs'])
        self.assertEqual(KINDI[22],(23,24,25,26))

    def test_candidate_cli_rejects_reference_labels_and_unknown_author(self):
        data=dict(sourceAuthor='avic',targetAuthor='avic',source=[{'id':'p1','text':'علم'},{'id':'p2','text':'نفس'}],target=[{'id':'q1','text':'scientia'},{'id':'q2','text':'anima'}])
        rows,strings,manifest,excluded=prepare_input(data)
        self.assertEqual(excluded,('avic',));self.assertEqual(len(strings),4)
        self.assertNotIn('refs',rows['source'][0])
        with self.assertRaises(ValueError):prepare_input({**data,'sourceAuthor':'unknown'})
        with self.assertRaises(ValueError):prepare_input({**data,'source':[dict(data['source'][0],ref='1'),data['source'][1]]})
        with self.assertRaises(ValueError):prepare_input({**data,'target':[data['target'][0],data['target'][0]]})

    def test_only_exact_qualified_receipts_enable_candidate_export(self):
        policy,_=qualified_policy();self.assertIn(policy,expanded_grid())
        with TemporaryDirectory() as d:
            path=Path(d);(path/DEV).write_bytes((ROOT/DEV).read_bytes());(path/CONFIRM).write_bytes((ROOT/CONFIRM).read_bytes()+b' ')
            with self.assertRaises(ValueError):qualified_policy(path)

    def test_error_swap_is_not_safe(self):
        self.assertFalse(safe(edge_delta({(0,0)},{(0,1)},{(1,1)})))
        self.assertEqual(len(grid()),128)
        self.assertEqual(len(expanded_grid()),448)
        self.assertTrue(all(x["touchExisting"] for x in expanded_grid()))

if __name__=='__main__':unittest.main()
