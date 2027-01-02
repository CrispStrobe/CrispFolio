import unittest

from semantic_parent_gate import gate, monotone_count, parent_support


class ParentGateTest(unittest.TestCase):
    def test_strict_chain(self):
        self.assertEqual(monotone_count({(0, 0), (0, 1), (1, 1), (2, 0), (3, 3)}), 3)
        self.assertEqual(monotone_count({(0, 2), (1, 1), (2, 0)}), 1)
        self.assertEqual(monotone_count(set()), 0)

    def test_preserve_old_and_veto_only_new(self):
        src, tgt = [0] * 5, [0] * 5 + [1] * 5
        base = {(0, 0), (1, 1), (2, 2), (4, 9)}
        proposal = {(3, 2), (3, 6), (0, 8)}
        # One cross-parent component contaminates each of the new proposals.
        out, support = gate(base, proposal, base, src, tgt)
        self.assertEqual(out, base)
        self.assertTrue(support[0, 0]["passed"])
        self.assertFalse(support[0, 1]["passed"])
        out, _ = gate(base, {(3, 2), (4, 8)}, base, src, tgt)
        self.assertEqual(out, base | {(3, 2)})

    def test_proposals_cannot_bootstrap(self):
        base = {(0, 0), (1, 1)}
        extra = {(2, 2), (3, 3), (4, 4)}
        out, _ = gate(base, extra, base | extra, [0]*5, [0]*5)
        self.assertEqual(out, base)

    def test_parent_size_and_crossing(self):
        base = {(i, i) for i in range(3)}
        support = parent_support(base, base, [0]*200, [0]*200)
        self.assertEqual(support[0, 0], dict(anchors=3, required=4, passed=False))
        base = {(0, 2), (1, 1), (2, 0)}
        out, _ = gate(base, {(3, 3)}, base, [0]*4, [0]*4)
        self.assertEqual(out, base)

    def test_flip(self):
        base = {(0, 0), (1, 1), (2, 2)}
        proposal = {(2, 3), (3, 3)}
        out, _ = gate(base, proposal, base, [1]*4, [2]*4)
        flip = lambda edges: {(j, i) for i, j in edges}
        reverse, _ = gate(flip(base), flip(proposal), flip(base), [2]*4, [1]*4)
        self.assertEqual(out, flip(reverse))


if __name__ == "__main__":
    unittest.main()
