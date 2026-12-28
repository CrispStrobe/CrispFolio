import unittest

from score_ocr_review import score_review


class ScoreReviewTest(unittest.TestCase):
    def setUp(self):
        self.refs = {'1': 'ſein.\nJa!', '2': 'Ende'}
        self.source = {'pages': [
            dict(image='1.png', sha256='a', ocr=dict(lines=[dict(text='ſein,'), dict(text='Ja!')])),
            dict(image='2.png', sha256='b', lines=[dict(text='Ende?')]),
        ]}
        self.rows = [dict(line=1, original='ſein,', punctuation='ſein.'),
                     dict(line=2, original='Ja!', punctuation='Ja')]
        self.review = {'pages': [
            dict(image='2.png', sha256='b', aligned=False),
            dict(image='1.png', sha256='a', aligned=True, lines=self.rows),
        ]}

    def test_isolated_changes_and_full_panel(self):
        result = score_review(self.refs, self.source, self.review)
        self.assertEqual(result['outcomes'], dict(better=1, equal=0, worse=1))
        self.assertEqual(result['unaligned'], ['2'])
        self.assertEqual(result['runs']['proposed']['total']['edits'], 2)
        self.assertEqual(result['runs']['primary']['total']['edits'], 2)

    def test_reject_stale_or_non_punctuation_change(self):
        for key, value in [('original', 'other'), ('line', 9), ('punctuation', 'sein.')]:
            with self.subTest(key=key), self.assertRaises(ValueError):
                row = self.rows[0].copy()
                self.rows[0][key] = value
                try:
                    score_review(self.refs, self.source, self.review)
                finally:
                    self.rows[0] = row
        self.review['pages'][0]['sha256'] = 'another'
        with self.assertRaises(ValueError):
            score_review(self.refs, self.source, self.review)
