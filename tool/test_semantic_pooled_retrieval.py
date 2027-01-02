import unittest
import numpy as np
from semantic_pooled_retrieval import _reduce,evidence,features,choices,Direction,_votes
from benchmark_pooled_retrieval import Case,metrics,safe,select,policies,PROFILES
from prepare_pooled_retrieval import marked,sample,STRATA,BLOCK,WIDTH,WINDOWS,NS
import xml.etree.ElementTree as ET


class PoolTest(unittest.TestCase):
    def test_exact_pooled_maxima_across_tiles(self):
        rng=np.random.default_rng(42)
        for n,m in ((4,5),(21,19),(31,9)):
            x=rng.normal(size=(n,m));aw=np.arange(n)//3;bw=np.arange(m)//4
            a=np.sort(x,axis=1)[:,-min(10,m):].mean(axis=1)
            b=np.sort(x,axis=0)[-min(10,n):,:].mean(axis=0)
            z=2*x-a[:,None]-b[None,:]
            for side in (1,7,64):
                for mat,raw,w,(s,r) in ((z,x,bw,_reduce(n,m,lambda i,j:x[i,j],aw,bw,side=side)[0]),
                    (z.T,x.T,aw,_reduce(n,m,lambda i,j:x[i,j],aw,bw,side=side)[1])):
                    for k in np.unique(w):
                        c=np.flatnonzero(w==k);ii=mat[:,c].argmax(axis=1)
                        np.testing.assert_allclose(s[:,k],mat[np.arange(len(ii)),c[ii]],atol=1e-12)
                        np.testing.assert_allclose(r[:,k],raw[np.arange(len(ii)),c[ii]],atol=1e-12)

    def test_omission_changes_normalization(self):
        x=np.array([[.9,.8,.2],[.7,.6,.4],[.4,.5,.9]])
        aw=bw=np.arange(3)
        f,_=_reduce(3,3,lambda i,j:x[i,j],aw,bw,side=2)
        y=x[:,1:];g,_=_reduce(3,2,lambda i,j:y[i,j],aw,np.arange(2),side=2)
        self.assertFalse(np.allclose(f[0][:,1:],g[0]))

    def test_null_competes_and_ties_abstain(self):
        v=np.ones((2,2),dtype=int)
        kw=dict(minimum_groups=1,null_score=.2,work_margin=.01)
        self.assertEqual(choices([[.3,.1],[.1,.19]],v,**kw),{(0,0)})
        self.assertEqual(choices([[.3,.3],[.3,.3]],v,**kw),set())
        self.assertEqual(choices([[.3]],np.ones((1,1),dtype=int),**kw),{(0,0)})
        self.assertEqual(choices([[.20]],np.ones((1,1),dtype=int),**kw),set())
        # A weakly supported competitor remains a competitor.
        v[0,1]=0
        self.assertEqual(choices([[.3,.4],[.1,.2]],v,**kw),set())

    def test_parent_vote_once_and_absolute_raw_null(self):
        d=Direction(np.array([[.07,.01],[.05,.05],[.02,.08]]),
                    np.array([[.6,.9],[.9,.9],[.9,.9]]),np.array([0,0,1]),np.array([2,1]))
        votes,aff=_votes(d,.7,.0,.01)
        np.testing.assert_array_equal(votes,[[0,0],[0,1]])
        self.assertEqual(aff.shape,(2,2))

    def test_transpose_and_tile_invariance(self):
        rng=np.random.default_rng(26)
        a=[[rng.normal(size=(2,6)) for j in range(3)] for i in range(3)]
        b=[[rng.normal(size=(2,6)) for j in range(4)] for i in range(2)]
        a=[[p/np.linalg.norm(p,axis=1)[:,None] for p in w] for w in a]
        b=[[p/np.linalg.norm(p,axis=1)[:,None] for p in w] for w in b]
        x=evidence(a,b,max_cells=16);y=evidence(b,a,max_cells=64)
        for scale in ("fine","coarse","both"):
            for extent in ("balanced","shorter"):
                for kind in ("vote","affinity","mixed"):
                    kw=dict(scale=scale,raw_floor=.2,scale_floor=-.025,margin=.01,extent=extent,kind=kind)
                    s,v=features(x,**kw);t,u=features(y,**kw)
                    np.testing.assert_allclose(s,t.T,atol=1e-12);np.testing.assert_array_equal(v,u.T)

    def test_budgets(self):
        a=[[np.eye(3)[:2]],[np.eye(3)[1:]]]
        for kw in (dict(max_cells=3),dict(max_pairs=3),dict(max_work_cells=4)):
            with self.assertRaises(ValueError):evidence(a,a,**kw)

    def test_safety_is_setwise_not_net_count(self):
        c=Case("x","short",("a","b"),("a","b"),None,frozenset({("a","a"),("b","a")}))
        m=metrics(c,{("a","a"),("a","b"),("b","b")})
        self.assertEqual(m["wrong"],m["baselineWrong"])
        self.assertEqual(m["newWrong"],1)
        self.assertFalse(safe(m))
        n=metrics(c,{("a","a"),("b","a"),("b","b")})
        self.assertTrue(safe(n));self.assertEqual(n["gainedCorrect"],1)
        self.assertEqual(select([m,n])[0],(1,n))

    def test_milestones_no_implicit_prefix_or_order_mapping(self):
        body=ET.fromstring(f'<body xmlns="{NS[1:-1]}"><p>unknown <milestone n="2" unit="paragraph" edRef="#la"/>one <choice><sic>xx</sic><corr>two</corr></choice><milestone n="4" unit="paragraph" edRef="#la"/>tail</p></body>')
        ids,chunks=marked(body,"ar")
        self.assertEqual(ids,[2,4]);self.assertEqual(chunks[2],["one","two"])
        self.assertNotIn("unknown",chunks[2])
        bad=ET.fromstring(f'<body xmlns="{NS[1:-1]}"><milestone n="2" unit="paragraph"/></body>')
        with self.assertRaises(ValueError):marked(bad,"ar")

    def test_sampling_and_profile_grid(self):
        data=sample(list(map(str,range(STRATA*BLOCK+12))))
        self.assertEqual(len(data),STRATA)
        self.assertTrue(all(len(g)==WINDOWS and all(len(w.split())==WIDTH for w in g) for g in data))
        self.assertEqual(set(PROFILES),{"full","partial","short","span"})
        self.assertEqual([len(policies(p)) for p in PROFILES],[3888,7776,7776,7776])
        self.assertEqual(set(p["minimumGroups"] for p in policies("short")),{1,2})


if __name__=="__main__":unittest.main()
