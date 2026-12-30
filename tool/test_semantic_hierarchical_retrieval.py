import unittest
import numpy as np

from semantic_excerpt_comparability import anchor_evidence, balanced_unit_scores
from semantic_multiscale_comparability import evidence as dense_raw
from semantic_centered_comparability import evidence as dense_center
from semantic_hierarchical_retrieval import anchors, evidence, parent_scores, reciprocal_work_choices, support
from prepare_hierarchical_identity import sample, STRATA, BLOCK, WIDTH, STRIDE, WINDOWS


class HierarchicalTest(unittest.TestCase):
    def assert_anchors(self, a, b):
        self.assertEqual([(i,j) for i,j,_,_ in a], [(i,j) for i,j,_,_ in b])
        np.testing.assert_allclose([r[2:] for r in a], [r[2:] for r in b],
                                   rtol=0, atol=1e-12)

    def test_exact_global_reciprocal_competitors_across_tiles(self):
        rng=np.random.default_rng(16)
        for n,m in [(2,2),(4,7),(9,2),(17,26),(19,31)]:
            x=rng.normal(size=(n,m))
            for k in (1,3,10,50):
                d=anchor_evidence(x,k)
                for side in (1,3,7,128):
                    got=anchors(n,m,lambda i,j:x[i,j],side=side,k=k)
                    self.assert_anchors(d.anchors,got.anchors)

    def test_ties_across_tiles_and_one_competitor(self):
        x=np.ones((5,7))
        self.assertEqual(anchors(5,7,lambda i,j:x[i,j],side=2).anchors,())
        self.assertEqual(anchors(1,7,lambda i,j:x[i,j]).anchors,())
        x=np.eye(4);x[0,1]=1; x[1,0]=1
        self.assertEqual([(i,j) for i,j,*_ in anchors(4,4,lambda i,j:x[i,j],side=1).anchors],
                         [(2,2),(3,3)])

    def test_variable_groups_and_dense_parity(self):
        rng=np.random.default_rng(591)
        for _ in range(10):
            a=rng.normal(size=(12,13));b=rng.normal(size=(14,13))
            a/=np.linalg.norm(a,axis=1)[:,None];b/=np.linalg.norm(b,axis=1)[:,None]
            ag=[[5,0],[11,4,8],[1,6,2,7],[3,9,10]]
            bg=[[4,7,11,0],[1],[6,9,13,12],[2,8],[5,3,10]]
            d=dense_raw(a@b.T,ag,bg); c=dense_center(a,b,ag,bg)
            for cells in (16,80,65536):
                h=evidence(a,b,ag,bg,max_cells=cells)
                self.assert_anchors(d.coarse,h.raw.coarse)
                self.assert_anchors(d.fine,h.raw.fine)
                self.assert_anchors(c.coarse,h.centered.coarse)
                self.assert_anchors(c.fine,h.centered.fine)
                self.assert_anchors(c.corroborated,h.centered.corroborated)
                self.assertEqual(c.prior_passed,h.centered.prior_passed)
                for kind in ("fine","both","intersection","fine-weighted","both-weighted","intersection-weighted"):
                    np.testing.assert_allclose(support(h,.1,.01,kind),support(
                        evidence(b,a,bg,ag,max_cells=cells),.1,.01,kind),atol=1e-13,rtol=0)
            f,s=parent_scores(a,b,ag,bg,max_cells=65536)
            np.testing.assert_allclose(f(slice(0,4),slice(0,5)),
                balanced_unit_scores(a@b.T,ag,bg),atol=1e-13)

    def test_budget_and_invalid_inputs(self):
        a=np.eye(4);groups=[[0,1],[2,3]]
        for kw in (dict(max_cells=3),dict(max_pairs=15),dict(max_cells=0)):
            with self.assertRaises(ValueError):evidence(a,a,groups,groups,**kw)
        with self.assertRaises(ValueError):evidence(a,a,[[0],[0,2,3]],groups)
        with self.assertRaises(ValueError):anchors(3,3,lambda i,j:np.ones((1,1)),side=2)
        with self.assertRaises(ValueError):anchors(3,3,lambda i,j:np.full((2,2),np.nan),side=2)

    def test_large_bounded_score_provider(self):
        # 2.4M cells, no full similarity matrix is ever allocated by provider.
        n,m=1200,2000;cap=64
        calls=[]
        def scores(i,j):
            calls.append((i.stop-i.start)*(j.stop-j.start))
            return (np.arange(i.start,i.stop)[:,None]==np.arange(j.start,j.stop)[None,:]).astype(float)
        e=anchors(n,m,scores,side=cap)
        self.assertEqual(len(e.anchors),n)
        self.assertEqual(max(calls),cap*cap)
        self.assertEqual(sum(calls),2*n*m)

    def test_roster_ties_omissions_and_absolute_support(self):
        x=np.array([[.4,.15,.1],[.2,.35,.1],[.2,.12,.43]])
        counts=np.rint(x*24).astype(int)
        kw=dict(minimum_groups=3,minimum_fraction=.2,work_margin=.05)
        self.assertEqual(reciprocal_work_choices(x,counts,**kw),{(0,0),(1,1),(2,2)})
        self.assertEqual(reciprocal_work_choices(x[:,1:],counts[:,1:],**kw),{(1,0),(2,1)})
        x[0,1]=.4
        self.assertNotIn((0,0),reciprocal_work_choices(x,counts,**kw))
        self.assertEqual(reciprocal_work_choices(x[:,:1],counts[:,:1],**kw),set())
        with self.assertRaises(ValueError):reciprocal_work_choices(x,counts.astype(float),**kw)

    def test_sampling_no_position_reuse_between_strata(self):
        words=list(map(str,range(STRATA*BLOCK+92)))
        groups=sample(words)
        self.assertEqual(len(groups),STRATA)
        seen=set()
        for g in groups:
            self.assertEqual(len(g),WINDOWS)
            tokens=[s.split() for s in g]
            self.assertTrue(all(len(t)==WIDTH for t in tokens))
            for a,b in zip(tokens,tokens[1:]):self.assertEqual(a[STRIDE:],b[:WIDTH-STRIDE])
            new=set().union(*map(set,tokens))
            self.assertEqual(len(new),BLOCK)
            self.assertFalse(seen&new); seen.update(new)
        self.assertEqual(len(seen),STRATA*BLOCK)
        with self.assertRaises(ValueError):sample(words[:STRATA*BLOCK-1])


if __name__=="__main__":
    unittest.main()
