"""Synthetic review protocol fixtures only; not historical evidence."""
import copy
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from semantic_span_gold_eval import evaluate, validate_gold, validate_independence


def edition(language, sha, ids, statuses):
    return {"edition": language, "language": language, "licence": "synthetic",
            "revision": "fixture", "segmentationSha256": sha * 64,
            "units": [{"id": i, "status": s} for i, s in zip(ids, statuses)]}


def gold(split="development"):
    q = split == "qualification"
    return {"schema": "span-gold-v1", "split": split,
            "work": "independent-work" if q else "dev-work",
            "translator": "independent-translator" if q else "dev-translator",
            "annotationSource": "fixture", "annotationRevision": "fixture",
            "annotationLicence": "synthetic", "reviewScope": "exhaustive-within-reviewed-units",
            "source": edition("lat", "c" if q else "a", ["a", "b", "c", "d"],
                              ["covered", "partial", "absent", "unknown"]),
            "target": edition("eng", "d" if q else "b", ["1", "2", "3", "4"],
                              ["covered", "partial", "absent", "unknown"]),
            "sure": [["a", "1"], ["a", "2"]], "possible": [["b", "2"]]}


def predictions(g, edges=None, blocks=None, policy=b"test policy"):
    return {"schema": "span-predictions-v1", "policySha256": hashlib.sha256(policy).hexdigest(),
            "sourceSegmentationSha256": g["source"]["segmentationSha256"],
            "targetSegmentationSha256": g["target"]["segmentationSha256"],
            **({"edges": edges} if blocks is None else {"blocks": blocks})}


class SpanGoldTest(unittest.TestCase):
    def test_partial_unknown_and_explicit_absent(self):
        g = gold()
        p = predictions(g, [["a", "1"], ["b", "2"], ["b", "1"], ["d", "1"],
                            ["c", "4"], ["d", "3"], ["d", "4"]])
        r = evaluate(g, p)
        self.assertEqual((r["sureHits"], r["possibleOnlyHits"], r["falseEdges"], r["unjudgedEdges"]), (1, 1, 3, 2))
        self.assertEqual(r["absentEdges"], 2)
        self.assertEqual(r["sureRecall"], .5)
        self.assertEqual(r["precisionJudged"], .4)
        self.assertEqual(r["precisionLowerBound"], 2 / 7)
        self.assertEqual(r["units"]["source"]["partial"]["supported"], 1)
        self.assertEqual(r["units"]["source"]["absent"]["linkedRate"], 1)
        self.assertEqual(r["units"]["target"]["unknown"]["linkedRate"], 1)

    def test_rectangle_counts_cartesian_false_edge(self):
        g = gold()
        r = evaluate(g, predictions(g, blocks=[{"from": 0, "to": 2, "start": 0, "end": 2}]))
        self.assertEqual((r["acceptedEdges"], r["sureHits"], r["possibleOnlyHits"], r["falseEdges"]), (4, 2, 1, 1))
        self.assertEqual(r["sureRecall"], 1)
        self.assertEqual(r["precisionJudged"], .75)

    def test_abstention_not_perfect_precision(self):
        g = gold()
        r = evaluate(g, predictions(g, []))
        self.assertIsNone(r["precisionJudged"])
        self.assertIsNone(r["judgedCoverage"])
        self.assertEqual(r["sureRecall"], 0)
        self.assertEqual(r["units"]["source"]["absent"]["linkedRate"], 0)

    def test_disjoint_control_null_recall(self):
        g = gold()
        g["sure"] = g["possible"] = []
        for side in ("source", "target"):
            for unit in g[side]["units"]:
                unit["status"] = "absent"
        r = evaluate(g, predictions(g, [["a", "1"]]))
        self.assertIsNone(r["sureRecall"])
        self.assertEqual(r["falseEdges"], 1)
        self.assertEqual(r["absentEdges"], 1)

    def test_invalid_gold(self):
        for change in (lambda g: g["sure"].append(["c", "1"]),
                       lambda g: g["sure"].append(["a", "1"]),
                       lambda g: g["possible"].append(["a", "2"]),
                       lambda g: g["source"]["units"].append(g["source"]["units"][0]),
                       lambda g: g["possible"].clear(),
                       lambda g: g.update(reviewScope="incomplete")):
            with self.subTest(change=change):
                g = gold()
                change(g)
                with self.assertRaises(ValueError):
                    validate_gold(g)

    def test_invalid_prediction(self):
        g = gold()
        block = {"from": 0, "to": 1, "start": 0, "end": 1}
        for p in (predictions(g, [["a", "1"], ["a", "1"]]),
                  predictions(g, [["missing", "1"]]),
                  predictions(g, blocks=[block, block]),
                  predictions(g, blocks=[{**block, "to": True}]),
                  predictions(g, blocks=[{**block, "end": 9}]),
                  {**predictions(g, []), "sourceSegmentationSha256": "0" * 64},
                  {**predictions(g, []), "blocks": []}):
            with self.subTest(p=p), self.assertRaises(ValueError):
                evaluate(g, p)

    def test_independent_split(self):
        d, q = gold(), gold("qualification")
        validate_independence(d, q)
        for key in ("work", "translator"):
            same = copy.deepcopy(q)
            same[key] = d[key].upper()
            with self.assertRaises(ValueError):
                validate_independence(d, same)
        q["target"]["segmentationSha256"] = d["source"]["segmentationSha256"]
        with self.assertRaises(ValueError):
            validate_independence(d, q)

    def test_frozen_receipt_cli(self):
        script = Path(__file__).with_name("semantic_span_gold_eval.py")
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            def write(name, value):
                path = root / name
                path.write_text(json.dumps(value))
                return str(path)
            policy = root / "policy"
            policy.write_bytes(b"test policy")
            d, q = gold(), gold("qualification")
            dg, dp = write("dev-gold", d), write("dev-pred", predictions(d, []))
            qg, qp = write("qual-gold", q), write("qual-pred", predictions(q, []))
            def run(*args):
                return subprocess.run([sys.executable, str(script), *args, "--policy", str(policy)],
                                      text=True, capture_output=True)
            dev = run(dg, dp)
            self.assertEqual(dev.returncode, 0, dev.stderr)
            receipt = root / "receipt"
            receipt.write_text(dev.stdout)
            flags = ["--development-gold", dg, "--development-predictions", dp,
                     "--development-receipt", str(receipt)]
            self.assertNotEqual(run(qg, qp).returncode, 0)
            qual = run(qg, qp, *flags)
            self.assertEqual(qual.returncode, 0, qual.stderr)
            self.assertEqual(json.loads(qual.stdout)["developmentReceiptSha256"],
                             hashlib.sha256(receipt.read_bytes()).hexdigest())
            receipt.write_text("{}")
            self.assertNotEqual(run(qg, qp, *flags).returncode, 0)
            receipt.write_text(dev.stdout)
            policy.write_bytes(b"changed policy")
            self.assertNotEqual(run(qg, qp, *flags).returncode, 0)


if __name__ == "__main__":
    unittest.main()
