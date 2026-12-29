"""Synthetic source snippets and integrity checks for the address-only table."""
import hashlib
import json
import re
import unittest

import audit_chabad_notes as audit


class NoteLinks(unittest.TestCase):
    def setUp(self):
        self.texts = [(('Book', 1, 1), 'אחד שנים שלושה'), (('Book', 1, 2), 'ארבע חמש שישה')]
        self.notes = [(('Book', 4, n), '<b>' + s + ':</b> text') for n, (_, s) in enumerate(self.texts, 1)]

    def test_exact_quote_and_order(self):
        links, _ = audit.match(self.texts, self.notes)
        self.assertEqual(links, [('Book.1.1', 'Book.4.1'), ('Book.1.2', 'Book.4.2')])
        self.assertFalse(audit.match(self.texts, self.notes[::-1])[0])
        self.assertFalse(audit.match(self.texts, self.notes[:1])[0])

    def test_ambiguity_and_page_boundary(self):
        self.assertFalse(audit.match(self.texts + self.texts[:1], self.notes)[0])
        self.notes[1] = (('Book', 5, 1), self.notes[1][1])
        self.assertFalse(audit.match(self.texts, self.notes)[0])

    def test_fragments_and_truncated_lemmas(self):
        for lemma in ('אחד שנים', 'אחד . . שנים שלושה', 'אחד שנים שלושה נוסף', 'אחד שנים שלושה…'):
            self.notes[0] = (('Book', 4, 1), '<b>' + lemma + ':</b> text')
            self.assertFalse(audit.match(self.texts, self.notes)[0])

    def test_no_self_corroboration(self):
        self.notes[1] = (self.notes[1][0], self.notes[0][1])
        self.assertFalse(audit.match(self.texts, self.notes)[0])

    def test_review_pins(self):
        data = re.findall("r'''(.*?)'''", audit.OUTPUT.read_text(), re.S)
        report = json.loads(audit.REPORT.read_text())['pairs']
        self.assertEqual(len(data), 2)
        for group, row, count in zip(data, report, [9437, 3514], strict=True):
            self.assertEqual(hashlib.sha256(group.encode()).hexdigest(), row['sha256'])
            self.assertEqual(len(group.splitlines()), count)
            self.assertEqual(len(set(x.split('|')[1] for x in group.splitlines())), count)
            self.assertFalse(row['skipped'])
