import csv
import json
import unittest
from pathlib import Path
from unittest.mock import patch

from transfer import COLLECTIONS, chosen, diagnostic_key, key, predict, prose, score, WORD


class TransferTest(unittest.TestCase):
    def test_prose_sample(self):
        self.assertEqual([len(WORD.findall(text)) for _, text in prose()], [41, 37, 36])

    def test_followup_replays(self):
        def read(name):
            with Path(__file__).with_name(name + "_audit.tsv").open(encoding="utf-8") as source:
                return list(csv.DictReader(source, delimiter="\t"))

        old = read("transfer")
        first, final = read("prose"), read("construct")
        expected = [(r["ref"], r["token"], r["edition"]) for r in old]
        expected.extend((ref, str(i), word) for ref, text in prose()
                        for i, word in enumerate(WORD.findall(text)))
        for rows, gains in [(first, 17), (final, 24)]:
            self.assertEqual([(r["ref"], r["token"], r["edition"]) for r in rows], expected)
            self.assertEqual([r["previous"] for r in rows[:len(old)]], [r["revised"] for r in old])
            self.assertEqual(sum(r["result"] == "gain" for r in rows), gains)
            for r in rows:
                before = key(r["previous"]) == key(r["edition"])
                after = key(r["revised"]) == key(r["edition"])
                self.assertFalse(before and not after)
                self.assertEqual(r["result"] == "gain", after and not before)
        for a, b in zip(first, final, strict=True):
            self.assertEqual(a["previous"], b["previous"])
            if a["revised"] != b["revised"]:
                self.assertEqual(b["rule"], "prepositional-construct")
                self.assertNotEqual(key(a["revised"]), key(a["edition"]))

    def test_new_passages(self):
        with Path(__file__).with_name("check_audit.tsv").open(encoding="utf-8") as source:
            rows = list(csv.DictReader(source, delimiter="\t"))
        expected = [(ref, str(i), word) for ref, text in prose(check=True)
                    for i, word in enumerate(WORD.findall(text))]
        self.assertEqual(len(expected), 81)
        self.assertEqual([(r["ref"], r["token"], r["edition"]) for r in rows], expected)
        for column, count in [("previous", 37), ("revised", 44)]:
            self.assertEqual(sum(key(r[column]) == key(r["edition"]) for r in rows), count)
        for r in rows:
            if key(r["previous"]) == key(r["edition"]):
                self.assertEqual(key(r["revised"]), key(r["edition"]))
            if r["previous"] != r["revised"]:
                self.assertEqual(r["rule"], "prepositional-construct")

    def test_inventory_is_explanatory_only(self):
        for a, b in [("هَذَا", "هَٰذَا"), ("هُمْ", "هُم"), ("صَلُّوا", "صَلُّواْ"),
                     ("ابْتَدَرَ", "اِبْتَدَرَ")]:
            self.assertEqual(diagnostic_key(a), diagnostic_key(b))
            self.assertNotEqual(key(a), key(b))
        for a, b in [("يَكُنْ", "يَكُن"), ("مَلَكًا", "مَلِكًا"),
                     ("اللَّهَ", "اللَّٰهُ"), ("أَنْ", "إِنْ")]:
            self.assertNotEqual(diagnostic_key(a), diagnostic_key(b))
        token = {"selected": 0, "analyses": [{"diac": "عَنْ"}]}
        ts = [token, {"selected": 0, "analyses": [{"diac": "الْعِلْمِ"}]}]
        row = next(score("عَنِ الْعِلْمِ", ts, ts))
        self.assertFalse(row["after"] or row["available"])
        self.assertEqual(row["inventory"], "variant-selected")
        self.assertEqual(next(score("عَنِ، الْعِلْمِ", ts, ts))["inventory"], "unresolved")

    def test_published_audit(self):
        with Path(__file__).with_name("transfer_audit.tsv").open(encoding="utf-8") as source:
            rows = list(csv.DictReader(source, delimiter="\t"))
        self.assertEqual(len({(r["ref"], r["token"]) for r in rows}), len(rows))
        for group, expected in zip(COLLECTIONS, [(145, 55, 70), (123, 35, 39), (133, 57, 62)], strict=True):
            sample = [r for r in rows if r["ref"].startswith(group + "/")]
            self.assertEqual(len({r["ref"] for r in sample}), 12)
            correct = [sum(key(r[column]) == key(r["edition"]) for r in sample)
                       for column in ("previous", "revised")]
            self.assertEqual((len(sample), *correct), expected)
            self.assertFalse(any(r["result"] == "loss" for r in sample))

    def test_ligature_and_case(self):
        self.assertEqual(key("إِلاَّ"), key("إِلَّا"))
        self.assertEqual(key("لاَ"), key("لَا"))
        self.assertNotEqual(key("إِلَّا"), key("إِلَا"))
        self.assertNotEqual(key("عِلْمُ"), key("عِلْمِ"))
        self.assertNotEqual(key("يَكُنْ"), key("يَكُن"))

    @patch("transfer.subprocess.check_output")
    def test_no_pointed_input_or_shifted_predictions(self, call):
        call.return_value = json.dumps({"text": "في يوم", "tokens": [{"text": "في"}, {"text": "يوم"}]})
        self.assertEqual(len(predict(["helper"], "فِي يَوْمٍ")), 2)
        self.assertEqual(call.call_args.args[0], ["helper", "في يوم"])
        call.return_value = json.dumps({"text": "في يوم", "tokens": [{"text": "يوم"}]})
        with self.assertRaises(ValueError):
            predict(["helper"], "فِي يَوْمٍ")

    def test_coverage_and_paired_outcomes(self):
        forms = [{"diac": "عِلْمُ"}, {"diac": "عِلْمِ"}]
        a = dict(selected=0, analyses=forms)
        b = dict(selected=1, analyses=forms)
        absent = dict(selected=-1, analyses=[])
        rows = list(score("عِلْمِ عِلْمُ قَوْمٍ", [a, a, absent], [b, b, absent]))
        self.assertEqual([r["available"] for r in rows], [True, True, False])
        self.assertTrue(rows[0]["win"])
        self.assertTrue(rows[1]["loss"])
        self.assertFalse(rows[2]["after"])
        with self.assertRaises(ValueError):
            list(score("عِلْمِ", [a], [absent]))
        with self.assertRaises(ValueError):
            list(score("عِلْمِ", [a], []))
        with self.assertRaises(ValueError):
            chosen(dict(selected=-2, analyses=forms))
