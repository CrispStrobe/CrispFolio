import unittest

import numpy as np

from align_chapter_openings import align, ordered_pairs, section_vectors


class ChapterAlignmentTest(unittest.TestCase):
    def test_picks_monotonic_alignment_with_insertions_and_omissions(self):
        scores = np.full((4, 4), -0.8)
        scores[0, 0] = scores[2, 1] = scores[3, 3] = 0.5
        self.assertEqual(ordered_pairs(scores), [(0, 0), (2, 1), (3, 3)])
        self.assertEqual(ordered_pairs(np.full((3, 4), -0.2)), [])

    def test_shifted_numbering_can_follow_similarity_without_anchors(self):
        rows = lambda numbers: [{"ref": f"1.{n}", "n": n} for n in numbers]
        concepts = np.eye(4)
        src = rows([30, 31, 32, 33]), concepts
        tgt = rows([31, 32, 33, 34]), concepts
        result = align(src, tgt, threshold=0.025, ordinal_band=2, numbering=True)
        self.assertEqual(
            [(r["source"], r["target"]) for r in result["pairs"]],
            [(f"1.{n}", f"1.{n + 1}") for n in range(30, 34)],
        )
        result = align(
            src,
            (rows([31, 32, 34]), concepts[[0, 1, 3]]),
            threshold=0.025,
            ordinal_band=2,
            numbering=True,
        )
        self.assertEqual(result["unmatched_source"], ["1.32"])
        self.assertEqual(result["unmatched_target"], [])

    def test_rejects_mismatched_metadata_length(self):
        with self.assertRaisesRegex(ValueError, "2 of 1 vectors"):
            section_vectors({"la": {"1": [{"ref": "1.1"}, {"ref": "1.2"}]}}, np.eye(1))

    def test_rejects_duplicate_edition_local_keys(self):
        with self.assertRaisesRegex(ValueError, "non-unique"):
            section_vectors({"la": {"1": [{"ref": "1.1"}, {"ref": "1.1"}]}}, np.eye(2))


if __name__ == "__main__":
    unittest.main()
