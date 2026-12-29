"""Synthetic score matrices and pinned-source protocol regressions."""
import tempfile
from pathlib import Path
import unittest
try:
    import numpy as np
    import scipy  # optional offline benchmark dependency
except ModuleNotFoundError as e:
    if e.name not in ("numpy", "scipy"):
        raise
    raise unittest.SkipTest("Optional NumPy/SciPy benchmark dependencies not installed") from e
from benchmark_tatoeba_retrieval import csls, mutual, predict, metrics, safe, scenarios, policies, prepare_cases, score, run_dev, summarize, assignment_candidates, assignment_grid
from prepare_tatoeba_retrieval import norm, prepare


class TatoebaRetrievalTests(unittest.TestCase):
    def test_normalization_duplicate_guard(self):
        self.assertEqual(norm("Sálvē, amīce!"), norm("salve amice"))
        self.assertEqual(norm("سَلَامٌ"), norm("سلام"))
        self.assertNotEqual(norm("salve"), norm("salvete"))

    def test_unverified_source_fails(self):
        with tempfile.TemporaryDirectory() as tmp:
            Path(tmp, "README.md").write_text("unverified")
            with self.assertRaises(ValueError):
                prepare(Path(tmp))

    def test_csls_matches_definition(self):
        m = np.array([[.9,.7,.2],[.4,.5,.3]])
        expected = 2*m - np.max(m,axis=1)[:,None] - np.max(m,axis=0)[None,:]
        np.testing.assert_allclose(csls(m,k=1),expected)

    def test_mutual_ties_abstain(self):
        self.assertEqual(mutual(np.array([[.9,.9],[.1,.2]])),set())
        self.assertEqual(mutual(np.array([[.9,.1],[.9,.2]])),set())
        self.assertEqual(mutual(np.array([[.9,.1],[.1,.8]])),{(0,0),(1,1)})

    def test_residual_recovery_requires_rank_and_margin(self):
        m = np.array([[.95,.90,.10],[.92,.88,.12],[.08,.14,.85],[.07,.15,.13]])
        base = {(0,0)}
        policy = {"baseFloor":-1.,"residualFloor":.80,"margin":.01,"rankCap":2}
        self.assertEqual(predict(m,m,base,policy),{(0,0),(1,1),(2,2)})
        self.assertEqual(predict(m,m,base,{**policy,"rankCap":1}),{(0,0),(2,2)})
        self.assertEqual(predict(m,m,base,{**policy,"residualFloor":.90}),{(0,0)})
        self.assertEqual(predict(m,m,base,{**policy,"margin":.8}),{(0,0)})

    def test_assignment_optional_and_tie_regret(self):
        policy={"method":"assignment","rawFloor":.7,"scaledFloor":.05,"rankCap":3,"minimumRegret":0.}
        m=np.array([[.9,.9],[.9,.9]])
        self.assertEqual(assignment_candidates(m,m,policy),set())
        m=np.array([[.9,.8],[.8,.4]])
        self.assertEqual(assignment_candidates(m,m,policy),{(0,1),(1,0)})
        # Alternatives that omit a matched edge use the dummy columns.
        self.assertEqual(assignment_candidates(m,m,{**policy,"minimumRegret":.8}),set())
        self.assertEqual(assignment_candidates(m,m,{**policy,"rawFloor":.85}),{(0,0)})
        self.assertEqual(len(assignment_grid()),576)

    def test_single_pair_not_forced(self):
        m=np.array([[.9,.5],[.5,.9]])
        base={(0,0)}
        self.assertEqual(predict(m,m,base,policies()[0]),base)

    def test_missing_units_count_both_directions(self):
        row=metrics({(0,0),(1,1)},[0,1],[0,2])
        self.assertEqual((row["correct"],row["false"],row["absentSourceEdges"],row["absentTargetEdges"]),(1,1,1,1))
        self.assertEqual(row["gold"],1)
        self.assertIsNone(metrics(set(),[0],[1])["recall"])

    def test_safety_is_per_case_and_direction(self):
        base={"a":metrics({(0,0)},[0,1],[0,1]),"b":metrics({(0,0)},[0],[1])}
        self.assertTrue(safe(base,base))
        bad={**base,"a":metrics({(0,0),(0,1)},[0,1],[0,1]),"b":metrics(set(),[0],[1])}
        self.assertFalse(safe(bad,base))  # equal aggregated false count cannot hide a local regression

    def test_split_scenario_census_and_grid(self):
        self.assertEqual(len(policies()),360)
        data=list(scenarios(48))
        self.assertEqual(len(data),6)
        self.assertEqual([len(set(a)&set(b)) for _,a,b in data],[48,38,38,28,0,0])
        case=prepare_cases({"lat":np.eye(10)*.9+0.01,"ara":np.eye(10)*.9+0.01})
        base,selected,_=run_dev(case)
        self.assertIsNotNone(selected)
        self.assertTrue(safe(score(case,selected),base))
        self.assertEqual(summarize(base)["gold"],64)


if __name__=="__main__":
    unittest.main()
