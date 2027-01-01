import copy
import unittest
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest.mock import patch

from study13_epic_retrieval import BUDGET, DATASET, PINS, QUERY_COUNT, REVISION
from study19_blind_review import METHODS, PROTOCOL, build_panel, score, template, with_licensed_evidence


def receipt():
    result = {}
    for i, method in enumerate(METHODS):
        result[method] = {"per_query": [
            {"query_id": f"query-{q}", "returned": (
                ["source-1", "source-2"] if i == 0 else
                ["source-2", "source-3"] if i == 1 else []) if q == 0 else [],
             "known_hits": 1}
            for q in range(QUERY_COUNT)]}
    return {"protocol": "fixed-source-anchor-ablation-v1", "dataset": DATASET,
            "revision": REVISION, "licence": "CC-BY-4.0", "pins": {k:list(v) for k,v in PINS.items()},
            "review_budget_per_query": BUDGET, "source_count": PINS["corpus"][0], "results": result}


class BlindReviewTest(unittest.TestCase):
    def setUp(self):
        self.receipt = receipt()
        self.panel, _, self.lookup = build_panel(self.receipt)

    def labels(self, reviewer, values):
        return {"protocol": PROTOCOL, "panel_id": self.panel["panel_id"], "reviewer": reviewer,
                "judgments": [{"pair_id": self.lookup["query-0", src], "label": label,
                               "reason": "Constructed unit-test judgment"}
                              for src, label in values.items()]}

    def test_blind_dedup_and_detect_rank_changes(self):
        self.assertEqual(len(self.panel["pairs"]), 3)
        for row in self.panel["pairs"]:
            self.assertEqual(set(row), {"pair_id", "query_id", "source_id"})
        altered = copy.deepcopy(self.receipt)
        altered["results"][METHODS[0]]["per_query"][0]["returned"].reverse()
        self.assertNotEqual(build_panel(altered)[0]["panel_id"], self.panel["panel_id"])

    def test_evidence_from_corpus_and_queries_only(self):
        def frozen(_cache, section):
            if section == "corpus":
                return [{"id": f"source-{i}", "text": f"Source {i}"} for i in range(1, 4)]
            if section == "queries":
                return [{"id": "query-0", "text": "Query"}]
            raise AssertionError("Gold must not be loaded")
        with TemporaryDirectory() as tmp, patch("study19_blind_review.frozen_rows", side_effect=frozen):
            packet = with_licensed_evidence(self.panel, Path(tmp))
        self.assertEqual(packet["panel_id"], self.panel["panel_id"])
        self.assertTrue(all(p["query_text"] == "Query" for p in packet["pairs"]))
        self.assertTrue(all(set(p) == {"pair_id", "query_id", "source_id", "query_text", "source_text"}
                            for p in packet["pairs"]))

    def test_unjudged_not_negative(self):
        a = self.labels("A", {"source-1": "relevant", "source-2": "not_relevant"})
        b = self.labels("B", {"source-1": "relevant", "source-2": "relevant"})
        result, conflicts = score(self.receipt, a, b)
        m = result["methods"][METHODS[0]]
        self.assertEqual((m["adjudicated_pairs"], m["unresolved"]), (1, 1))
        self.assertEqual(m["precision_adjudicated_only"], 1)
        self.assertIsNone(m["precision_all_returned"])
        self.assertEqual(m["precision_bounds_all_returned"], [0.5, 1])
        self.assertEqual(conflicts, {self.lookup["query-0", "source-2"]})
        self.assertEqual(result["unsubmitted_double_reviews"], 1)

    def test_complete_adjudication_and_budget(self):
        a = self.labels("A", {"source-1": "relevant", "source-2": "not_relevant", "source-3": "not_relevant"})
        b = self.labels("B", {"source-1": "relevant", "source-2": "uncertain", "source-3": "not_relevant"})
        c = self.labels("C", {"source-2": "relevant"})
        result, conflicts = score(self.receipt, a, b, c)
        self.assertTrue(result["complete"])
        self.assertFalse(conflicts)
        m = result["methods"][METHODS[0]]
        self.assertEqual(m["precision_all_returned"], 1)
        self.assertEqual(m["relevant_per_budget"], 2/(QUERY_COUNT*BUDGET))
        self.assertEqual(result["resolved_by_adjudication"], 1)

    def test_mismatched_reviewers_or_panel(self):
        a = self.labels("A", {"source-1": "relevant"})
        with self.assertRaisesRegex(ValueError, "distinct"):
            score(self.receipt, a, a)
        b = self.labels("B", {"source-1": "relevant"})
        b["panel_id"] = "different"
        with self.assertRaisesRegex(ValueError, "different panel"):
            score(self.receipt, a, b)

    def test_blank_templates_are_not_reviews(self):
        result, _ = score(self.receipt, template(self.panel, "A"), template(self.panel, "B"))
        self.assertEqual(result["adjudicated_pairs"], 0)
        self.assertIsNone(result["methods"][METHODS[0]]["precision_adjudicated_only"])

    def test_invalid_adjudication_and_duplicate(self):
        a = self.labels("A", {"source-1": "relevant"})
        b = self.labels("B", {"source-1": "relevant"})
        c = self.labels("C", {"source-1": "not_relevant"})
        with self.assertRaisesRegex(ValueError, "double-reviewed conflicts"):
            score(self.receipt, a, b, c)
        a["judgments"] *= 2
        with self.assertRaisesRegex(ValueError, "duplicate"):
            score(self.receipt, a, b)


if __name__ == "__main__":
    unittest.main()
