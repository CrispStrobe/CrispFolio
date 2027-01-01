from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

import arabic_reference_checks as checks


def row(index, word, lemma="_", pos="_"):
    return "\t".join([str(index), word, lemma, pos] + ["_"] * 6) + "\n"


class ArabicReferenceTests(unittest.TestCase):
    def test_joint_counts(self):
        prefix = "# sent_id = a\n" + row("1-2", "وكتب") + row(1, "و", "و", "CCONJ")
        suffix = row("2.1", "هو", "هو", "PRON") + row(3, "ما")
        gold = prefix + row(2, "كتب", "كتب", "VERB") + suffix
        pred = prefix + row(2, "كتب", "كتاب", "VERB") + suffix
        gold += row(4, "شد", "شَدَّ", "VERB") + row(5, "على", "على", "ADP")
        pred += row(4, "شد", "شَد\u064e\u0651", "NOUN") + row(5, "على")
        self.assertEqual(checks.joint_scores(gold, pred),
                         dict(words=4, lemma=2, upos=2, joint=1, unlabelled=1))

    def test_alignment(self):
        gold = "# sent_id = a\n" + row(1, "علم", "علم", "VERB")
        for pred in ("", gold.replace("علم", "عمل"), gold.replace("a", "b"),
                     gold + row(2, "و"), gold.replace("1", "2")):
            with self.assertRaises(ValueError):
                checks.joint_scores(gold, pred)
        for bad in (gold + "\n" + gold, gold.replace("1", "3"), gold.replace("VERB", "_"),
                    gold.replace("1", "bad"), gold.replace("\tVERB", "")):
            with self.assertRaises(ValueError):
                checks.joint_scores(bad, bad)

    def test_verb_checks(self):
        self.assertEqual(checks.consonants("سَا\u0654َلَ"), "سأل")
        self.assertEqual(checks.consonants("مَدَّ"), "مدّ")
        with TemporaryDirectory() as directory:
            table = Path(directory) / "forms.tsv"
            table.write_text("lemma\tpast\tpresent\timperative\tplural\n"
                             "كَتَب_1\tكَتَبَ\tيَكْتِبُ\t\t\n", encoding="utf-8")
            with self.assertRaises(ValueError):
                checks.verb_checks(table, Path(directory))
            digest = checks.sha256(table.read_bytes()).hexdigest()
            with patch.dict(checks.OUTPUT, {"forms.tsv": (0, digest)}), patch.object(
                    checks, "ruby_predictions", return_value=["كتب", "يكتب"] + [None] * 52):
                report = checks.verb_checks(table, Path(directory))
            self.assertEqual(report["native"]["correct"], 1)
            self.assertEqual(len(report["native"]["different"]), 1)
            self.assertEqual(report["ruby"]["correct"], 2)
            self.assertEqual(len(report["ruby"]["missing"]), 52)
