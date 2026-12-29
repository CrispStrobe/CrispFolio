import copy
import json
from pathlib import Path
import unittest
from span_prediction_input import manifest, segmentation_digest, verify_gold
from test_semantic_span_gold_eval import gold


def data():
    g = gold()
    result = {'schema': 'span-input-v1'}
    for side in ('source', 'target'):
        result[side] = {k: v for k, v in g[side].items() if k not in ('units', 'segmentationSha256')}
        result[side]['units'] = [{'id': u['id'], 'text': f'Witness {u["id"]}'} for u in g[side]['units']]
    return result


def raw(value):
    return json.dumps(value, ensure_ascii=False).encode()


class SpanPredictionInputTest(unittest.TestCase):
    def test_exact_unicode_and_length_framing(self):
        units = [{'id': 'α', 'text': 'a\nβ\x00'}, {'id': 'ب', 'text': '𐀀  '}]
        self.assertEqual(segmentation_digest(units), 'dd1ce605fd23e9e6530df9284f29331895987e03fb364d81225563c5ea36d725')
        self.assertNotEqual(segmentation_digest(units), segmentation_digest(units[::-1]))
        self.assertNotEqual(segmentation_digest([{'id': 'ab', 'text': 'c'}]), segmentation_digest([{'id': 'a', 'text': 'bc'}]))
        with self.assertRaises(UnicodeEncodeError):
            segmentation_digest([{'id': 'a', 'text': '\ud800'}])

    def test_label_free_and_exact_input(self):
        d = data()
        first = manifest(raw(d))
        changed = copy.deepcopy(d)
        changed['source']['units'][0]['text'] += ' '
        second = manifest(raw(changed))
        self.assertNotEqual(first['source']['segmentationSha256'], second['source']['segmentationSha256'])
        self.assertNotEqual(first['inputSha256'], second['inputSha256'])
        self.assertEqual(first['target'], second['target'])
        self.assertNotIn('Witness', json.dumps(first))
        for modify in (lambda d: d.update(sure=[]), lambda d: d['source']['units'][0].update(status='absent'),
                       lambda d: d['source']['units'].append(d['source']['units'][0]),
                       lambda d: d['target'].update(licence='')):
            broken = copy.deepcopy(d)
            modify(broken)
            with self.assertRaises(ValueError):
                manifest(raw(broken))

    def test_gold_identity_and_order(self):
        identity = manifest(raw(data()))
        g = gold()
        for side in ('source', 'target'):
            g[side]['segmentationSha256'] = identity[side]['segmentationSha256']
        verify_gold(identity, g)
        for modify in (lambda x: x['source']['units'].reverse(),
                       lambda x: x['source'].update(revision='other'),
                       lambda x: x['target'].update(segmentationSha256='0'*64)):
            broken = copy.deepcopy(g)
            modify(broken)
            with self.assertRaises(ValueError):
                verify_gold(identity, broken)

    def test_policy_matches_prior_fixed_diagnostic(self):
        tool = Path(__file__).parent
        policy = json.loads((tool/'span_prediction_policy.json').read_text())
        previous = json.loads((tool.parent/'docs/benchmarks/gap-window-support-caesar-development.json').read_text())
        self.assertEqual(previous['selected'], {'cosine': policy['absoluteCosine'], 'coverage': policy['coverage'],
                         'margin': policy['forcedOmissionMargin'], 'contrast': policy['outsideContrast']})
        self.assertEqual(previous['modelSha256'], policy['modelSha256'])
