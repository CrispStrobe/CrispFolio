import hashlib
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


if __name__ == '__main__':
    unittest.main()
