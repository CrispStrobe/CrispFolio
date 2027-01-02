import unittest
from collections import Counter

from pilot_join import agreed_labels, join_priority, measure, prioritize


class JoinPriorityTest(unittest.TestCase):
    def test_explicit_and_unmarked_split_evidence(self):
        words = Counter(prohibitio=2, patrui=4, sui=20, patruisui=2)
        self.assertTrue(
            join_priority("Quia prohi¬", "bitio coniunctionis", words)["priority"]
        )
        self.assertTrue(
            join_priority("Quia prohi", "bitio coniunctionis", words)["priority"]
        )
        self.assertEqual(
            join_priority("patrui", "sui", words)["reason"], "both-fragments-attested"
        )
        self.assertEqual(
            join_priority("prohi:", "bitio", words)["reason"], "unusable-fragments"
        )
        self.assertEqual(
            join_priority("prü", "bitio", words)["reason"], "abbreviated-fragments"
        )

    def test_prioritization_keeps_canonical_decisions_and_pending_changes(self):
        line = {
            "id": "a",
            "sourceRef": "1.1",
            "joinsNext": False,
            "canineJoin": True,
            "changes": [{"kind": "join", "after": "join", "status": "pending"}],
        }
        panel = {"boundaries": [{"id": "a", "left": "prohi", "right": "bitio"}]}
        scores, _, proposed = prioritize(
            {"pages": [{"lines": [line]}]}, panel, {"a": True}, Counter(prohibitio=2)
        )
        self.assertEqual(scores["v2"]["fn"], 1)
        self.assertEqual(scores["v2PlusPriority"]["tp"], 1)
        self.assertFalse(line["joinsNext"])
        self.assertEqual(line["changes"][0]["status"], "pending")
        self.assertTrue(proposed[0]["evidence"]["priority"])

    def test_disagreeing_or_unclear_labels_are_ignored(self):
        a = {"lines": [{"id": "1", "joinNext": True}, {"id": "2", "joinNext": False}]}
        b = {
            "lines": [
                {"id": "1", "joinNext": False},
                {"id": "2", "joinNext": False, "unclear": True},
            ]
        }
        self.assertEqual(agreed_labels([a, b]), {})
        self.assertEqual(
            measure([(False, False, True, False)])["v2PlusPriority"]["fp"], 0
        )


if __name__ == "__main__":
    unittest.main()
