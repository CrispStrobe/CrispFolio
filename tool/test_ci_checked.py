import unittest

from ci_checked import left_to_do


def artifact(repository=1, head=1, expired=False):
    return {
        "expired": expired,
        "workflow_run": {"repository_id": repository, "head_repository_id": head},
    }


class CheckedTest(unittest.TestCase):
    def left(self, **named):
        found = {f"checked-abc-{built}": [a] for built, a in named.items()}
        return left_to_do("abc", 1, lambda name: found.get(name, []))

    def test_what_the_pull_request_did_is_not_repeated(self):
        self.assertEqual(self.left(both=artifact()), {"tests": "done", "builds": "none"})
        self.assertEqual(self.left(none=artifact()), {"tests": "done", "builds": "none"})
        self.assertEqual(self.left(standard=artifact()), {"tests": "done", "builds": "store"})

    def test_everything_runs_without_a_trusted_earlier_run(self):
        self.assertEqual(self.left(), {})
        self.assertEqual(self.left(both=artifact(head=2)), {}, "from a fork")
        self.assertEqual(self.left(both=artifact(expired=True)), {})
        self.assertEqual(self.left(both={"expired": False}), {})



if __name__ == "__main__":
    unittest.main()
