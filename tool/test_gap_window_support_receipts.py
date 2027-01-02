"""Aggregate evidence and freeze-integrity tests. No source text committed."""
import hashlib
import json
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1] / "docs" / "benchmarks"


class WindowSupportReceiptsTest(unittest.TestCase):
    def setUp(self):
        names = ("caesar-initial", "caesar-development", "tacitus-qualification")
        self.raw = [(ROOT / f"gap-window-support-{n}.json").read_bytes() for n in names]
        self.initial, self.dev, self.qual = map(json.loads, self.raw)

    def test_initial_and_refined_frozen_selection(self):
        self.assertEqual(len(self.initial["candidates"]), 72)
        self.assertFalse(self.initial["selectionQualified"])
        self.assertEqual(len(self.dev["candidates"]), 168)
        self.assertEqual(self.dev["candidates"][:72], self.initial["candidates"])
        self.assertTrue(self.dev["selectionQualified"])
        self.assertEqual(sum(r["eligible"] for r in self.dev["candidates"]), 6)
        chosen = next(c for c in self.dev["candidates"] if c["policy"] == self.dev["selected"])
        self.assertTrue(chosen["eligible"])
        self.assertEqual(chosen["correctEdges"], 149)
        self.assertEqual(self.dev["selected"], {"cosine": .72, "coverage": .25, "margin": 0.0, "contrast": .01})
        self.assertEqual(self.qual["frozenPolicy"], self.dev["selected"])
        self.assertEqual(self.qual["frozenPolicySourceSha256"], hashlib.sha256(self.raw[1]).hexdigest())
        self.assertEqual(self.qual["selectionRule"], self.dev["selectionRule"])
        self.assertTrue(self.qual["developmentQualified"])

    def test_independent_work_provenance(self):
        self.assertNotEqual(self.dev["work"], self.qual["work"])
        self.assertFalse(set(self.dev["translators"]) & set(self.qual["translators"]))
        self.assertNotEqual(self.dev["inputSha256"], self.qual["inputSha256"])
        self.assertEqual(self.dev["modelSha256"], self.qual["modelSha256"])
        self.assertEqual(self.dev["localVectorCacheSha256"], self.initial["localVectorCacheSha256"])
        self.assertEqual([self.dev["uniqueLocalWindows"], self.qual["uniqueLocalWindows"]], [351, 307])
        for r in (self.initial, self.dev, self.qual):
            self.assertEqual(r["licence"], "CC-BY-SA-4.0")
            self.assertEqual(r["tier"], "B")
            self.assertEqual(r["modelLicence"], "MIT")
            self.assertEqual(r["truncatedWindows"], 0)
            self.assertEqual(len(r["sampleRefs"]), 12)
            self.assertEqual(len(r["inputs"]), 2)
            self.assertEqual(r["revision"], "b90cd90b1721c76bbf692540a9d006a2373c1e8a")
            self.assertEqual(len(r["results"]), 30)
            self.assertEqual(sum(x["windowSupport"]["goldEdges"] == 0 for x in r["results"].values()), 6)

    def test_frozen_qualification_is_not_promoted(self):
        q = self.qual["qualification"]
        self.assertFalse(q["eligible"])
        self.assertEqual(q["correctEdges"], 103)
        self.assertEqual(q["acceptedEdges"], 103)
        self.assertEqual(q["goldEdges"], 179)
        self.assertEqual(q["absentDirectionalEdges"], 0)
        self.assertEqual(q["disjointAcceptedEdges"], 0)
        self.assertEqual(q["emptyOverlappingScenarios"], 1)
        self.assertEqual(q["recall"], 103/179)
        rows = self.qual["results"]
        self.assertEqual(sum(r["previousOmissionMargin"]["correctEdges"] for r in rows.values()), 94)
        self.assertEqual(sum(r["windowSupport"]["multiUnitBlocks"] for r in rows.values()), 19)
        self.assertEqual([k for k, r in rows.items()
                          if r["windowSupport"]["goldEdges"] and not r["windowSupport"]["acceptedEdges"]],
                         ["sourceMerged/offsetSuffixPrefix"])
        for r in rows.values():
            selected = r["windowSupport"]
            self.assertEqual(selected["falseEdges"], 0)
            self.assertEqual(selected["absentSourceEdges"], 0)
            self.assertEqual(selected["absentTargetEdges"], 0)
            self.assertLessEqual(selected["correctEdges"], selected["goldEdges"])


if __name__ == "__main__":
    unittest.main()
