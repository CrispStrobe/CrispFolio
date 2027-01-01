import json
import unittest

from research_rankings import PIN, RECEIPT, replay


def receipt(*rows):
    return json.dumps(dict(verses=5, windows=1, probes=rows)).encode()


PROBE = dict(
    kind="excerpt", origin="1", expected=["a", "b"], bestCosine=0.8, gap=0.1,
    lexical=["c", "b", "a"], semantic=[], hybrid=["a"],
)


class ResearchRankingsTest(unittest.TestCase):
    def test_pinned_passage_reuse_receipt(self):
        result = replay(RECEIPT.read_bytes())
        self.assertEqual(result["provenance"]["sha256"], PIN)
        self.assertEqual(result["provenance"]["generator"], "tool/benchmark_reuse.py")
        for kind, channel, n, hits1, hits5, mrr in [
            ("excerpt", "lexical", 7, 5, 6, 5.2 / 7),
            ("excerpt", "semantic", 7, 6, 6, 6 / 7),
            ("excerpt", "hybrid", 7, 6, 7, (6 + 1 / 3) / 7),
            ("constructed", "lexical", 5, 0, 0, 0),
            ("constructed", "semantic", 5, 1, 2, 0.3),
            ("constructed", "hybrid", 5, 1, 2, 0.3),
        ]:
            row = result["groups"][kind][channel]
            self.assertEqual((row["probes"], row["hits_at_1"], row["hits_at_5"]), (n, hits1, hits5))
            self.assertAlmostEqual(row["hit_at_1"], hits1 / n)
            self.assertAlmostEqual(row["hit_at_5"], hits5 / n)
            self.assertAlmostEqual(row["mrr_at_5"], mrr)
        self.assertEqual(result["augustineShortlist"]["constructed"]["hits_at_5"], 3)
        for row in result["groups"]["control"].values():
            self.assertEqual(row, dict(probes=2, with_suggestions=2, suggestions=10))

    def test_first_acceptable_rank_and_repeated_queries(self):
        result = replay(receipt(PROBE, PROBE, dict(PROBE, lexical=["c"])))
        self.assertEqual(result["provenance"]["source"], "custom")
        row = result["groups"]["excerpt"]["lexical"]
        self.assertEqual(row["ranks"], [2, 2, None])
        self.assertAlmostEqual(row["mrr_at_5"], 1 / 3)
        self.assertEqual(result["groups"]["excerpt"]["semantic"]["mrr_at_5"], 0)

    def test_controls_count_suggestions_only(self):
        control = dict(PROBE, kind="control", expected=[], augustineShortlist=[])
        result = replay(receipt(control, dict(control, lexical=[])))
        row = result["groups"]["control"]["lexical"]
        self.assertEqual(row, dict(probes=2, with_suggestions=1, suggestions=3))

    def test_rejects_malformed_rankings_and_unjudged_probes(self):
        for changes in [
            dict(kind="unknown"), dict(kind="control", augustineShortlist=[]),
            dict(expected=[]), dict(expected=None), dict(expected=["a", "a"]),
            dict(semantic=list("abcdef")), dict(hybrid=["a", "a"]),
            dict(lexical="a"), dict(lexical=[None]), dict(lexical=[" "]),
            dict(bestCosine=float("nan")), dict(gap=-1), dict(extra=True),
        ]:
            with self.subTest(changes=changes), self.assertRaises(ValueError):
                replay(receipt(dict(PROBE, **changes)))
        for data in [
            receipt(), receipt({k: v for k, v in PROBE.items() if k != "expected"}),
            receipt(PROBE).replace(b'"verses":', b'"verses": 1, "verses":'),
        ]:
            with self.assertRaises(ValueError):
                replay(data)
