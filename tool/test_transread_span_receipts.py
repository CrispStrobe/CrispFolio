"""Published aggregate receipts, not source text or individual alignments."""
import hashlib
import json
from pathlib import Path
import unittest
from prepare_transread_span_gold import PANELS, REVISION

ROOT = Path(__file__).parent.parent
BENCH = ROOT / 'docs/benchmarks'


def digest(raw):
    return hashlib.sha256(raw).hexdigest()


class TransReadReceiptTest(unittest.TestCase):
    def test_exact_frozen_receipts_and_policy(self):
        provenance = json.loads((BENCH/'transread-span-provenance.json').read_text())
        self.assertEqual(provenance['sourceRevision'], REVISION)
        self.assertEqual(provenance['annotationLicence'], 'CC BY-SA 4.0')
        policy = digest((ROOT/'tool/span_prediction_policy.json').read_bytes())
        self.assertEqual(provenance['policySha256'], policy)
        self.assertEqual(set(provenance['panels']), {'development', 'qualification'})
        receipts = {}
        for split, panel in provenance['panels'].items():
            spec = PANELS[split]
            self.assertEqual(panel['work'], spec['work'])
            self.assertEqual(panel['translator'], spec['translator'])
            self.assertEqual(panel['annotationRevision'], f'{REVISION}:{spec["files"][2][1]}')
            self.assertEqual(panel['sourceUnits'], spec['limit'])
            self.assertEqual(panel['targetUnits'], spec['limit'])
            raw = (BENCH/f'transread-span-{split}.json').read_bytes()
            self.assertEqual(panel['receipt'], {'bytes': len(raw), 'sha256': digest(raw)})
            receipt = receipts[split] = json.loads(raw)
            self.assertEqual(receipt['policySha256'], policy)
            self.assertEqual(receipt['split'], split)
            self.assertEqual(receipt['goldSha256'], panel['gold']['sha256'])
            self.assertEqual(receipt['predictionSha256'], panel['prediction']['sha256'])
            metrics = receipt['metrics']
            self.assertEqual(metrics['acceptedEdges'], metrics['judgedEdges'] + metrics['unjudgedEdges'])
            self.assertEqual(metrics['judgedEdges'], metrics['sureHits'] + metrics['possibleOnlyHits'] + metrics['falseEdges'])
            self.assertLessEqual(metrics['absentEdges'], metrics['falseEdges'])
            for side in ('source', 'target'):
                self.assertEqual(sum(v['units'] for v in metrics['units'][side].values()), spec['limit'])
        q = receipts['qualification']
        self.assertEqual(q['developmentGoldSha256'], receipts['development']['goldSha256'])
        self.assertEqual(q['developmentPredictionSha256'], receipts['development']['predictionSha256'])
        self.assertEqual(q['developmentReceiptSha256'], provenance['panels']['development']['receipt']['sha256'])

    def test_human_nulls_and_uncertain_groups_preserved(self):
        expected = {'development': (18, 15, 4, 1, 0, 1), 'qualification': (52, 15, 1, 0, 0, 1)}
        for split, counts in expected.items():
            m = json.loads((BENCH/f'transread-span-{split}.json').read_text())['metrics']
            self.assertEqual((m['sureEdges'], m['possibleOnlyEdges'],
                m['units']['source']['absent']['units'], m['units']['target']['absent']['units'],
                m['units']['source']['unknown']['units'], m['units']['target']['unknown']['units']), counts)
