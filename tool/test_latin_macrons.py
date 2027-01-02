import unittest
from latin_macrons import prose


class ProseTest(unittest.TestCase):
    def test_separates_labels_and_preserves_positions(self):
        reader = """1. _THE ARK_

Ámé, tú! Sý.

HERCULES

_English introduction_.

[Illustration: HERO]

    quoted verse

II. _THE ORACLE FULFILLED_

Ego.

NOTES
English."""
        self.assertEqual(list(prose(reader)), [
            ('Ame, tu!', [[0, 3, 'ámé'], [5, 7, 'tú']]),
            ('Sy.', [[0, 2, 'sý']]),
            ('Ego.', [[0, 3, 'ego']]),
        ])
