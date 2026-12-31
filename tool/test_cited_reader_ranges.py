"""Regression controls for exact cited-range acquisition and reader mapping."""
import hashlib
import json
import os
from pathlib import Path
import unittest

from prepare_cited_reader_ranges import canonical, prepare, resolve_sections

ROOT = Path(__file__).resolve().parents[1]


class CitedReaderRangesTest(unittest.TestCase):
    def test_section_splits_and_order(self):
        target = ['I.1.1', 'I.1.2a', 'I.1.2b', 'I.1.3', 'I.1.4']
        links, rejected = resolve_sections(['I.1.1', 'I.1.3', 'I.1.4'], target)
        self.assertEqual(len(rejected), 0)
        self.assertEqual([(x['targetStartOrdinal'], x['targetEndExclusiveOrdinal'])
                          for x in links], [(1, 4), (4, 5)])
        for labels in [
            ['I.1.1', 'I.1.9', 'I.1.3'],
            ['I.1.1', 'I.1.1', 'I.1.3'],
            ['I.1.3', 'I.1.1'],
        ]:
            self.assertEqual(resolve_sections(labels, target)[0], [])
        self.assertEqual(resolve_sections(
            ['I.1.1', 'I.1.3'], ['I.1.1', 'I.1.2a', 'I.1.2a', 'I.1.3'])[0], [])

    def test_receipt_cross_checks(self):
        audit = json.loads((ROOT / 'docs/benchmarks/ari06-citation-corpus-audit.json').read_text())
        reader = json.loads((ROOT / 'docs/benchmarks/ari06-cited-reader-ranges.json').read_text())
        registry = json.loads((ROOT / 'tool/alcorpus_works.json').read_text())
        self.assertEqual(audit['sourceRegistrySha256'], hashlib.sha256(canonical(registry)).hexdigest())
        self.assertEqual(audit['inputManifestSha256'], reader['manifestSha256'])
        self.assertEqual(audit['editionControls'], {'positive': 9, 'rejectedWrong': 674})
        self.assertEqual(audit['verifiedWitnesses'], 209)
        self.assertEqual(audit['closedRanges'], reader['readerRanges'])
        self.assertEqual(audit['withheldIntervals'], 85)
        self.assertEqual(reader['inwardRoundedRanges'], 71)
        self.assertEqual(reader['withheldAtImport'], 0)
        self.assertEqual(reader['packCount'], len(reader['packs']))
        self.assertEqual(sum(p['readerRanges'] for p in reader['pairs']), 2503)
        self.assertEqual(sum(any(r[10:14]) for p in reader['pairs'] for r in p['ranges']), 71)

    @unittest.skipUnless(os.environ.get('ALCORPUS_CITED_SOURCE'), 'local pinned sources unavailable')
    def test_full_snapshot_replay(self):
        registry = json.loads((ROOT / 'tool/alcorpus_works.json').read_text())
        _, audit = prepare(Path(os.environ['ALCORPUS_CITED_SOURCE']), registry)
        self.assertEqual(audit, json.loads((ROOT / 'docs/benchmarks/ari06-citation-corpus-audit.json').read_text()))
