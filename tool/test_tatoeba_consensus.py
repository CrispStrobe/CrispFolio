import unittest
try:
    import numpy as np
    import scipy  # optional offline benchmark dependency
except ModuleNotFoundError as e:
    if e.name not in ("numpy", "scipy"):
        raise
    raise unittest.SkipTest("Optional NumPy/SciPy benchmark dependencies not installed") from e
from benchmark_tatoeba_consensus import extension, grid, fusion_grid, cases, score, choose
from benchmark_tatoeba_retrieval import safe


class ConsensusTests(unittest.TestCase):
    def test_baseline_preserved_and_consensus_requires_both_views(self):
        q=np.array([[.95,.90,.10],[.92,.88,.12],[.08,.14,.85],[.07,.15,.13]])
        p=q.copy();base={(0,0)}
        policy={"rawFloor":.80,"margin":.01,"maxOriginalRank":2,"mode":"bothResidual"}
        self.assertEqual(extension(q,p,q,p,base,policy),{(0,0),(1,1),(2,2)})
        p[1,1]=.40
        self.assertEqual(extension(q,p,q,p,base,policy),{(0,0),(2,2)})

    def test_fusion_query_only_matches_baseline(self):
        q=np.eye(10)*.9+.01;p=np.fliplr(q)
        rows=cases({"lat":q},{"lat":p});base=score(rows,None)
        self.assertEqual(score(rows,{"mode":"fusion","queryWeight":1.,"rawFloor":-1.,"margin":0.}),base)
        policy,n=choose(rows,base,fusion_grid())
        self.assertGreater(n,0)
        self.assertTrue(safe(score(rows,policy),base,relative_only=True))
        self.assertEqual(len(grid()),270)
        self.assertEqual(len(fusion_grid()),175)


if __name__=="__main__":
    unittest.main()
