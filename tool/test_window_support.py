"""Network-free tests; scientific diagnostics use optional NumPy/SciPy."""
import importlib.util
import json
from pathlib import Path
import tempfile
import unittest

from prepare_window_support import add_cross_work_cases

HAS_SCIENCE = all(importlib.util.find_spec(m) is not None for m in ("numpy", "scipy"))


class CrossWorkTest(unittest.TestCase):
    def test_cross_work_prefixes_only_labels_and_retains_windows(self):
        def panel(name, x):
            return dict(id=name, pair="grc-eng", inputs=[], cases={"intact": [
                [dict(ref="same", windows=[x])], [dict(ref="same", windows=[x+1])]]})
        with tempfile.TemporaryDirectory() as tmp:
            p = Path(tmp)
            data = dict(panels=[panel("a", 0), panel("b", 2)])
            (p/"manifest.json").write_text(json.dumps(data))
            (p/"encoding.json").write_text("unchanged")
            add_cross_work_cases(p, [("a", "b")])
            m = json.loads((p/"manifest.json").read_text())
            self.assertEqual(len(m["panels"]), 4)
            self.assertEqual(m["panels"][:2], data["panels"])
            a, b = m["panels"][2]["cases"]["cross-work"]
            self.assertEqual(a[0], dict(ref="a:same", windows=[0]))
            self.assertEqual(b[0], dict(ref="b:same", windows=[3]))
            self.assertEqual((p/"encoding.json").read_text(), "unchanged")


@unittest.skipUnless(HAS_SCIENCE, "Optional local scientific dependencies")
class DirectionalSupportTest(unittest.TestCase):
    def test_qualification_rejects_relabelled_seen_reference(self):
        from benchmark_window_support import overlaps_examined
        def p(id,ref,sha="same"):
            return dict(id=id,selectedRefs=[ref],inputs=[dict(url="p.json",sha256=sha),
                                                         dict(url="LICENSE.md",sha256="licence")])
        self.assertTrue(overlaps_examined([p("old","A")],[p("new","A")]))
        self.assertFalse(overlaps_examined([p("old","A")],[p("new","B")]))
        self.assertFalse(overlaps_examined([p("old","A")],[p("new","A","different")]))

    def test_two_direction_minimum_and_ties(self):
        import numpy as np
        from benchmark_window_support import directional_support
        # Both first two source windows choose the first target parent;
        # two of its three target windows prefer the second source parent.
        matrix = np.array([[.9, .8, .2, .1],
                           [.7, .6, .2, .1],
                           [.8, .9, .95, .96]])
        a = [np.array([0,1]), np.array([2])]
        b = [np.array([0,1,2]), np.array([3])]
        score = directional_support(matrix, a, b)
        self.assertAlmostEqual(score[0,0], 1/3)
        self.assertAlmostEqual(score[1,1], 1)
        self.assertTrue(np.all(directional_support(np.ones_like(matrix), a, b) == 0))

    def test_repair_abstains_or_preserves_and_does_not_duplicate(self):
        from benchmark_window_support import Link, Support, apply_policy
        def link(i,j,score=.9):
            return Link(i,j,score,.8,.8)
        ev = Support(4,4,(link(0,1),link(1,0),link(3,3)),
                     (link(0,0),link(1,1)), (link(0,0),link(1,1)),
                     (link(0,0),link(1,1)), True)
        p = dict(method="centered",rawFloor=.8,directionalFraction=.3,
                 supportView="both",minimumAnchors=2,minimumCoverage=.5,
                 multiscale=True,fallback="abstain",repair="repair")
        self.assertEqual(apply_policy(ev,p), {(0,0),(1,1),(3,3)})
        self.assertEqual(apply_policy(ev,dict(p,minimumAnchors=3)), set())
        self.assertEqual(apply_policy(ev,dict(p,minimumAnchors=3,fallback="baseline")),
                         {(0,1),(1,0),(3,3)})

    def test_split_corroboration_is_complete_and_preserves_raw_extension(self):
        from unittest.mock import patch
        from benchmark_window_splits import hybrid, split_units
        import numpy as np
        units=[(frozenset({"a"}),np.eye(4)),(frozenset({"b"}),np.eye(4)[:1])]
        parts=split_units(units)
        self.assertEqual([len(x[1]) for x in parts],[2,2,1])
        self.assertEqual(parts[0][0],parts[1][0])
        base={(0,0),(2,2)}
        raw=(base,[],[],{},3,(4,4))
        center=(base,[],[],{},3,(4,4))
        fixed={"raw":base}
        gates={"raw":True,"centered":True}
        chosen={"policy":{"voteScale":1,"outsideMargin":.01}}
        policy={"rawVoteScale":.25,"rawOutsideMargin":0.,"centerVoteScale":.75}
        full=frozenset({(0,0),(0,1)})
        half=frozenset({(0,1)})
        with patch("benchmark_window_splits.eligible_blocks",side_effect=[[half],[full]]):
            self.assertEqual(hybrid((raw,center),fixed,gates,chosen,policy),base)
        with patch("benchmark_window_splits.eligible_blocks",side_effect=[[full],[full]]):
            self.assertEqual(hybrid((raw,center),fixed,gates,chosen,policy),base|full)
        with patch("benchmark_window_splits.eligible_blocks",side_effect=[[full],[full]]):
            self.assertEqual(hybrid((raw,center),{"raw":base|{(1,1)}},gates,chosen,policy),
                             base|{(1,1)})

    def test_label_blind_and_permutation_equivariant(self):
        import numpy as np
        from benchmark_window_support import support
        rng = np.random.default_rng(42)
        v = rng.normal(size=(12,8)); v /= np.linalg.norm(v,axis=1,keepdims=True)
        a = [dict(windows=[i,i+1],ref="wrong") for i in range(0,6,2)]
        b = [dict(windows=[i,i+1],ref="irrelevant") for i in range(6,12,2)]
        x = support(a,b,v)
        y = support(a,[dict(windows=z["windows"],ref="other") for z in reversed(b)],v)
        for k in ("base","scaled","centered","consensus"):
            self.assertEqual({e.edge for e in getattr(x,k)},
                             {(i,2-j) for i,j in (e.edge for e in getattr(y,k))})


if __name__ == "__main__":
    unittest.main()
