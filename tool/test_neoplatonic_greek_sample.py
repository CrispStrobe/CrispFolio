import unittest
from verify_neoplatonic_greek_sample import tokens, edits, verify

class TestGreekSample(unittest.TestCase):
    def test_normalization(self):
        self.assertEqual(tokens('Λόγος, ΛΟΓΟΣ!'),['λογοσ','λογοσ'])
    def test_prefix_comparison(self):
        self.assertEqual(edits(['α','β'],['α','β','γ'],prefix=True),(0,2))
        self.assertEqual(edits(['α','β'],['α','β','γ']),(1,3))
    def test_changed_sources_refused(self):
        with self.assertRaisesRegex(ValueError,'digest mismatch'):
            verify(b'changed',b'changed')

if __name__=='__main__':unittest.main()
