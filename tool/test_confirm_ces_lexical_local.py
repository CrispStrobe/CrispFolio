"""Small wall-clock independent guards; no corpus download or model inference."""
import json
from pathlib import Path
import unittest

from confirm_ces_lexical_local import AXIS, clip_window, local_accept


class LocalBracketTest(unittest.TestCase):
    def setUp(self):
        self.policy = (96, .20, 1.5)

    def test_strict_same_parent_bracket(self):
        base = {(0, 0), (20, 20), (40, 75)}
        self.assertTrue(local_accept((10, 10), base, [50, 100], self.policy))
        for edge in ((10, 0), (10, 30), (30, 30), (30, 60), (10, 100), (0, 5)):
            self.assertFalse(local_accept(edge, base, [50, 100], self.policy), edge)
        self.assertFalse(local_accept((10, 10), base, [50, 100], None))

    def test_nearest_anchors_not_cherry_picked(self):
        base = {(0, 0), (8, 18), (20, 20)}
        self.assertFalse(local_accept((10, 10), base, [50], self.policy))
        self.assertFalse(local_accept((10, 10), {(0, 20), (20, 0)}, [50], self.policy))

    def test_span_ratio_and_position_independently(self):
        self.assertFalse(local_accept((50, 50), {(0, 0), (100, 100)}, [101], self.policy))
        self.assertFalse(local_accept((10, 20), {(0, 0), (20, 40)}, [41], self.policy))
        self.assertFalse(local_accept((5, 15), {(0, 0), (20, 20)}, [21], self.policy))
        self.assertTrue(local_accept((48, 48), {(0, 0), (96, 96)}, [97], self.policy))

    def test_clipped_group_is_not_null_or_partial_gold(self):
        groups = [((0, 1), (0,)), ((2,), (1,)), ((3,), ()), ((), (2,))]
        gold, unknown, null, closed = clip_window(groups, (1, 1), (3, 2))
        self.assertEqual(gold, {(1, 0)})
        self.assertEqual(unknown, [{0}, set()])
        self.assertEqual(null, [{2}, {1}])
        self.assertEqual(closed, {((1,), (0,))})

    def test_receipt_counts_and_exact_safety(self):
        path = Path(__file__).resolve().parents[1] / "docs/benchmarks/ces-lexical-local-bracket.json"
        r = json.loads(path.read_bytes())
        self.assertEqual(tuple(r["selected"]), self.policy)
        self.assertIn(self.policy, AXIS)
        self.assertEqual(len(r["grid"]), len(AXIS))
        self.assertFalse(r["readerPromotion"])
        self.assertEqual(sum(len(pins) for pins in r["sourcePins"].values()), 30)
        for stage, gain, unique in (("replay", 210, 55), ("tail", 40, 13)):
            views = [x["evaluation"] for x in r[stage].values()]
            self.assertEqual(sum(x["totals"]["addedCorrect"] for x in views), gain)
            self.assertEqual(sum(x["totals"]["uniqueAddedCorrect"] for x in views), unique)
            for view in views:
                t = view["totals"]
                self.assertEqual(t["wrong"], t["baselineWrong"])
                self.assertEqual(t["correct"]-t["baselineCorrect"], t["addedCorrect"])
                self.assertTrue(t["safe"])
                for c in view["cases"]:
                    self.assertFalse(c["newWrong"] or c["newUnknown"] or c["lostCorrect"])
                distinct = {tuple(e if c["case"].startswith("0:") else reversed(e))
                            for c in view["cases"] for e in c["addedCorrect"]}
                self.assertEqual(t["uniqueAddedCorrect"], len(distinct))
        self.assertEqual(r["initialParent"]["AlicesAdventuresInWonderland"]
                         ["evaluation"]["totals"]["addedCorrect"], 0)
        self.assertEqual(r["initialParent"]["Candide"]["evaluation"]["totals"]["newWrong"], 8)


if __name__ == "__main__":
    unittest.main()
