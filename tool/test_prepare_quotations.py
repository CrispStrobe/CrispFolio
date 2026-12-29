import unittest

from prepare_quotations import index_lines, matches


class QuotationTests(unittest.TestCase):
    def setUp(self):
        self.text = 'ἕν δύο τρία τέσσαρα πέντε'
        self.row = dict(text=self.text, scheme='DDSSD')
        self.index = index_lines([('a', self.row)])

    def find(self, text):
        return list(matches(self.index, 'work', dict(ref='1a', text=text)))

    def test_accents_and_neighbours(self):
        row, = self.find('πρὸ ἕν δύο τρία, τέσσαρα πεντε μετά')
        self.assertEqual(row['ref'], 'work.1a.0.1-6')
        self.assertTrue(row['text'].endswith('πεντε'))
        self.assertEqual(len(row['shifts']), 2)
        self.assertEqual(self.find(self.text)[0]['shifts'], [])

    def test_no_splicing(self):
        for gap in ['ΣΩ.', '…', 'abc', '2', '[---]']:
            self.assertEqual(self.find(self.text.replace('τρία', gap + ' τρία')), [])

    def test_repeated_lines_require_consistent_annotations(self):
        self.index = index_lines([('a', self.row), ('b', self.row)])
        self.assertEqual(self.find(self.text)[0]['sources'], ['a', 'b'])
        self.index = index_lines([('a', self.row), ('b', dict(self.row, scheme='DDDDD'))])
        self.assertFalse(self.find(self.text))
