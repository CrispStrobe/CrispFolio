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
import early_modern_tcp_wave2 as em2
import early_modern_tcp_wave3 as em3
from licence_tiers import tier


class EarlyModernTcpTests(unittest.TestCase):
    def test_unique_tcp_ids_and_languages(self) -> None:
        tcps1 = [entry[0] for entry in em.EARLY_MODERN_TCP_WORKS]
        tcps2 = [entry[1] for entry in em2.WAVE2_TCP_WORKS]
        tcps3 = [entry[1] for entry in em3.WAVE3_TCP_WORKS]
        self.assertEqual(len(tcps1), len(set(tcps1)), 'duplicate TCP ID in Wave 1')
        self.assertEqual(len(tcps2), len(set(tcps2)), 'duplicate TCP ID in Wave 2')
        self.assertEqual(len(tcps3), len(set(tcps3)), 'duplicate TCP ID in Wave 3')
        self.assertEqual(set(tcps1) & set(tcps2), set(), 'overlap between Wave 1 and Wave 2')
        self.assertEqual(set(tcps1) & set(tcps3), set(), 'overlap between Wave 1 and Wave 3')
        self.assertEqual(set(tcps2) & set(tcps3), set(), 'overlap between Wave 2 and Wave 3')
        self.assertGreaterEqual(len(tcps1), 70)
        self.assertGreaterEqual(len(tcps2), 115)
        self.assertGreaterEqual(len(tcps3), 90)
        langs = (
            {entry[1] for entry in em.EARLY_MODERN_TCP_WORKS}
            | {entry[2] for entry in em2.WAVE2_TCP_WORKS}
            | {entry[2] for entry in em3.WAVE3_TCP_WORKS}
        )
        self.assertEqual(langs, {'en', 'la'})

    def test_missing_pin_yields_no_rows(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            self.assertEqual(em_index.rows('early-modern-tcp', Path(tmp)), [])
            self.assertEqual(em_index.rows('creeds-and-councils', Path(tmp)), [])

    def test_registries_if_present_are_strictly_tier_a(self) -> None:
        seen = set()
        for reg_path in (em.REGISTRY, em2.REGISTRY, em3.REGISTRY):
            if not reg_path.exists():
                continue
            doc = json.loads(reg_path.read_text(encoding='utf-8'))
            for w in doc['works']:
                col = w.get('collection', 'early-modern-tcp')
                self.assertEqual(w['tier'], 'A', w['slug'])
                if col == 'early-modern-tcp':
                    self.assertEqual(w['licence'], 'CC0-1.0', w['slug'])
                else:
                    self.assertIn(w['licence'], ('CC0-1.0', 'LicenseRef-Public-Domain'), w['slug'])
                self.assertEqual(tier(w['licence']), 'A', w['slug'])
                self.assertGreater(w['words'], 500, w['slug'])
                self.assertNotIn(w['slug'], seen)
                seen.add(w['slug'])


if __name__ == '__main__':
    unittest.main()
