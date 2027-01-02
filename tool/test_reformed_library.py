#!/usr/bin/env python3
"""Unit tests for Reformed Books Online Tier A & B licensing, TEI conversion, and pin gating."""
from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))

import reformed_library as rl
import reformed_library_index as rli
from licence_tiers import tier


class ReformedLibraryTests(unittest.TestCase):
    def test_tier_separation_and_nd_rejection(self):
        self.assertEqual(tier('LicenseRef-Public-Domain'), 'A')
        self.assertEqual(tier('CC0-1.0'), 'A')
        self.assertEqual(tier('CC-BY-4.0'), 'A')
        self.assertEqual(tier('CC-BY-SA-4.0'), 'B')
        self.assertEqual(tier('CC-BY-ND-4.0'), 'excluded')

        bad = dict(
            slug='bad-nd',
            author_id='test',
            author='Test',
            work_id='bad',
            source_id='rbo',
            title='Bad ND',
            edition='Test',
            year='1648',
            publisher='RBO',
            licence='CC-BY-ND-4.0',
            credit='Test',
            source_url='https://example.org/bad.pdf',
            source_page='https://example.org/',
            source_sha256='0' * 64,
            tei_sha256='1' * 64,
            tei_bytes=100,
            quality='cleared',
            notes='notes',
            rights_basis='nd',
            sections=1,
            paragraphs=1,
            words=10,
        )
        with self.assertRaises(ValueError):
            rl.catalog_record(bad)

    @unittest.skipUnless(__import__('importlib.util').util.find_spec('fitz'), 'pymupdf (fitz) not installed')
    def test_rbo_pdf_rejects_cc_by_nd(self):
        import fitz

        doc = fitz.open()
        page = doc.new_page()
        page.insert_text((72, 72), 'This work is licensed under Creative Commons Attribution-NoDerivatives 4.0 International License.')
        raw = doc.tobytes()
        spec = dict(rl.RBO_PDFS[0], start_page=1)
        with self.assertRaises(ValueError):
            rl.convert_rbo_pdf(spec, raw)

    @unittest.skipUnless(__import__('importlib.util').util.find_spec('fitz'), 'pymupdf (fitz) not installed')
    def test_biblia_americana_requires_cc_by_sa_imprint(self):
        import fitz

        doc = fitz.open()
        page = doc.new_page()
        page.insert_text((72, 72), 'All rights reserved. No open access license.')
        raw = doc.tobytes()
        with self.assertRaises(ValueError):
            rl.convert_biblia_americana(rl.BIBLIA_AMERICANA[0], raw)

    def test_eebo_conversion_normalizes_long_s_and_hyphens(self):
        sample = '''<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0">
  <text><body>
    <div type="chapter">
      <head>CHAP. I. Of Faith.</head>
      <p>THis is the <hi>fir&#x017F;t</hi> \u017fentence with an end-of-line hy<g ref="char:EOLhyphen"/>phen and vvord.</p>
    </div>
  </body></text>
</TEI>'''.encode('utf-8')
        tei, stats = rl.convert_eebo_xml('A99999', 'Sample', 'Author', 'London, 1650', sample)
        text = tei.decode('utf-8')
        self.assertIn('This is the <hi rend="italic">first</hi> sentence', text)
        self.assertIn('hyphen', text)
        self.assertIn('word', text)
        self.assertEqual(stats['sections'], 1)
        self.assertEqual(stats['paragraphs'], 1)

    def test_missing_pin_yields_no_rows(self):
        with tempfile.TemporaryDirectory() as td:
            root = Path(td)
            (root / rl.REGISTRY.name).write_text(json.dumps({'schema': 1, 'works': []}), encoding='utf-8')
            self.assertEqual(list(rli.rows('reformed-library-a', root)), [])
            self.assertEqual(list(rli.rows('reformed-library-b', root)), [])

    def test_registry_if_present_has_strict_tiers(self):
        if not rl.REGISTRY.is_file():
            return
        reg = json.loads(rl.REGISTRY.read_text(encoding='utf-8'))
        a_works = [w for w in reg['works'] if w['tier'] == 'A']
        b_works = [w for w in reg['works'] if w['tier'] == 'B']
        self.assertEqual(len(a_works), 65)
        self.assertEqual(len(b_works), 7)
        for w in a_works:
            self.assertEqual(tier(w['licence']), 'A')
        for w in b_works:
            self.assertEqual(tier(w['licence']), 'B')
            self.assertFalse(w['commercial_training_candidate'])

    def test_wave2_tcp_cc0_gate_and_cross_wave_uniqueness(self):
        import reformed_library_wave2 as rl2

        with self.assertRaises(ValueError):
            rl2.verify_tcp_cc0('N00001', b'<TEI><availability>All rights reserved.</availability></TEI>')
        rl2.verify_tcp_cc0(
            'N00001',
            b'<TEI><availability>Creative Commons 0 1.0 Universal</availability></TEI>',
        )
        if not rl2.REGISTRY_WAVE2.is_file():
            return
        w1 = json.loads(rl.REGISTRY.read_text(encoding='utf-8'))['works']
        w2 = json.loads(rl2.REGISTRY_WAVE2.read_text(encoding='utf-8'))['works']
        self.assertEqual(len(w2), 119)
        for w in w2:
            self.assertEqual(w['tier'], 'A')
            self.assertEqual(tier(w['licence']), 'A')
        slugs1 = {w['slug'] for w in w1}
        slugs2 = {w['slug'] for w in w2}
        self.assertEqual(slugs1 & slugs2, set())
        paths1 = {rl.catalog_record(w)['variants']['path'] for w in w1}
        paths2 = {rl.catalog_record(w)['variants']['path'] for w in w2}
        self.assertEqual(paths1 & paths2, set())

        import reformed_library_wave3 as rl3

        if not rl3.REGISTRY_WAVE3.is_file():
            return
        w3 = json.loads(rl3.REGISTRY_WAVE3.read_text(encoding='utf-8'))['works']
        self.assertEqual(len(w3), 120)
        for w in w3:
            self.assertEqual(w['tier'], 'A')
            self.assertEqual(tier(w['licence']), 'A')
        slugs3 = {w['slug'] for w in w3}
        self.assertEqual((slugs1 | slugs2) & slugs3, set())
        paths3 = {rl.catalog_record(w)['variants']['path'] for w in w3}
        self.assertEqual((paths1 | paths2) & paths3, set())

        import reformed_library_wave4 as rl4

        if not rl4.REGISTRY_WAVE4.is_file():
            return
        w4 = json.loads(rl4.REGISTRY_WAVE4.read_text(encoding='utf-8'))['works']
        self.assertEqual(len(w4), 46)
        for w in w4:
            self.assertEqual(w['tier'], 'A')
            self.assertEqual(tier(w['licence']), 'A')
        slugs4 = {w['slug'] for w in w4}
        self.assertEqual((slugs1 | slugs2 | slugs3) & slugs4, set())
        paths4 = {rl.catalog_record(w)['variants']['path'] for w in w4}
        self.assertEqual((paths1 | paths2 | paths3) & paths4, set())


if __name__ == '__main__':
    unittest.main()
