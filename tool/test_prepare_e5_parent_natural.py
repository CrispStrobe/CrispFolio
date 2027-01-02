import unittest

from prepare_e5_parent_natural import PUNCT, project, split


class NaturalProjectionTest(unittest.TestCase):
    def test_existing_punctuation_only(self):
        chunks, mapping = split("alpha beta gamma . delta epsilon zeta")
        self.assertEqual(chunks, ["alpha beta gamma .", "delta epsilon zeta"])
        self.assertEqual(mapping, [0, 0, 0, 0, 1, 1, 1])
        self.assertEqual(len(split("speaker . short .")[0]), 1)

    def test_optional_comma_clause_split(self):
        text = "alpha beta gamma , delta epsilon zeta"
        self.assertEqual(len(split(text)[0]), 1)
        self.assertEqual(split(text, PUNCT | {","})[0],
                         ["alpha beta gamma ,", "delta epsilon zeta"])
        self.assertNotIn(",", PUNCT)

    def test_possible_only_is_unknown(self):
        a,b,sure,unknown,possible = project(dict(
            grc="alpha beta gamma . delta epsilon zeta",
            eng="one two three . four five six",
            alignment="0-0S 4-4P"))
        self.assertEqual(sure, {(0,0)})
        self.assertEqual(possible, {(1,1)})
        self.assertEqual(unknown, {(0,1),(1,0),(1,1)})

    def test_malformed_annotation_rejected(self):
        with self.assertRaises(ValueError):
            project(dict(grc="alpha", eng="one", alignment="not-an-edge"))


if __name__ == "__main__":
    unittest.main()
