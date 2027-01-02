"""Model-free tests of paired complete block inference and safety accounting."""
import unittest
from dataclasses import replace
try:
    import numpy as np
    import scipy
except ModuleNotFoundError as e:
    if e.name not in ("numpy","scipy"):raise
    raise unittest.SkipTest("Optional NumPy/SciPy diagnostics unavailable") from e

from benchmark_tatoeba_retrieval import csls,mutual
from semantic_clause_boundary import balanced
from semantic_paired_block import features,extend,grid,exact_pair_grid,_pack,_geometry
from benchmark_paired_historical import edge_delta,safe,merged,index


POL=dict(floor=.72,margin=0.,coverage=.25,votes=1,coarseLoss=.06,
         geometry=["closed","bracket","terminal"])


class PairedBlockTests(unittest.TestCase):
    def setUp(self):
        x=np.eye(5)
        self.a=[x[:1],x[1:3],x[3:4],x[4:]]
        self.b=[x[:1],x[1:2],x[2:3],x[3:4],x[4:]]
        self.base=mutual(csls(balanced(self.a,self.b)))
        self.gold={(0,0),(1,1),(1,2),(2,3),(3,4)}

    def test_exact_split_and_transposed_merge(self):
        f=features(self.a,self.b,self.a,self.b,self.base,self.base)
        self.assertEqual(extend(self.base,f,POL),self.gold)
        b={(j,i) for i,j in self.base}
        f=features(self.b,self.a,self.b,self.a,b,b)
        self.assertEqual(extend(b,f,POL),{(j,i) for i,j in self.gold})

    def test_disagreeing_member_vote_abstains(self):
        n=list(self.b)
        n[1],n[2]=n[2],n[1]
        common=self.base & mutual(csls(balanced(self.a,n)))
        f=features(self.a,self.b,self.a,n,self.base,common)
        self.assertEqual(extend(self.base,f,POL),self.base)

    def test_mismatched_views_and_fake_anchor_rejected(self):
        with self.assertRaises(ValueError):
            features(self.a,self.b,self.a[:-1],self.b,self.base,self.base)
        with self.assertRaises(ValueError):
            features(self.a,self.b,self.a,self.b,self.base,self.base|{(1,1)})

    def test_distinct_pair_dedup(self):
        x=np.eye(4)
        a,b,groups=_pack([np.vstack([x[0],x[0],x[1]])],
                         [np.vstack([x[0],x[0],x[1]])])
        self.assertEqual(groups,[(0,1)])
        self.assertEqual(a.shape,(2,4))
        self.assertTrue(np.array_equal(a,b))

    def test_geometry_closed_terminal_and_crossing(self):
        self.assertEqual(_geometry({(0,0),(2,3),(3,4)},(1,),(1,2),4,5),"closed")
        self.assertEqual(_geometry({(1,1),(2,2)},(0,),(0,),3,3),"terminal")
        self.assertIsNone(_geometry({(1,1),(2,2)},(0,),(1,),3,3))
        self.assertIsNone(_geometry({(0,2),(1,1),(3,3)},(2,),(2,),4,4))

    def test_no_geometry_no_extension(self):
        f=features(self.a,self.b,self.a,self.b,self.base,{(0,0)})
        self.assertEqual(f,[])
        self.assertEqual(extend(self.base,f,POL),self.base)

    def test_strict_outside_competition_and_higher_floor(self):
        f=features(self.a,self.b,self.a,self.b,self.base,self.base)
        self.assertEqual(extend(self.base,f,{**POL,"floor":1.01}),self.base)
        self.assertEqual(extend(self.base,f,{**POL,"margin":10.}),self.base)

    def test_strict_delta_detects_error_swap(self):
        d=edge_delta({(0,0),(1,0)},{(0,0),(1,1),(2,0)},{(0,0),(1,1)})
        self.assertEqual(d,dict(addedCorrect=1,addedWrong=1,lostCorrect=0,removedWrong=1))
        self.assertFalse(safe(d))

    def test_merge_uses_contiguous_windows_and_memberships(self):
        x=np.eye(4)
        rows=[(frozenset({str(i)}),x[i:i+1]) for i in range(len(x))]
        groups=merged([0,1,2,3],0)
        self.assertEqual(groups,[(0,1),(2,),(3,)])
        self.assertEqual(index(rows,groups)[0][0],{"0","1"})
        self.assertTrue(np.array_equal(index(rows,groups)[0][1],x[:2]))
        self.assertEqual(merged([0,2,3],0),[(0,),(2,),(3,)])

    def test_exact_reciprocal_pair_guard_accepts_split_and_merge(self):
        policy={**POL,"pairVotes":1,"pairCoverage":.25,"pairMargin":0.,
                "pairOrder":True,"touchSplit":False}
        f=features(self.a,self.b,self.a,self.b,self.base,self.base)
        self.assertEqual(extend(self.base,f,policy),self.gold)
        b={(j,i) for i,j in self.base}
        f=features(self.b,self.a,self.b,self.a,b,b)
        self.assertEqual(extend(b,f,policy),{(j,i) for i,j in self.gold})

    def test_exact_pair_guard_rejects_missing_or_crossing_pairs(self):
        policy={**POL,"pairVotes":1,"pairCoverage":.25,"pairMargin":0.,
                "pairOrder":True,"touchSplit":False}
        f=features(self.a,self.b,self.a,self.b,self.base,self.base)
        split=next(b for b in f if b.edges==frozenset({(1,1),(1,2)}))
        self.assertEqual(extend(self.base,[replace(split,paired=())],policy),self.base)
        self.assertEqual(extend(self.base,[replace(split,paired=split.paired[:1])],policy),self.base)
        a,b=split.paired
        crossed=(a[:3]+(b[3],)+a[4:],b[:3]+(a[3],)+b[4:])
        self.assertEqual(extend(self.base,[replace(split,paired=crossed)],policy),self.base)
        self.assertEqual(extend(self.base,[split],{**policy,"pairCoverage":.75}),self.base)
        prior=self.base-split.edges
        self.assertEqual(extend(prior,[split],{**policy,"touchSplit":True}),prior)

    def test_grid_size_and_frozen_dimensions(self):
        self.assertEqual(len(grid()),216)
        self.assertEqual(grid(),grid())
        self.assertEqual(len(exact_pair_grid()),192)
        self.assertEqual(exact_pair_grid(),exact_pair_grid())


if __name__=="__main__":unittest.main()
