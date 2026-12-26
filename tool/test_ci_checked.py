import unittest

import browser_tests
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


class BrowserTestsTest(unittest.TestCase):
    def test_files_for_the_virtual_machine_are_left_out(self):
        self.assertFalse(browser_tests.for_browsers("@TestOn('vm')\nlibrary;\n"))
        self.assertTrue(browser_tests.for_browsers("import 'x.dart';\n// @TestOn('vm')\n"))
        with self.assertRaises(ValueError):
            browser_tests.for_browsers('@TestOn("vm || chrome")\n')

    def test_each_file_runs_in_a_group_of_its_own(self):
        source = browser_tests.together(["b_test.dart", "a_test.dart"])
        self.assertIn("import 'a_test.dart' as t0;", source)
        self.assertIn("group('b_test.dart:', t1.main);", source)


if __name__ == "__main__":
    unittest.main()
