import unittest
try:
    import numpy as np
    import scipy  # optional offline benchmark dependency
except ModuleNotFoundError as e:
    if e.name not in ("numpy", "scipy"):
        raise
    raise unittest.SkipTest("Optional NumPy/SciPy benchmark dependencies not installed") from e
from streaming_csls import streaming_reciprocal_csls
from benchmark_tatoeba_retrieval import csls, mutual


class StreamingCslsTests(unittest.TestCase):
    def test_exact_random_rectangles(self):
        rng=np.random.default_rng(42)
        for n,m,d in [(2,3,5),(17,31,13),(63,48,64),(48,63,64)]:
            a,b=rng.normal(size=(n,d)),rng.normal(size=(m,d))
            a/=np.linalg.norm(a,axis=1)[:,None];b/=np.linalg.norm(b,axis=1)[:,None]
            for k in (1,10,100):
                for tile in (1,3,16,128):
                    for margin in (0.,.01):
                        with self.subTest(n=n,m=m,k=k,tile=tile,margin=margin):
                            self.assertEqual(streaming_reciprocal_csls(a,b,k=k,tile=tile,margin=margin),mutual(csls(a@b.T,k),margin))

    def test_ties_across_tiles(self):
        a=np.array([[1.,0.],[0.,1.],[0.,-1.]])
        b=np.array([[1.,0.],[1.,0.],[0.,1.]])
        for tile in (1,2,4):
            self.assertEqual(streaming_reciprocal_csls(a,b,tile=tile),{(1,2)})

    def test_invalid_inputs(self):
        a=np.eye(2)
        for kwargs in ({"k":0},{"tile":0},{"margin":-1.},{"margin":float('nan')}):
            with self.assertRaises(ValueError):
                streaming_reciprocal_csls(a,a,**kwargs)
        for b in (np.eye(3),np.ones((1,2)),np.array([[float('nan'),0],[0,1]])):
            with self.assertRaises(ValueError):
                streaming_reciprocal_csls(a,b)


if __name__=="__main__":
    unittest.main()
