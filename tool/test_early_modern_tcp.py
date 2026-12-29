#!/usr/bin/env python3
"""Unit tests for the Early Modern Philosophy & Natural Philosophy (TCP) pipeline."""
from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))

import early_modern_tcp as em
import early_modern_tcp_index as em_index
from licence_tiers import tier


class EarlyModernTcpTests(unittest.TestCase):
    def test_unique_tcp_ids_and_languages(self) -> None:
        tcps = [entry[0] for entry in em.EARLY_MODERN_TCP_WORKS]
        self.assertEqual(len(tcps), len(set(tcps)), 'duplicate TCP ID in EARLY_MODERN_TCP_WORKS')
        self.assertGreaterEqual(len(tcps), 70)
        langs = {entry[1] for entry in em.EARLY_MODERN_TCP_WORKS}
        self.assertEqual(langs, {'en', 'la'})

    def test_missing_pin_yields_no_rows(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            self.assertEqual(em_index.rows(Path(tmp)), [])

    def test_registry_if_present_is_strictly_tier_a(self) -> None:
        if not em.REGISTRY.exists():
            return
        doc = json.loads(em.REGISTRY.read_text(encoding='utf-8'))
        seen = set()
        for w in doc['works']:
            self.assertEqual(w['tier'], 'A', w['slug'])
            self.assertEqual(w['licence'], 'CC0-1.0', w['slug'])
            self.assertEqual(tier(w['licence']), 'A', w['slug'])
            self.assertGreater(w['words'], 500, w['slug'])
            self.assertNotIn(w['slug'], seen)
            seen.add(w['slug'])


if __name__ == '__main__':
    unittest.main()
