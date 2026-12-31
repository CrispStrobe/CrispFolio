import unittest
import gzip
from acquire_dieterici_arabic import pages_from

class DietericiArabicTest(unittest.TestCase):
    def test_hocr_page_lines_and_confidence(self):
        words = '<span class="ocrx_word" title="bbox 0 0 1 1; x_wconf 95">العقل</span> <span class="ocrx_word" title="x_wconf 80">والعلم</span>'
        line = '<span class="ocr_line">' + words + '</span>'
        page = '<div class="ocr_page">' + line*10 + '</div>'
        data = ('<html><body>' + page + '<div class="ocr_page"></div></body></html>').encode()
        pages = pages_from(gzip.compress(data), 'x_hocr.html.gz')
        self.assertEqual(len(pages), 2)
        self.assertEqual(pages[0]['text'].splitlines()[0], 'العقل والعلم')
        self.assertEqual(pages[0]['status'], 'candidate')
        self.assertEqual(pages[1]['status'], 'review')
        self.assertGreater(pages[0]['confidence'], 80)

    def test_djvu_markup_and_arabic_script(self):
        raw = ('<root><OBJECT><LINE>' + '<WORD>كتاب</WORD>'*20 + '</LINE></OBJECT></root>').encode()
        [page] = pages_from(raw, 'x_djvu.xml')
        self.assertEqual(page['status'], 'candidate')
        self.assertEqual(page['text'].split()[0], 'كتاب')

if __name__ == '__main__':
    unittest.main()
