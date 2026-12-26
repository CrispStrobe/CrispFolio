import unittest

from ci_tested import tested


class TestedTest(unittest.TestCase):
    PULL = {'merged_at': 'x', 'merge_commit_sha': 'merge', 'head': {'sha': 'head'}}

    def ask(self, pull=PULL, tree='tree', conclusions=('success',), app='github-actions'):
        answers = {
            'commits/merge/pulls': [pull],
            'git/commits/head': {'tree': {'sha': 'tree'}},
            'commits/head/check-runs?filter=latest&check_name=Packages': {
                'check_runs': [{'conclusion': c, 'app': {'slug': app}} for c in conclusions]},
        }
        return tested('merge', tree, 'Packages', api=answers.__getitem__)

    def test_the_same_files_are_not_tested_twice(self):
        self.assertTrue(self.ask())

    def test_anything_else_is_tested(self):
        self.assertFalse(self.ask(tree='other'))
        self.assertFalse(self.ask(conclusions=()))
        for conclusion in ('failure', 'skipped', 'cancelled', None):
            self.assertFalse(self.ask(conclusions=(conclusion,)))
        self.assertFalse(self.ask(conclusions=('success', 'failure')))
        self.assertFalse(self.ask(app='another'))
        self.assertFalse(self.ask(pull={**self.PULL, 'merged_at': None}))
        self.assertFalse(self.ask(pull={**self.PULL, 'merge_commit_sha': 'other'}))


if __name__ == '__main__':
    unittest.main()
