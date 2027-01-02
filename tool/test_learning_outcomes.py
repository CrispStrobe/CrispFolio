import unittest
from learning_outcomes import SKILLS, summarize


def snapshot(correct, attempts):
    skills = {k: dict(delayed_correct=0, delayed_attempts=0) for k in SKILLS}
    skills["recognition"] = dict(delayed_correct=correct, delayed_attempts=attempts)
    return dict(review_summary=dict(skills=skills), priorities=["private"])


class Outcomes(unittest.TestCase):
    def test_distinguishes_learner_mean_from_pooled_and_missing(self):
        result = summarize([(snapshot(2, 4), snapshot(3, 5)),
                            (snapshot(0, 0), snapshot(0, 3)),
                            (snapshot(1, 1), snapshot(1, 1))])
        self.assertEqual(result["recognition"], dict(observed=2, unobserved=1, correct=1,
                                                     attempts=4, learner_mean=.5, pooled=.25))
        self.assertIsNone(result["production"]["pooled"])
        self.assertNotIn("private", str(result))

    def test_rejects_resets_and_impossible_deltas(self):
        for end in [(0, 4), (3, 3), (2, 1), (True, 3)]:
            with self.assertRaises(ValueError):
                summarize([(snapshot(1, 2), snapshot(*end))])
