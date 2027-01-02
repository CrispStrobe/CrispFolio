"""Small deterministic tests for split candidates and fail-closed behavior."""
import unittest
try:
    import numpy as np
    import scipy
except ModuleNotFoundError as e:
    if e.name not in ("numpy","scipy"): raise
    raise unittest.SkipTest("Optional NumPy/SciPy diagnostics unavailable") from e
from semantic_split_support import candidate_features,extend,guarded_extension

POLICY={"rawFloor":.72,"outsideMargin":.01,"memberCoverage":.5}


class SplitSupportTests(unittest.TestCase):
    def test_split_recovery_and_baseline_preservation(self):
        raw=np.eye(4)*.7+.2
        base,f=candidate_features(raw,[[0,1],[2],[3]],[[0],[1],[2],[3]])
        got=extend(base,f,POLICY)
        self.assertTrue(base<=got)
        self.assertEqual(got,{(0,0),(0,1),(1,2),(2,3)})

    def test_reverse_merge(self):
        raw=np.eye(4)*.7+.2
        base,f=candidate_features(raw,[[0],[1],[2],[3]],[[0,1],[2],[3]])
        self.assertEqual(extend(base,f,POLICY),{(0,0),(1,0),(2,1),(3,2)})

    def test_tied_weak_or_nonunique_window_support_abstains(self):
        raw=np.full((4,4),.9)
        base,f=candidate_features(raw,[[0,1],[2],[3]],[[0],[1],[2],[3]])
        self.assertEqual(extend(base,f,POLICY),set())
        raw=np.eye(4)*.2+.2
        base,f=candidate_features(raw,[[0,1],[2],[3]],[[0],[1],[2],[3]])
        self.assertEqual(extend(base,f,POLICY),base)

    def test_document_gate_only_adds_when_independent_anchors_exist(self):
        raw=np.eye(4)*.7+.2
        base,f,anchors=candidate_features(raw,[[0,1],[2],[3]],[[0],[1],[2],[3]],include_anchors=True)
        allowed,n,passed=guarded_extension(base,f,anchors,POLICY,
            {"minimumAnchors":2,"minimumAnchorFraction":.5},3,4)
        self.assertEqual(n,2)
        self.assertTrue(passed)
        self.assertEqual(allowed,{(0,0),(0,1),(1,2),(2,3)})
        blocked,n,passed=guarded_extension(base,f,anchors,POLICY,
            {"minimumAnchors":3,"minimumAnchorFraction":.5},3,4)
        self.assertFalse(passed)
        self.assertEqual(blocked,base)

    def test_partition_and_nonfinite_guard(self):
        with self.assertRaises(ValueError):
            candidate_features(np.eye(3),[[0,1],[1,2]],[[0],[1],[2]])
        with self.assertRaises(ValueError):
            candidate_features(np.array([[np.nan,.5],[.5,.9]]),[[0],[1]],[[0],[1]])

    def test_alternate_routing_preserves_raw_absolute_floor_and_baseline(self):
        raw=np.eye(4)*.7+.2
        a,b=[[0,1],[2],[3]],[[0],[1],[2],[3]]
        base,f=candidate_features(raw,a,b)
        routed,features=candidate_features(raw,a,b,routing=np.eye(4)*5)
        self.assertEqual(routed,base)
        self.assertEqual(extend(routed,features,POLICY),extend(base,f,POLICY))
        weak=np.eye(4)*.2+.2
        weakbase,weakfeatures=candidate_features(weak,a,b,routing=np.eye(4)*5)
        self.assertEqual(extend(weakbase,weakfeatures,POLICY),weakbase)
        for invalid in (np.eye(3), np.full((4,4),np.nan)):
            with self.assertRaises(ValueError):
                candidate_features(raw,a,b,routing=invalid)

    def test_no_outside_competitor_no_extension(self):
        base,f=candidate_features(np.eye(2),[[0,1]],[[0],[1]])
        self.assertEqual(extend(base,f,POLICY),base)


if __name__=="__main__":
    unittest.main()
