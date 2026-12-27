import unittest
from mirror_tafsir import KEYS, center_rows, openiti_rows, measure


def sample(body):
    return ('######OpenITI#\n#META#Header#End#\n'+body).encode()


class TafsirTests(unittest.TestCase):
    def test_group_and_gap(self):
        rows, audit = openiti_rows(sample('### | [1 - سورة الفاتحة]\n### || [1.2-3] ms0004\n# بسم\n~~الله\n### || [1.5]\n# نعم'), True)
        self.assertEqual(rows, [('1.2-3', 'بسم الله'), ('1.5', 'نعم')])
        self.assertFalse(audit['omitted_headings'])
        result = measure(rows, True, set())
        self.assertEqual(result['verses'], 3)
        self.assertIn('1.4', result['missing'])

    def test_bad_heading_does_not_bleed(self):
        rows, audit = openiti_rows(sample('### || [2.1]\n# قراءة\n### || [1.9]\n# حذف'), True)
        self.assertEqual(rows, [('2.1', 'قراءة')])
        self.assertEqual(audit['omitted_headings'], ['[1.9]'])

    def test_duplicate_and_quote(self):
        known = set()
        rows = [('2.1','{كَلِمَةٌ} قَالَ ¬شرح¥'),('2.2','قال')]
        result = measure(rows, True, known)
        self.assertEqual(result['unique_prose_words'], 1)
        self.assertEqual(result['marked_prose_words'], 1)
        self.assertEqual(result['repeat_blocks'], 1)
        self.assertEqual(measure(rows, True, known)['shared_blocks'], 1)

    def test_center(self):
        entries = [(s,a,'قال<br>نعم') for s,a in KEYS]
        self.assertEqual(center_rows(entries)[-1], ('114.6','قال نعم'))
        with self.assertRaises(ValueError):
            center_rows(entries[:-1]+entries[:1])

    def test_unaligned(self):
        self.assertEqual(openiti_rows(sample('# أول\n# ثان'),False)[0], [('1','أول'),('2','ثان')])
        with self.assertRaises(ValueError):
            openiti_rows(b'bad',False)
