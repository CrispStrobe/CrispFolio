import re
import unittest
from pathlib import Path

from arabic_contrasts import prose_diagnostics, transfer_layers, wasla_variant
from arabic_contrasts import aligned_tokens, expand_prose, identity, nfc, panel, prose_panel, score


class ContrastTest(unittest.TestCase):
    def setUp(self):
        self.rows = panel()[:2]
        self.predictions = []
        for row in self.rows:
            start = len(row["sentence"].split()[0].encode()) + 1
            noun = row["pos"] == "NOUN"
            token = dict(text="علم", start=start, end=start + 6, pos="NOUN", selected=0,
                         lemma=row["lemma"], analyses=[
                             dict(lex=row["lemma"], pos="noun" if noun else "verb")])
            self.predictions.append((row["sentence"], "base", token))

    def test_separate_neural_and_morphological_tags(self):
        report, _ = score(self.rows, self.predictions, ("base",))
        self.assertEqual(report["base"], dict(lemma=2, pos=1, joint=1, selected_joint=2,
                                              available=2, both=0))
        self.predictions[1][2]["pos"] = "VERB"
        self.assertEqual(score(self.rows, self.predictions, ("base",))[0]["base"]["both"], 1)

    def test_abstention_and_missing_coverage(self):
        self.predictions[0][2].update(selected=-1, lemma="")
        self.predictions[1][2].update(selected=-1, lemma="", analyses=[])
        report, _ = score(self.rows, self.predictions, ("base",))
        self.assertEqual(report["base"]["available"], 1)
        self.assertEqual(report["base"]["joint"], 0)

    def test_fail_closed(self):
        for bad in [self.predictions[:1], self.predictions * 2]:
            with self.assertRaises(ValueError):
                score(self.rows, bad, ("base",))
        for key, value in [("selected", True), ("selected", -2), ("selected", 1),
                           ("start", 4), ("end", 12), ("text", "عمل"), ("lemma", "عَلَم")]:
            sentence, mode, token = self.predictions[0]
            bad = [(sentence, mode, {**token, key: value}), self.predictions[1]]
            with self.subTest(key=key, value=value), self.assertRaises(ValueError):
                score(self.rows, bad, ("base",))

    def test_panel_pairs(self):
        rows = panel()
        self.assertEqual(len(rows), 30)
        for a, b in zip(rows[::2], rows[1::2]):
            self.assertEqual(a["word"], b["word"])
            self.assertNotEqual((a["lemma"], a["pos"]), (b["lemma"], b["pos"]))
            for row in (a, b):
                self.assertEqual(row["sentence"].split()[int(row["index"])], row["word"])


class ProseTest(unittest.TestCase):
    def test_transfer(self):
        rows = prose_panel(transfer=True)
        self.assertEqual(len(rows), 71)
        layers = transfer_layers(rows, ())
        self.assertEqual(layers["main_text"]["tokens"], 59)
        self.assertEqual(layers["editorial"]["tokens"], 12)
        self.assertEqual(len(set(map(identity, rows))), 71)
        self.assertEqual(len({r["sentence"] for r in rows}), 15)
        self.assertFalse({r["work"] for r in rows} & {r["work"] for r in prose_panel()})

    def test_strict_miss_partition(self):
        self.assertTrue(wasla_variant("ٱِقْتَرَن", "اِقْتَرَن"))
        for lemma in ["", "ٱِقْتَرَن", "أِقْتَرَن", "اِقْتَرِن", "اقْتَرَن"]:
            self.assertFalse(wasla_variant("ٱِقْتَرَن", lemma))
        audit = [dict(target=["اِقْتَرَن", "VERB"],
                      base=dict(pos=pos, lemma=ok, joint=ok and pos, output=[lemma]))
                 for pos, ok, lemma in [(True, True, "اِقْتَرَن"), (False, True, "اِقْتَرَن"),
                                        (True, False, "ٱِقْتَرَن"), (False, False, "ٱِقْتَرَن"),
                                        (True, False, "")]]
        self.assertEqual(prose_diagnostics(audit, ("base",))["base"],
                         dict(pos_only=1, wasla_only=1, lemma_only=1, both=1))

    def test_repeat_and_alignment(self):
        rows = expand_prose([dict(work="a", clause="0", sentence="علم علم",
                                  targets="0Nعِلْم 1Vعَلِم")])
        tokens = [dict(text="علم", start=offset, end=offset+6, pos=r["pos"], selected=0,
                       lemma=r["lemma"], analyses=[dict(lex=r["lemma"], pos=r["pos"].lower())])
                  for offset, r in zip((0, 7), rows)]
        predictions = [(identity(r), "base", t) for r, t in zip(rows, tokens)]
        report, audit = score(rows, reversed(predictions), ("base",))
        self.assertEqual(report["works"]["a"]["base"]["joint"], 2)
        self.assertEqual([r["index"] for r in audit], [0, 1])
        with self.assertRaises(ValueError):
            score(rows, predictions[:1], ("base",))
        with self.assertRaises(ValueError):
            aligned_tokens(dict(text="علم علم", tokens=tokens[:1]), "علم علم")

    def test_invalid_labels(self):
        for labels in ("", "1Vفَعَل", "0Qشَيء", "0Vفَعَل 0Vفَعَل", "0N"):
            with self.subTest(labels=labels), self.assertRaises(ValueError):
                expand_prose([dict(work="a", clause="0", sentence="فعل", targets=labels)])

    def test_no_trigram_shared_with_earlier_prose(self):
        def triples(text):
            words = re.findall("[ء-غف-ي]+", re.sub("[ـً-ْٰ]", "", nfc(text)))
            return set(zip(words, words[1:], words[2:]))

        rows = prose_panel()
        self.assertEqual(len(rows), 62)
        self.assertEqual(len({r["sentence"] for r in rows}), 15)
        self.assertEqual(len({identity(r) for r in rows}), len(rows))
        sample = set.union(*(triples(r["sentence"]) for r in rows))
        for filename in ("prose.tsv", "prose_check.tsv"):
            path = Path(__file__).with_name("arabic_camelbert") / filename
            for line in path.read_text(encoding="utf-8").splitlines():
                self.assertFalse(sample & triples(line.split("\t")[1]))
