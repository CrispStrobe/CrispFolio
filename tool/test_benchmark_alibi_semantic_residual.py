"""Tiny offline guards; neither source downloads nor ONNX inference in CI."""
import hashlib
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import numpy as np

from benchmark_alibi_semantic_residual import (
    GRID, make_panel, outcome, proposal_features, proposed, rows, strict,
)
from benchmark_alibi_natural_leaves import load_leaves
from benchmark_alibi_chunk_challenge import perturb


class AlibiResidualTest(unittest.TestCase):
    def test_row_ids_are_checked(self):
        self.assertEqual(rows(b'0\ta b\n1\tc\n'), [['a','b'],['c']])
        with self.assertRaises(ValueError):
            rows(b'0\ta\n0\tb\n')

    def test_partial_or_unlinked_short_blocks_not_promoted(self):
        # Independent cuts of eight words. First block has an edge into each
        # target block, second source block has no word link at all.
        docs = ([list('abcdefghij')], [list('klmnopqrst')])
        panel = make_panel(docs,[{(0,0):'-',(1,8):'p'}],'short')
        self.assertEqual(panel['gold'], set())
        self.assertEqual(outcome(panel,0,0,'w',0,'w','short'),'unknown')
        self.assertEqual(outcome(panel,0,1,'w',0,'w','short'),'unknown')
        self.assertEqual(outcome(panel,0,0,'other',0,'w','short'),'wrong')
        panel = make_panel(docs,[{(0,0):'-',(8,8):'p'}],'short')
        self.assertEqual(panel['gold'], {(0,0)})
        self.assertEqual(outcome(panel,0,0,'w',0,'w','short'),'correct')
        self.assertEqual(outcome(panel,0,1,'w',0,'w','short'),'wrong')

    def test_strict_mutual_nearest_and_ties(self):
        self.assertEqual(strict(np.array([[.9,.8],[.8,.9]]),.76,.01),{(0,0),(1,1)})
        self.assertEqual(strict(np.array([[.9,.9],[.8,.8]]),.76,.01),set())

    def test_local_geometry_preserves_base_and_vetoes_without_reranking(self):
        score=np.array([[.99,.50,.40],[.70,.90,.70],[.40,.50,.99]])
        base={(0,0),(2,2)};policy=(4,.15,.84,.02,.015)
        self.assertIn(policy,GRID)
        f=proposal_features(score,[(0,3)],base)
        self.assertEqual(proposed(f,base,(set(),set()),policy),{(1,1)})
        self.assertEqual(proposed(f,base,({1},set()),policy),set())
        self.assertEqual(proposed(f,base,(set(),set()),None),set())
        self.assertFalse(proposal_features(score,[(0,2),(2,3)],base))
        # If both candidate parents propose the same source, abstain.
        f2=f+[(1,4,2,0.,.9,0.,.10)]
        self.assertEqual(proposed(f2,base,(set(),set()),policy),set())

    def test_leaf_order_is_independent_on_both_sides(self):
        raw=b'''<trAnnot xmlns="http://transread.limsi.fr"><linkList level="chunk">
        <linkGroup id="1"><link id="1.0_0-2_0-2" certainty="1" parentID="ROOT">
        <docSpan beginPos="doc_fr a" endPos="doc_fr b">foo bar baz</docSpan>
        <docSpan beginPos="doc_en c" endPos="doc_en d">one two three</docSpan></link>
        <link id="1.1_0-0_2-2" certainty="1" parentID="1.0_0-2_0-2">
        <docSpan beginPos="doc_fr a" endPos="doc_fr b">foo</docSpan>
        <docSpan beginPos="doc_en c" endPos="doc_en d">three</docSpan></link>
        <link id="1.1_1-2_0-1" certainty="1" parentID="1.0_0-2_0-2">
        <docSpan beginPos="doc_fr a" endPos="doc_fr b">bar baz</docSpan>
        <docSpan beginPos="doc_en c" endPos="doc_en d">one two</docSpan></link></linkGroup>
        </linkList></trAnnot>'''
        with tempfile.TemporaryDirectory() as d:
            path=Path(d)/'dat';path.mkdir();(path/'test.xml').write_bytes(raw)
            with patch.dict('benchmark_alibi_natural_leaves.XML',{'test':('test.xml',hashlib.sha256(raw).hexdigest())}):
                chunks,audit,_=load_leaves(Path(d),'test')
        self.assertEqual(audit['leafPairs'],2)
        self.assertEqual(audit['multiTokenLeafPairs'],1)
        self.assertEqual([x[2] for x in chunks[1][0]],list(reversed([x[2] for x in chunks[1][1]])))

    def test_perturbations_preserve_original_ids(self):
        a,b=perturb(15,'sparse_omissions')
        self.assertEqual(set(a)-set(b),{3,10})
        a,b=perturb(15,'adjacent_swaps')
        self.assertEqual(set(a),set(b))
        self.assertEqual(b[4:6],[5,4])
        a,b=perturb(15,'same_work_absent')
        self.assertFalse(set(a)&set(b))

    def test_receipt_is_bound_to_frozen_development(self):
        root=Path(__file__).resolve().parents[1]/'docs'/'benchmarks'
        for name in ('alibi-semantic','alibi-natural-leaves'):
            raw=(root/f'{name}-development.json').read_bytes()
            dev=json.loads(raw); q=json.loads((root/f'{name}-qualification.json').read_bytes())
            self.assertEqual(q['frozenSha256'],hashlib.sha256(raw).hexdigest())
            self.assertEqual(dev['stage'],'development')
            self.assertEqual(q['stage'],'qualification')
        d=json.loads((root/'alibi-semantic-qualification.json').read_bytes())
        t=d['results']['chunk']['report']['totals']
        self.assertEqual((t['baselineCorrect'],t['newCorrect'],t['uniqueCorrect']),(1444,101,31))
        self.assertTrue(t['safe'])
        self.assertEqual((t['newWrong'],t['newUnknown'],t['lostCorrect']),(0,0,0))
        self.assertIsNone(d['results']['short']['selected'])
        q=json.loads((root/'alibi-natural-leaves-qualification.json').read_bytes())
        t=q['report']['totals']
        self.assertEqual((t['newCorrect'],t['newWrong']),(663,6))
        self.assertFalse(t['safe'])
        self.assertFalse(q['readerPromotion'])
        self.assertEqual(sum(not c[-1] for c in q['report']['changes']),6)
        q=json.loads((root/'alibi-semantic-challenge.json').read_bytes())
        self.assertEqual(q['frozenSha256'],hashlib.sha256((root/'alibi-semantic-development.json').read_bytes()).hexdigest())
        t=q['report']['totals']
        self.assertEqual((t['baselineCorrect'],t['newCorrect'],t['baselineWrong'],t['newWrong']),(4046,194,16,0))
        self.assertTrue(t['safe'])
        self.assertEqual(q['report']['perScenario']['same_work_absent']['newCorrect'],0)


if __name__=='__main__':unittest.main()
