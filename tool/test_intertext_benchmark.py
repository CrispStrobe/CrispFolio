#!/usr/bin/env python3
"""Unit tests for the cross-tradition anti-parallelomania benchmark and Colab triplet builder."""

from __future__ import annotations

import json
import tempfile
import unittest
from pathlib import Path

from colab_train_semitic_aligner import build_training_dataset
from eval_intertext_reception import run_benchmark
from mine_tier_a_triplets import load_held_out_suras, mine_quran_pd_triplets, mine_syriac_cognate_triplets


class IntertextBenchmarkTests(unittest.TestCase):
    def test_crispfolio_beats_raw_bow_on_monotheistic_decoys(self) -> None:
        report = run_benchmark()
        raw = report["rawBagOfWordsBaseline"]
        cf = report["crispfolioLayer1And2"]
        # Raw BoW gets fooled by ubiquitous monotheistic vocabulary (parallelomania!)
        self.assertGreater(raw["decoyFpr"], 0.3)
        # CrispFolio Layer 1+2 achieves 100% Recall@5 with 0.0 false positives on all 10 decoys
        self.assertGreaterEqual(cf["recallAt5"], 0.95)
        self.assertEqual(cf["decoyFalsePositiveCount"], 0)
        self.assertEqual(cf["decoyFpr"], 0.0)

    def test_colab_triplet_builder_emits_valid_tier_a_jsonl(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            out = Path(tmp) / "triplets.jsonl"
            n = build_training_dataset(out)
            self.assertGreaterEqual(n, 10)
            lines = [json.loads(l) for l in out.read_text(encoding="utf-8").splitlines() if l.strip()]
            self.assertEqual(len(lines), n)
            for row in lines:
                self.assertTrue(row["query"].startswith("query: "))
                self.assertTrue(row["positive"].startswith("passage: "))
                self.assertTrue(row["hard_negative"].startswith("passage: "))

    def test_tier_a_miner_enforces_held_out_split_hygiene_and_mines_syriac(self) -> None:
        held = load_held_out_suras(Path(__file__).resolve().parent / "intertext_benchmark_gold.json")
        # Held-out benchmark suras (3, 5, 7, 18, 20, 21, 37, 112) must all be excluded
        self.assertTrue({3, 5, 7, 18, 20, 21, 37, 112}.issubset(held))

        editions = {
            "pickthall": [
                {"id": 18, "verses": [{"id": 10, "text": "The youths fled into the cave for refuge and slumber"}]},
                {"id": 12, "verses": [{"id": 4, "text": "Joseph dreamed of eleven stars, the sun and moon bowing down"}]},
                {"id": 1, "verses": [{"id": 2, "text": "Praise be to God, Lord of heaven and earth, the Merciful"}]},
            ],
            "yusuf-ali": [
                {"id": 18, "verses": [{"id": 10, "text": "When the young men betook themselves to the cave"}]},
                {"id": 12, "verses": [{"id": 4, "text": "Behold Joseph said to his father: eleven planets, sun and moon prostrated"}]},
                {"id": 1, "verses": [{"id": 2, "text": "Praise be to Allah, the Cherisher and Sustainer of the worlds"}]},
            ],
        }
        q_rows = mine_quran_pd_triplets(editions, held, max_triplets=10)
        self.assertEqual(len(q_rows), 1)
        self.assertIn("tier-a-pd-quran:12:4", q_rows[0]["source"])
        self.assertNotIn(":18:", q_rows[0]["source"])

        syr_xml = (
            '<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>'
            '<p>ܡܛܠ ܗܝܡܢܘܬܐ ܘܨܠܘܬܐ ܘܡܠܟܘܬܐ ܕܫܡܝܐ ܘܦܘܪܩܢܐ ܕܟܠܗܘܢ ܥܡܡܐ</p>'
            '</body></text></TEI>'
        )
        s_rows = mine_syriac_cognate_triplets([("test-syr", syr_xml)], max_per_doc=5)
        self.assertEqual(len(s_rows), 1)
        self.assertEqual(s_rows[0]["licence"], "CC-BY-4.0")


if __name__ == "__main__":
    unittest.main()
