"""Model-free anchored split acceptance and abstention regression tests."""
import unittest
try:
    import numpy as np
    import scipy
except ModuleNotFoundError as e:
    if e.name not in ("numpy","scipy"):raise
    raise unittest.SkipTest("Optional NumPy/SciPy diagnostics unavailable") from e
from semantic_bracket_support import bracket_features, extend_brackets

POL=dict(anchorMargin=0.,voteFraction=.15,unionGain=.001,flankMargin=0.,globalLoss=.006,rawMean=.8)


class BracketTests(unittest.TestCase):
    def setUp(self):
        self.raw=np.eye(4)*.7+.2
        self.a=[[0],[1,2],[3]];self.b=[[0],[1],[2],[3]]
        self.base={(0,0),(2,3)};self.margins={x:.01 for x in self.base}
        self.expected=self.base|{(1,1),(1,2)}

    def test_complementary_interior_split_and_transpose(self):
        f=bracket_features(self.raw,self.a,self.b,self.base,self.margins)
        self.assertEqual(len(f),1)
        self.assertEqual(extend_brackets(self.base,self.base,f,POL),self.expected)
        base={(j,i) for i,j in self.base}
        f=bracket_features(self.raw.T,self.b,self.a,base,{x:.01 for x in base})
        self.assertEqual(extend_brackets(base,base,f,POL),{(j,i) for i,j in self.expected})

    def test_weak_tied_or_concentrated_evidence(self):
        # Even with matching cardinalities and two anchors the gap is not
        # filled if semantic evidence is weak or noncomplementary.
        for raw in (np.full((4,4),.9),np.eye(4)*.2+.2,
                    np.array([[.9,.2,.2,.2],[.2,.9,.3,.2],[.2,.9,.3,.2],[.2,.2,.2,.9]])):
            f=bracket_features(raw,self.a,self.b,self.base,self.margins)
            self.assertEqual(extend_brackets(self.base,self.base,f,POL),self.base)

    def test_no_terminal_or_crossed_gap(self):
        self.assertFalse(bracket_features(self.raw,self.a,self.b,{(2,3)},{(2,3):.1}))
        self.assertFalse(bracket_features(self.raw,self.a,self.b,{(0,3),(2,0)},{(0,3):.1,(2,0):.1}))
        a=[[0],[1],[2,3],[4]];b=[[0],[1],[2],[3],[4]]
        base={(0,4),(1,0),(3,3)}
        self.assertFalse(bracket_features(np.eye(5),a,b,base,{e:.1 for e in base}))

    def test_previous_edges_are_never_overwritten(self):
        f=bracket_features(self.raw,self.a,self.b,self.base,self.margins)
        conflict=self.base|{(1,0)}
        self.assertEqual(extend_brackets(self.base,conflict,f,POL),conflict)
        partial=self.base|{(1,1)}
        self.assertEqual(extend_brackets(self.base,partial,f,POL),self.expected)
        with self.assertRaises(ValueError):extend_brackets(self.base,set(),f,POL)

    def test_each_guard_is_independent(self):
        f=bracket_features(self.raw,self.a,self.b,self.base,self.margins)
        for k,value in dict(anchorMargin=.1,voteFraction=.6,unionGain=1.,flankMargin=2.,
                            globalLoss=-1.,rawMean=.99).items():
            self.assertEqual(extend_brackets(self.base,self.base,f,{**POL,k:value}),self.base,k)


if __name__=="__main__":unittest.main()
