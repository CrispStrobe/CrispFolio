import gzip
import json
from pathlib import Path
import tempfile
import unittest

from study13_epic_retrieval import evaluate, passim_rankings, ranked


class EpicRetrievalTest(unittest.TestCase):
    def test_known_positive_and_unjudged(self):
        result = evaluate({"q": ["b", "a"], "r": []},
                          {"q": ["a"], "r": ["c"]}, {"a", "b", "c"})
        self.assertEqual(result["retrieved_known"], 1)
        self.assertEqual(result["micro_recall_at_10"], 0.5)
        self.assertEqual(result["hit_rate_at_10"], 0.5)
        self.assertEqual(result["unjudged_returned"], 1)
        self.assertAlmostEqual(result["known_ndcg_at_10"], 0.5 / 1.584962500721156)

    def test_invalid_queries_and_candidates(self):
        for rankings in ({}, {"q": ["a", "a"]}, {"q": ["missing"]}):
            with self.assertRaises(ValueError):
                evaluate(rankings, {"q": ["a"]}, {"a"})

    def test_deterministic_ties_and_budget(self):
        self.assertEqual(ranked({"b": 3, "a": 3, "c": 2}), ["a", "b", "c"])
        self.assertEqual(len(ranked({str(i): i for i in range(20)})), 10)

    def test_passim_requires_success_and_deduplicates(self):
        with tempfile.TemporaryDirectory() as tmp:
            directory = Path(tmp)
            queries = {"q": {"text": "abcd"}}
            sources = {"s": {"text": "abcd"}}
            with self.assertRaisesRegex(ValueError, "completion marker"):
                passim_rankings(directory, queries, sources)
            (directory / "_SUCCESS").touch()
            with self.assertRaisesRegex(ValueError, "No Spark alignment part files"):
                passim_rankings(directory, queries, sources)
            (directory / "part-00000.json").touch()
            self.assertEqual(passim_rankings(directory, queries, sources), {"q": []})
            row = {"id": "q", "id2": "s", "begin": 0, "end": 4,
                   "begin2": 0, "end2": 4, "matches": 4}
            (directory / "part-00000.json").write_text(json.dumps(row) + "\n" + json.dumps(row))
            self.assertEqual(passim_rankings(directory, queries, sources), {"q": ["s"]})
            with gzip.open(directory / "part-00001.json.gz", "wt", encoding="utf-8") as f:
                f.write(json.dumps(row) + "\n")
            self.assertEqual(passim_rankings(directory, queries, sources), {"q": ["s"]})
            row["end2"] = 5
            (directory / "part-00000.json").write_text(json.dumps(row))
            with self.assertRaisesRegex(ValueError, "Out-of-bounds"):
                passim_rankings(directory, queries, sources)
