import unittest
from prepare_dense_identity import sample, STRATA, BLOCK, WIDTH, STRIDE, WINDOWS, PANELS
from prepare_multiscale_identity import PANELS as PREVIOUS
from prepare_excerpt_comparability import ARABIC_WORKS

class DenseSamplingTest(unittest.TestCase):
    def test_strata_complete_overlap_and_disjoint(self):
        words=[str(i) for i in range(STRATA*BLOCK+37)]
        groups=sample(words)
        self.assertEqual(len(groups),STRATA)
        seen=set()
        for g in groups:
            self.assertEqual(len(g),WINDOWS)
            windows=[w.split() for w in g]
            self.assertTrue(all(len(w)==WIDTH for w in windows))
            self.assertEqual(windows[0][STRIDE:],windows[1][:-STRIDE])
            self.assertEqual(windows[1][STRIDE:],windows[2][:-STRIDE])
            union=set(x for w in windows for x in w)
            self.assertEqual(len(union),BLOCK)
            self.assertFalse(union&seen)
            seen.update(union)
        self.assertEqual(len(seen),STRATA*BLOCK)
        with self.assertRaises(ValueError):sample(words[:STRATA*BLOCK-1])

    def test_reclassified_development_and_disjoint_qualification(self):
        self.assertEqual(PANELS["development"],PREVIOUS["qualification"])
        self.assertFalse(set(PANELS["qualification"])&
                         (set(PREVIOUS["development"])|set(PREVIOUS["qualification"])|set(ARABIC_WORKS)))

if __name__=="__main__":unittest.main()
