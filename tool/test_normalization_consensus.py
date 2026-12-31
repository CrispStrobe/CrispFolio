"""Model-free tests of raw/normalization reciprocal rescue."""
import unittest
try:
    import numpy as np
    import scipy
except ModuleNotFoundError as e:
    if e.name not in ("numpy", "scipy"):
        raise
    raise unittest.SkipTest("Optional NumPy/SciPy diagnostics unavailable") from e

from benchmark_normalization_consensus import evidence, rescue, grid, unit_cosine, replace_weak, replacement_grid

POL=dict(rank=2,loss=.03,rawFloor=.75,normMargin=.0,anchors=1,fraction=.0,closedOnly=False)

class NormalizationTests(unittest.TestCase):
    def test_baseline_and_unoccupied_normalized_link(self):
        # Raw top ties at the center; normalized view makes one link strict.
        raw=np.array([[.95,.5,.5],[.5,.85,.85],[.5,.85,.85]])
        norm=np.array([[.95,.5,.5],[.5,.95,.35],[.5,.3,.95]])
        e=evidence(raw,norm)
        self.assertEqual(e[0],{(0,0)})
        self.assertEqual(e[1],{(0,0),(1,1),(2,2)})
        self.assertEqual(rescue(e,POL),e[1])
        self.assertEqual(rescue(e,{**POL,"rank":1}),e[0])

    def test_occupied_endpoints_never_replaced(self):
        raw=np.array([[.95,.3,.3],[.3,.96,.8],[.3,.8,.96]])
        norm=np.array([[.95,.3,.3],[.3,.8,.96],[.3,.96,.8]])
        e=evidence(raw,norm)
        self.assertEqual(rescue(e,POL),e[0])

    def test_overlap_floor_and_closed_scope(self):
        e=({(0,0)}, {(0,0),(1,1)}, 1, 3,
           [((1,1),2,.01,.85,.05,False)])
        self.assertEqual(rescue(e,{**POL,"anchors":2}),e[0])
        self.assertEqual(rescue(e,{**POL,"fraction":.5}),e[0])
        self.assertEqual(rescue(e,{**POL,"closedOnly":True}),e[0])
        self.assertEqual(rescue(e,None),e[0])

    def test_full_pool_rank_margin_and_score(self):
        e=(set(),set(),1,3,[((0,0),3,.0,.9,.03,False),
                           ((1,1),2,.04,.9,.03,False),
                           ((2,2),2,.01,.7,.03,False)])
        self.assertEqual(rescue(e,POL),set())

    def test_weak_replacement_is_atomic_and_rejects_strong_conflict(self):
        p=dict(rank=2,loss=.03,rawFloor=.75,normMargin=.005,anchors=1,
               fraction=.15,weakRawMargin=.02,normContradiction=.005)
        base={(0,0),(1,1),(2,2)}
        r1=(((1,2),2,.01,.85,.05,False),frozenset({(1,1),(2,2)}),.01,-.02)
        r2=(((2,1),2,.01,.85,.05,False),frozenset({(1,1),(2,2)}),.01,-.02)
        e=(base,{(0,0),(1,2),(2,1)},1,3,[],[r1,r2])
        self.assertEqual(replace_weak(e,p),{(0,0),(1,2),(2,1)})
        strong=(*r2[:2],.03,r2[3])
        self.assertEqual(replace_weak((*e[:5],[r1,strong]),p),base)
        weak_contradiction=(*r2[:3],-.001)
        self.assertEqual(replace_weak((*e[:5],[r1,weak_contradiction]),p),base)
        self.assertEqual(replace_weak(e,None),base)
        self.assertEqual(len(replacement_grid()),288)

    def test_invalid_matrices(self):
        with self.assertRaises(ValueError):
            evidence(np.eye(3),np.eye(2))
        with self.assertRaises(ValueError):
            evidence(np.array([[np.nan,1],[1,1]]),np.eye(2))

    def test_unit_cosine_and_grid_are_deterministic(self):
        a=[(frozenset({"x"}),np.eye(2))]
        b=[(frozenset({"other"}),np.eye(2)[:1])]
        self.assertAlmostEqual(unit_cosine(a,b)[0,0],.75)
        self.assertEqual(len(grid()),432)
        self.assertEqual(grid(),grid())

if __name__=="__main__":
    unittest.main()
