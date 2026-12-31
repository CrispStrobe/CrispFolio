"""Model-free coverage and gate regression fixtures."""
import unittest
import json
try:
    import numpy as np
    import scipy
except ModuleNotFoundError as e:
    if e.name not in ("numpy","scipy"):raise
    raise unittest.SkipTest("Optional NumPy/SciPy diagnostics unavailable") from e
from benchmark_length_support import cross_work
from benchmark_paragraph_splits import metrics
from semantic_length_support import (support_required,eligible_blocks,build_evidence,proposal,apply_gate,nonconflicting_extension)

POLICY={"rawFloor":.72,"outsideMargin":.01,"voteScale":1.,"minDistinct":1,"footprintCorrection":False}
GATE={"minimumAnchors":2,"minimumFraction":.5,"unitMargin":.01}


class LengthSupportTests(unittest.TestCase):
    def test_sublinear_support(self):
        self.assertEqual([support_required(n,1) for n in (1,2,4,16,100)],[1,2,2,4,10])
        self.assertEqual(support_required(1,2),1)
        self.assertEqual(support_required(100,1,.4),41)
        for n,s in ((0,1),(1,float("nan")),(2,0)):
            with self.assertRaises(ValueError):support_required(n,s)

    def test_split_recovery_with_independent_unit_anchors(self):
        raw=np.eye(4)*.7+.2
        e=build_evidence(raw,[[0,1],[2],[3]],[[0],[1],[2],[3]])
        expanded,anchors,size=proposal(e,POLICY)
        result,n,passed=apply_gate(e[0],expanded,anchors,size,GATE)
        self.assertTrue(passed)
        self.assertEqual(n,2)
        self.assertEqual(json.loads(json.dumps({"count":n,"passed":passed})),{"count":2,"passed":True})
        self.assertEqual(result,{(0,0),(0,1),(1,2),(2,3)})
        rejected,_,passed=apply_gate(e[0],expanded,anchors,size,{**GATE,"minimumAnchors":3})
        self.assertFalse(passed)
        self.assertEqual(rejected,e[0])

    def test_long_split_with_footprint_correction(self):
        raw=np.eye(16)*.7+.2
        e=build_evidence(raw,[list(range(8)),list(range(8,12)),list(range(12,16))],
            [list(range(0,4)),list(range(4,8)),list(range(8,12)),list(range(12,16))])
        expanded,anchors,size=proposal(e,{**POLICY,"minDistinct":2,"footprintCorrection":True})
        result,_,passed=apply_gate(e[0],expanded,anchors,size,GATE)
        self.assertTrue(passed)
        self.assertEqual(result,{(0,0),(0,1),(1,2),(2,3)})

    def test_overlapping_maximal_blocks_abstain(self):
        base={(3,3)}
        x=frozenset({(0,0),(0,1)});y=frozenset({(0,1),(0,2)})
        self.assertEqual(nonconflicting_extension(base,[x,y]),base)
        self.assertEqual(nonconflicting_extension(base,[x,frozenset({(0,0)})]),base|x)

    def test_tied_or_weak_windows_abstain(self):
        for raw in (np.full((4,4),.9),np.eye(4)*.2+.2):
            e=build_evidence(raw,[[0,1],[2],[3]],[[0],[1],[2],[3]])
            expanded,anchors,size=proposal(e,POLICY)
            self.assertEqual(expanded,e[0])
            self.assertEqual(anchors,[])

    def test_cross_work_negative_ids_cannot_collide(self):
        rows=[(frozenset({str(i)}),np.eye(3)[i:i+1]) for i in range(3)]
        a,b,e=cross_work(rows,rows)
        measured=metrics(e[0],a,b)
        self.assertEqual(measured["gold"],0)
        self.assertEqual(measured["correct"],0)
        self.assertEqual(measured["false"],3)

    def test_gate_requires_unit_margin_not_just_window_anchors(self):
        base={(0,0),(1,1)};extended=base|{(2,2)}
        got,n,passed=apply_gate(base,extended,[((0,0),.005),((1,1),.01)],3,GATE)
        self.assertEqual(got,base)
        self.assertEqual(n,0)
        self.assertFalse(passed)


if __name__=="__main__":unittest.main()
