import unittest

from align_copies import reordered_candidates
from consensus import line_consensus


class LineConsensusTest(unittest.TestCase):
    def test_correlated_outputs_cast_one_family_vote(self):
        copies = {'a': 'vinoꝝ', 'b': 'vivoꝝ', 'c': 'vivoꝝ', 'd': 'vivoꝝ'}
        result = line_consensus('a', {key: {'text': value} for key, value in copies.items()},
                                {'a': 'provider', 'b': 'kraken', 'c': 'kraken', 'd': 'kraken'})
        self.assertEqual('vinoꝝ', result['candidate'])
        self.assertEqual('needs-review', result['decisions'][0]['status'])

    def test_two_independent_agreeing_families_propose_a_change(self):
        copies = {'a': 'vivoꝝ', 'b': 'vinoꝝ', 'c': 'vinoꝝ'}
        result = line_consensus('a', {key: {'text': value} for key, value in copies.items()},
                                {'a': 'provider', 'b': 'kraken', 'c': 'historical'})
        self.assertEqual('vinoꝝ', result['candidate'])
        self.assertEqual({
            'glyph_range': [2, 3], 'base': 'v', 'status': 'proposed-change',
            'readings': [{'text': 'n', 'copies': ['b', 'c'],
                          'recognizer_families': ['historical', 'kraken']},
                         {'text': 'v', 'copies': ['a'], 'recognizer_families': ['provider']}],
            'unresolved_copies': [],
        }, result['decisions'][0])

    def test_combining_marks_stay_with_their_glyph(self):
        result = line_consensus('a', {'a': {'text': 'numerū'}, 'b': {'text': 'numerũ'}},
                                {'a': 'first', 'b': 'second'})
        self.assertEqual('numerū', result['candidate'])
        self.assertEqual([5, 6], result['decisions'][0]['glyph_range'])

    def test_edited_range_that_overlaps_another_requires_review(self):
        copies = {'a': 'numerum', 'b': 'numum', 'c': 'numum', 'd': 'numarum'}
        result = line_consensus('a', {key: {'text': value} for key, value in copies.items()},
                                {'a': 'first', 'b': 'second', 'c': 'third', 'd': 'fourth'})
        self.assertEqual('numerum', result['candidate'])
        self.assertTrue(all(d['status'] == 'needs-review' for d in result['decisions']))

    def test_reviewed_page_is_reserved_during_reordered_matching(self):
        body = {'abcde', 'bcdef'}
        base = {21: (set(), {}), 22: (body, {}), 23: ({'xyzxy'}, {})}
        witness = {27: (body, {}), 28: ({'xyzxy'}, {})}
        result = reordered_candidates(base, witness, 0.48, 0.08, {21: (27, 'XIr')})
        self.assertEqual({'scan': 27, 'status': 'reviewed', 'printed_folio': 'XIr'}, result[21])
        self.assertIsNone(result[22]['scan'])
        self.assertEqual(28, result[23]['scan'])


if __name__ == '__main__':
    unittest.main()
