from collections import Counter
import unittest

from study19_cqp_windows import context_counts, df_policy, expected_windows, near_scores, normalize


class WindowReferenceTest(unittest.TestCase):
    def test_exact_context_and_multiplicity(self):
        forms = ["a", "b", "c", "d", "e", "f"]
        spans = Counter({("one", 1, 2): 2, ("two", 3, 4): 1})
        expected = expected_windows(spans, forms, [0, 0, 0, 1, 1, 1], 2)
        self.assertEqual(expected, Counter({
            ("one", 1, 2, ("a",), ("b",), ("c",)): 2,
            ("two", 3, 4, (), ("d",), ("e", "f")): 1,
        }))

    def test_overlap_node_types_and_sentence_boundaries(self):
        words = ["x", "q", "x", "y", "q", "x", "z"]
        spans = Counter({("one", 1, 2): 1, ("one", 4, 5): 1})
        self.assertEqual(context_counts(spans, words, [0, 0, 0, 0, 0, 0, 1], 4),
                         Counter({"x": 3, "y": 1}))
        self.assertEqual(context_counts(Counter({("one", 1, 2): 1}), ["q", "q", "x"],
                                        [0, 0, 0], 1), Counter({"x": 1}))

    def test_reject_cross_boundary(self):
        with self.assertRaises(ValueError):
            context_counts(Counter({("one", 0, 2): 1}), ["a", "b"], [0, 1], 2)

    def test_candidate_removal_does_not_change_score(self):
        here = Counter({"frequent": 10, "light": 10})
        whole = Counter({"frequent": 10, "light": 10, "rest": 1000})
        base = near_scores(here, whole, set())
        filtered = near_scores(here, whole, {"frequent"})
        self.assertEqual(set(base), {"frequent", "light"})
        self.assertEqual(filtered, {"light": base["light"]})
        self.assertEqual(near_scores(Counter(), whole, set()), {})

    def test_df_counts_sentences_not_token_repetitions(self):
        self.assertEqual(df_policy(["same", "same", "rare", "same"], [0, 0, 1, 2]),
                         ["rare", "same"])
        terms = ["edge"] + ["frequent"] * 9
        self.assertEqual(df_policy(terms, list(range(10))), ["frequent"])

    def test_declared_folding(self):
        self.assertEqual(normalize("Vēritās", "la"), "ueritas")
        self.assertEqual(normalize("ἄνθρωπος", "grc"), "ανθρωποσ")
        self.assertEqual(normalize("καί", "grc"), "και")


if __name__ == "__main__":
    unittest.main()
