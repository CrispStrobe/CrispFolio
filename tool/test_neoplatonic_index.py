import json
from pathlib import Path
import tempfile
import unittest
from neoplatonic_index import DEST, HERE, PIN, REGISTRY, continuation_data, link_rows, rows, verify

class ReaderIndexTest(unittest.TestCase):
    def test_independent_print_annotations(self):
        self.assertEqual(DEST.with_name('creuzer_notes.g.dart').read_text(), continuation_data())

    def test_release_and_links(self):
        editions = list(rows())
        self.assertEqual(len(editions), 7)
        self.assertEqual(len(set(w[6] for w in editions)), 7)
        self.assertTrue(all(w[6].split('|')[1] == '6a0e6c7bdb36030f42cd098a82f91a151082cdf1' for w in editions))
        self.assertEqual(sum('cratylum' in w[6] for w in editions), 1)
        reg = json.loads(REGISTRY.read_bytes())
        alignment = json.loads((HERE/'vn_taylor_alignment.json').read_bytes())
        self.assertEqual(DEST.read_text(), link_rows(reg, alignment))
        alignment['pairs'][0]['left'] = ['5.1']
        with self.assertRaisesRegex(ValueError, 'abstained'):
            link_rows(reg, alignment)

    def test_no_pin_no_offer_and_reject_registry_revision_drift(self):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            self.assertEqual(list(rows(root)), [])
            (root/REGISTRY.name).write_bytes(REGISTRY.read_bytes())
            pin = json.loads(PIN.read_bytes())
            for key, value in [('hf_revision','main'),('registry_sha256','0'*64)]:
                (root/PIN.name).write_text(json.dumps({**pin,key:value}))
                with self.assertRaisesRegex(ValueError, 'pin mismatch'):
                    list(rows(root))

    def test_audit_and_catalogue_checks(self):
        raw = REGISTRY.read_bytes()
        with self.assertRaisesRegex(ValueError, 'audit'):
            verify(raw, lambda _: b'changed')
        with self.assertRaisesRegex(ValueError, 'duplicate'):
            verify(raw, lambda p: raw if p.startswith('audit/') else b'{"id":"a"}\n{"id":"a"}\n')
        with self.assertRaisesRegex(ValueError, 'parents'):
            verify(raw, lambda p: raw if p.startswith('audit/') else b'')
