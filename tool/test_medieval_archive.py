import hashlib
import json
import unittest

from verify_medieval_archive import checked_batch, match_inventory, verify


class Archive(unittest.TestCase):
    def test_inventory(self):
        digest = 'a' * 64
        row = dict(path='dir/00001.jpg', sha256=digest, bytes=42)
        item = dict(path=row['path'], size=42, lfs=dict(size=42, oid=digest))
        self.assertEqual(match_inventory([row], [item], {'00001.jpg': digest}), 42)
        for files in ([], [item, item], [dict(item, size=1)],
                      [dict(item, lfs=dict(size=42, oid='b' * 64))]):
            with self.assertRaises(ValueError):
                match_inventory([row], files, {})
        with self.assertRaises(ValueError):
            match_inventory([row], [item], {'00001.jpg': 'b' * 64})
        with self.assertRaises(ValueError):
            match_inventory([row, row], [item, item], {})
        with self.assertRaises(ValueError):
            verify({'revision': 'main'})

    def test_batch(self):
        w = dict(id='test', provider='mdz', manifest='manifest', image_rights='pd',
                 manifest_sha256='a' * 64, canvases=1, credit='library', status='cleared')
        row = dict(path='digitizations/mdz/test/00001.jpg', index=1, credit='library',
                   rights_uri='pd', rights_evidence='manifest')
        raw = json.dumps(dict(witness=w, images=[row])).encode()
        digest = hashlib.sha256(raw).hexdigest()
        self.assertEqual(checked_batch(w, digest, raw), [row])
        with self.assertRaises(ValueError):
            checked_batch(w, digest, raw + b' ')
        with self.assertRaises(ValueError):
            checked_batch(dict(w, image_rights='nc'), digest, raw)
        raw = json.dumps(dict(witness=w, images=[dict(row, rights_uri='nc')])).encode()
        with self.assertRaises(ValueError):
            checked_batch(w, hashlib.sha256(raw).hexdigest(), raw)
