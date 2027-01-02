import unittest
from latin_holdout import overlaps, sentences, checked, syntax
from pathlib import Path


class ScreenTest(unittest.TestCase):
    def test_surface_only(self):
        rows = [f"{i}\t{word}" + "\t_" * 8 for i, word in
                [("1-2", "skip"), ("1", "Jūvĕnis"), ("2", "cælo"),
                 ("3", "."), ("3.1", "skip")]]
        self.assertEqual(list(sentences(["# x", *rows, "", *rows])), [("iuuenis", "caelo")] * 2)

    def test_overlap(self):
        sample = [tuple("abcdefghi"), ("a", "b")]
        self.assertEqual(overlaps(sample, [tuple("abcdefgx")]), set())
        for prior in [tuple("xbcdefghiy"), ("a", "b")]:
            self.assertEqual(len(overlaps(sample, [prior])), 1)

    def test_changed_source(self):
        with self.assertRaises(ValueError):
            checked(Path(__file__), "wrong")

    def test_syntax_without_lemmas(self):
        sentence = "1\tA\t_\tVERB\t_\t_\t0\troot\t_\t_\n2\tB\t_\tNOUN\t_\t_\t1\tobj\t_\t_"
        doc = dict(text="A B", tokens=[dict(text="A", pos="VERB", head=0, dep="root"),
                                       dict(text="B", pos="ADJ", head=0, dep="nsubj")])
        self.assertEqual(syntax([sentence], [doc]),
                         dict(sentences=1, skipped=0, tokens=2, pos=1, uas=2, las=1))
        doc["tokens"].pop()
        self.assertEqual(syntax([sentence], [doc])["skipped"], 1)
        with self.assertRaises(ValueError):
            syntax([sentence], [dict(doc, text="B A")])
