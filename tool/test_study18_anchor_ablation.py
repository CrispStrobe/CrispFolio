import json
from pathlib import Path
import tempfile
import unittest

from study13_epic_retrieval import BUDGET, DATASET, REVISION, evaluate
from study18_anchor_ablation import LATIN_PRESET, POLICIES, compare


class AnchorAblationTest(unittest.TestCase):
    def fixture(self, out):
        rows = [{"id": "q", "role": "query"}, {"id": "a", "role": "source", "group": "g"}]
        (out / "input.jsonl").write_text("\n".join(json.dumps(r) for r in rows) + "\n")
        gold = {"q": ["a"]}
        (out / "gold.json").write_text(json.dumps(gold))
        original = evaluate({"q": ["a"]}, gold, {"a"})
        (out / "receipt.json").write_text(json.dumps({
            "dataset": DATASET, "revision": REVISION, "review_budget_per_query": BUDGET,
            "passim_positive_execution_control": "passed",
            "results": {"crispfolio_lexical": original, "passim_character_alignment": original},
        }))
        runs = {}
        for policy in POLICIES:
            runs[policy] = {
                "config": {"legacy_top_n": 10 if policy == "legacy_top10" else 0,
                           "exclude_terms": LATIN_PRESET if policy == "latin_preset" else [],
                           "max_source_df_ratio": 0.1 if policy == "source_df_10pct" else None,
                           "min_shared_terms": 2, "sound_weight": 0, "concept_bridge": False},
                "rankings": {"q": ["a"]}, "candidate_counts": {"q": 1}, "runtime_ms": 1,
                "resolved_source_df_exclusions": {"g": ["et"]},
            }
        return runs

    def test_receipt_requires_all_four_fixed_policies_and_equal_budget(self):
        with tempfile.TemporaryDirectory() as temp:
            out = Path(temp)
            runs = self.fixture(out)
            path = out / "anchor-ablation.json"
            path.write_text(json.dumps(runs))
            compare(out)
            result = json.loads((out / "anchor-receipt.json").read_text())
            self.assertEqual(len(result["results"]), 6)
            self.assertEqual(result["results"]["tesserae_source_df_10pct"]["retrieved_known"], 1)
            runs["source_df_10pct"]["config"]["max_source_df_ratio"] = 0.2
            path.write_text(json.dumps(runs))
            with self.assertRaises(ValueError):
                compare(out)

    def test_missing_group_and_candidate_count_fail_closed(self):
        with tempfile.TemporaryDirectory() as temp:
            out = Path(temp)
            runs = self.fixture(out)
            path = out / "anchor-ablation.json"
            runs["source_df_10pct"]["resolved_source_df_exclusions"] = {}
            path.write_text(json.dumps(runs))
            with self.assertRaises(ValueError):
                compare(out)
            runs["source_df_10pct"]["resolved_source_df_exclusions"] = {"g": ["et"]}
            runs["latin_preset"]["candidate_counts"]["q"] = 0
            path.write_text(json.dumps(runs))
            with self.assertRaises(ValueError):
                compare(out)
