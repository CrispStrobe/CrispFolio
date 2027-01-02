"""Independent registry checks for the third scholarly e-text acquisition."""
import json
from pathlib import Path
import unittest
from collections import Counter

HERE=Path(__file__).parent

class AcquisitionReview(unittest.TestCase):
    def test_additional_cme_edition_grants_and_boundaries(self):
        review=json.loads((HERE/'scholarly_etext_cme-extra_audit.json').read_text())
        entries=review['editions']
        held=review['held']
        old=[e for name in ('scholarly_etext_audit.json','scholarly_etext_wave2_audit.json','scholarly_etext_wave3_audit.json')
             for e in json.loads((HERE/name).read_text())['editions']]
        self.assertEqual(len(entries),40)
        self.assertEqual(len(held),15)
        self.assertEqual(len({x['id'] for x in entries+held}),55)
        self.assertFalse({x['id'] for x in entries}&{x['id'] for x in old})
        self.assertFalse({x['path'] for x in entries}&{x['path'] for x in old})
        self.assertEqual(len({x['path'] for x in entries}),40)
        self.assertEqual(sum(x['body_units'] for x in entries),3088642)
        for e in entries:
            with self.subTest(id=e['id']):
                self.assertEqual(e['decision'],'publish-tier-a')
                self.assertEqual(e['language'],'enm')
                self.assertEqual(e['licence'],'LicenseRef-Public-Domain')
                self.assertIn('public domain, free of known restrictions',e['publication_statement'])
                self.assertIn('copy, modify, distribute and perform the work, even for commercial purposes',e['publication_statement'])
                self.assertEqual(e['rights_evidence'],e['url'])
                self.assertEqual(e['indices'],sorted(set(e['indices'])))
                self.assertTrue(e['indices'] and e['indices'][0]>=0)
                self.assertTrue(e['base_edition'] and e['catalogue_citation'])
                for field in ('source_sha256','sha256','uncompressed_sha256'):
                    self.assertRegex(e[field],r'^[0-9a-f]{64}$')
        self.assertEqual({e['id'] for e in held if e['source_sha256'] is None},{'cme-vicesv1'})
        overlap=[e for e in held if e.get('concurrent_audit')]
        self.assertEqual(len(overlap),8)
        self.assertTrue(all(e['same_source_sha256'] for e in overlap))

    def test_remaining_textor_review_prefers_verified_direct_originals(self):
        review=json.loads((HERE/'medieval_textor_queue243_screen.json').read_text())
        direct=json.loads((HERE/'medieval_digiliblt_round1_published.json').read_text())
        old={e['reader_id']:e for e in direct['files']}
        self.assertEqual(review['direct_revision'],direct['revision'])
        entries=review['editions']
        self.assertEqual(len(entries),243)
        self.assertEqual(len({e['id'] for e in entries}),243)
        self.assertEqual(Counter(e['decision'] for e in entries),review['summary'])
        self.assertFalse(any(e['decision'].startswith('publish') for e in entries))
        compared=[]
        for e in entries:
            self.assertRegex(e['source_sha256'],r'^[0-9a-f]{64}$')
            if e['decision']=='prefer-direct-digiliblt':
                reader,=e['already_pinned_direct_reader_ids']
                self.assertEqual(e['direct_digiliblt_handles'],[old[reader]['handle'].upper()])
                c=e['direct_reading_comparison']
                self.assertEqual(c['ref_path'],old[reader]['path'])
                self.assertEqual(c['ref_sha256'],old[reader]['sha256'])
                self.assertNotIn('error',c)
                compared.append(c)
        self.assertEqual(len(compared),89)
        self.assertEqual(sum(c['ref_agreement']==c['textor_agreement']==1 for c in compared),85)
        self.assertEqual(sum(min(c['ref_agreement'],c['textor_agreement'])>=.997 for c in compared),88)
