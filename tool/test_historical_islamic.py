import hashlib
import unittest
from mirror_historical_islamic import verify, rows

class HistoricalTest(unittest.TestCase):
    def item(self, data, path):
        return dict(path=path, bytes=len(data), sha1=hashlib.sha1(data).hexdigest(),
                    sha256=hashlib.sha256(data).hexdigest())

    def test_exact_ocr(self):
        data = ("كتاب الفقه " * 300).encode()
        record = self.item(data,"ar-ocr.txt")
        verify(record,data)
        with self.assertRaises(ValueError):
            verify(record,data[:-1]+b"!")
    def test_pdf_signature(self):
        raw=b"%PDF-1.4\n%%EOF"
        verify(self.item(raw,"ar-facsimile.pdf"),raw)
        with self.assertRaises(ValueError):
            verify(self.item(b"html","ar-facsimile.pdf"),b"html")
    def test_rows(self):
        self.assertEqual(rows({"texts":[1],"documents":[2]}),[1,2])

if __name__=="__main__":
    unittest.main()
