import unittest

from alcorpus_alignment_eval import score


class AlignmentScoreTest(unittest.TestCase):
    def test_vote_by_token_weight_and_abstain_on_ties_and_gaps(self):
        def match(i, j, weight):
            return dict(source=[0, weight, i, i], target=[0, 1, j, j], kind="candidate")

        data = dict(source=dict(refs=["a", "b", "c", "d"]),
                    target=dict(refs=["x", "y"]),
                    rows=[match(0, 0, 3), match(0, 1, 2), match(1, 0, 1), match(1, 1, 1),
                          dict(kind="gap", source=[0, 1, 2, 2]), match(3, 0, 2),
                          dict(kind="candidate", source=[0, 5, 2, 2], target=[0, 5, 0, 1])])
        self.assertEqual(score(data, {"a": "x", "b": "y", "c": "x", "d": "y"}),
                         dict(correct=1, total=4, abstained=2))


class LookupTest(unittest.TestCase):
    def test_relocation_and_reverse_lookup(self):
        from parallel_lookup import lookup
        data = dict(trust="unverified", sourceSha256="a", targetSha256="b",
                    source=dict(refs=["first", "second"]), target=dict(refs=["one", "two"]),
                    rows=[dict(kind="division", source=[0, 20, 0, 0],
                               target=[20, 40, 1, 1], landmarks=[[5, 30]]),
                          dict(kind="gap", target=[0, 20, 0, 0])])
        self.assertEqual(lookup(data, 5)["token"], 30)
        self.assertEqual(lookup(data, 5)["linearToken"], 25)
        self.assertEqual(lookup(data, 30, True)["token"], 5)
        self.assertEqual(lookup(data, 28, True)["token"], 4)
        self.assertNotIn("token", lookup(data, 19, True))
        with self.assertRaises(ValueError):
            lookup(data, 20)
