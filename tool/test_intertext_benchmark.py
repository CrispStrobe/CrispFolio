#!/usr/bin/env python3
"""Unit tests for the cross-tradition anti-parallelomania benchmark and Colab triplet builder."""

from __future__ import annotations

import json
import tempfile
import unittest
from pathlib import Path

from colab_train_semitic_aligner import build_training_dataset
from eval_intertext_reception import run_benchmark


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


if __name__ == "__main__":
    unittest.main()
