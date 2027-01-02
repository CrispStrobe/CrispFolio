import unittest

from arabic_contrasts import panel, score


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
