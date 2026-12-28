import hashlib
import json
from register_hafez_ocr import entries, with_entries
from publish_hafez_ocr import REGISTRY
import unittest
from publish_hafez_ocr import check_metadata, check_bytes


class HafisAudit(unittest.TestCase):
    def test_hash_and_rights_guards(self):
        raw = b'Historical OCR fixture.'
        row = dict(id='sample', volume=1, bytes=len(raw), sha1=hashlib.sha1(raw).hexdigest(), sha256=hashlib.sha256(raw).hexdigest())
        meta = {'metadata': {'identifier':'sample', 'date':'1891', 'volume':'1', 'possible-copyright-status':'NOT_IN_COPYRIGHT', 'contributor':'Robarts - University of Toronto'}, 'files':[{'name':'sample_djvu.txt','format':'DjVuTXT','size':str(len(raw)),'sha1':row['sha1']}]}
        check_metadata(row, meta)
        check_bytes(row, raw)
        with self.assertRaises(ValueError):
            check_bytes(row, raw + b'!')
        meta['metadata']['rights'] = 'non-commercial'
        with self.assertRaises(ValueError):
            check_metadata(row, meta)
        del meta['metadata']['rights']
        meta['files'][0]['private'] = True
        with self.assertRaises(ValueError):
            check_metadata(row, meta)

    def test_registration_is_pinned_and_idempotent(self):
        data = json.loads(REGISTRY.read_bytes())
        with self.assertRaises(ValueError):
            entries(data, 'main')
        new = entries(data, 'a' * 40)
        self.assertEqual(len(new), 2)
        self.assertTrue(all(w['form'] == 'raw-ocr' and w['revision'] == 'a' * 40 for w in new))
        original = json.dumps({'works': [{'id': 'existing'}]}, indent=2)
        updated = with_entries(original, new)
        self.assertEqual(len(json.loads(updated)['works']), 3)
        self.assertEqual(with_entries(updated, new), updated)
        with self.assertRaises(ValueError):
            with_entries(updated, entries(data, 'b' * 40))


if __name__ == '__main__':
    unittest.main()
