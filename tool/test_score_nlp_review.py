import unittest

from score_nlp_review import compare, native_spans


class ReviewTests(unittest.TestCase):
    def setUp(self):
        self.text = 'زَيْدٌ.'
        self.size = len(self.text[:-1].encode())
        self.rows = {'sample': dict(text=self.text, genre='example')}
        self.sheet = {'sample': dict(text=self.text, tokens=[[self.text[:-1], 'PROPN'], ['.', 'PUNCT']])}

    def test_alignment(self):
        doc = dict(text=self.text, tokens=[
            dict(text=self.text[:-1], start=0, end=self.size, pos='NOUN'),
            dict(text='.', start=self.size, end=self.size + 1, pos='PUNCT')])
        report = compare(self.rows, self.sheet, lambda _: doc)
        self.assertEqual(report['total']['span_pos_f1'], 0.5)
        self.assertEqual(report['genres']['example']['span_f1'], 1.0)
        doc['tokens'][0]['end'] -= 1
        with self.assertRaises(ValueError):
            native_spans(self.text, doc)

    def test_missing_prediction_counts(self):
        doc = dict(text=self.text, tokens=[dict(text='.', start=self.size, end=self.size+1, pos='PUNCT')])
        self.assertEqual(compare(self.rows, self.sheet, lambda _: doc)['total']['span_f1'], 2/3)
        with self.assertRaises(ValueError):
            compare(self.rows, {}, lambda _: doc)
        self.sheet['sample']['tokens'].pop()
        with self.assertRaises(ValueError):
            compare(self.rows, self.sheet, lambda _: doc)
