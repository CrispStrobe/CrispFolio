import io
from pathlib import Path
import runpy
import sys
from types import SimpleNamespace
import unittest
from unittest.mock import patch

from research_stanza import annotate


SOURCE = (
    "# sent_id = I.1\n# text = Arma canō\n"
    "1\tArma\told\t_\t_\t_\t_\t_\t2:obj\tNER=O|SpaceAfter=No\n"
    "2\tcanō\t_\t_\t_\t_\t_\t_\t_\t_\n\n"
    "# sent_id = I.2\n1\tAudi\t_\t_\t_\t_\t_\t_\t_\t_\n\n"
)


def fake(sentences):
    results = []
    for forms in sentences:
        words = []
        for i, form in enumerate(forms, 1):
            root = i == len(forms)
            words.append(SimpleNamespace(
                id=i, text=form, lemma=form.lower(), upos="VERB" if root else "NOUN",
                xpos=None if root else "N", feats=None if root else "Case=Acc",
                head=0 if root else len(forms), deprel="root" if root else "obj",
            ))
        results.append(SimpleNamespace(words=words))
    return SimpleNamespace(sentences=results)


class ResearchStanzaTest(unittest.TestCase):
    def test_pipe_offline_configuration_and_preservation(self):
        def build(**kwargs):
            self.assertEqual(kwargs, dict(
                lang="la", processors="tokenize,pos,lemma,depparse", dir="local",
                tokenize_pretokenized=True, download_method=None, verbose=False,
            ))
            print("model log")
            return fake

        script = str(Path(__file__).with_name("research_stanza.py"))
        stdin = io.TextIOWrapper(io.BytesIO(SOURCE.encode()))
        stdout = io.TextIOWrapper(io.BytesIO())
        stderr = io.StringIO()
        with patch.dict(sys.modules, {"stanza": SimpleNamespace(Pipeline=build)}), \
             patch.multiple(sys, argv=[script, "la", "--model-dir", "local"],
                            stdin=stdin, stdout=stdout, stderr=stderr):
            runpy.run_path(script, run_name="__main__")
        stdout.flush()
        self.assertIn("model log", stderr.getvalue())
        self.assertEqual(stdout.buffer.getvalue().decode(), (
            "# sent_id = I.1\n# text = Arma canō\n"
            "1\tArma\tarma\tNOUN\tN\tCase=Acc\t2\tobj\t2:obj\tNER=O|SpaceAfter=No\n"
            "2\tcanō\tcanō\tVERB\t_\t_\t0\troot\t_\t_\n\n"
            "# sent_id = I.2\n1\tAudi\taudi\tVERB\t_\t_\t0\troot\t_\t_\n\n"
        ))

    def test_rejects_empty_nonstandard_and_malformed_input(self):
        for source in ["", "# orphan\n", "1\tArma", *(
            SOURCE.replace("1\tArma", value, 1) for value in
            ["1-2\tArma", "1.1\tArma", "2\tArma", "1\t"]
        )]:
            with self.subTest(source=source), self.assertRaises(ValueError):
                annotate(io.StringIO(source), io.StringIO(), fake)

    def test_alignment_and_tree_failures(self):
        for mutation in [
            lambda doc: doc.sentences.pop(),
            lambda doc: doc.sentences[0].words.pop(),
            lambda doc: setattr(doc.sentences[0].words[0], "id", 2),
            lambda doc: setattr(doc.sentences[0].words[0], "text", "Arma!"),
            lambda doc: setattr(doc.sentences[0].words[0], "head", 1),
            lambda doc: setattr(doc.sentences[0].words[0], "head", 3),
            lambda doc: setattr(doc.sentences[0].words[0], "lemma", "bad\tfield"),
        ]:
            doc = fake([["Arma", "canō"], ["Audi"]])
            mutation(doc)
            with self.subTest(doc=doc), self.assertRaises(ValueError):
                annotate(io.StringIO(SOURCE), io.StringIO(), lambda forms: doc)

    def test_late_failure_leaves_output_empty(self):
        destination = io.StringIO()
        with self.assertRaisesRegex(ValueError, "10 CoNLL-U"):
            annotate(io.StringIO(SOURCE * 16 + "broken\n"), destination, fake)
        self.assertEqual(destination.getvalue(), "")
