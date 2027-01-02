"""Offline tests with original synthetic passages and stub models only."""
from copy import deepcopy
import json
from pathlib import Path
import shlex
import subprocess
import sys
import tempfile
import unittest
import xml.etree.ElementTree as ET

import mtp_verify as verify
from mtp_sutra_batch import passages


def fixture():
    source = dict(id="fixture/latin", work="fixture", kind="original", language="la",
                  cleared=True, source_url="https://example.org/latin", tier="A",
                  sha256="1"*64, credit="Test author", licence="CC0-1.0")
    reference = dict(source, id="fixture/english", kind="historical-translation",
                     language="en", source_url="https://example.org/english", sha256="2"*64)
    return dict(schema=1, source=source, target="en", reference=reference, sentences=[
        dict(anchor="1.1", text="Habeo 2 libros.", historical="Two books are mine.",
             alignment="reviewed", terms=[dict(source="libros", targets=["books", "volumes"])]),
        dict(anchor="1.2", text="Luna lucet.")])


# Both subprocesses see the same original-language inputs and no comparisons.
ADAPTER = """
import json, sys
from pathlib import Path
rows = json.loads(Path(sys.argv[1]).read_text())
questions = [json.loads(s) for s in sys.stdin]
assert questions == [
    dict(id=0, source='la', target='en', text='Habeo 2 libros.'),
    dict(id=1, source='la', target='en', text='Luna lucet.')]
for answer in rows:
    print(json.dumps(answer))
"""


class VerifyTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        base = Path(temp.name)
        script = base / "fake adapter.py"
        script.write_text(ADAPTER, encoding="utf-8")
        cmd = shlex.join([sys.executable, str(script)])
        self.pri, self.sec = base / "one.model", base / "two.model"
        self.primary = [dict(id=1, text="The moon shines."),
                        dict(id=0, text="I have 2 books.", scores=[1, .6, None, .8])]
        self.secondary = [dict(id=0, text="I have 3 notebooks."), dict(id=1, text="The moon shines.")]
        self.pri.write_text(json.dumps(self.primary))
        self.sec.write_text(json.dumps(self.secondary))
        self.models = [("one", self.pri, cmd), ("two", self.sec, cmd)]
        self.batch = fixture()
        self.raw = json.dumps(self.batch).encode()

    def test_blind_pipeline_split_scores(self):
        result = verify.verify(self.raw, self.models, 10)
        self.assertEqual(result["flagged"], 1)
        self.assertEqual(result["batch_sha256"], verify.digest(self.raw))
        self.assertEqual(result["models"]["translator"]["sha256"], verify.digest(self.pri.read_bytes()))
        first, second = result["sentences"]
        self.assertEqual(first["anchor"], "1.1")
        self.assertEqual(first["sentence_token_f1"], .5)
        self.assertEqual(first["terms"][0]["support"], .5)
        self.assertEqual(first["candidate"]["mean_word_score"], .8)
        self.assertIsNone(first["verifier"]["mean_word_score"])
        self.assertEqual(first["candidate_historical_f1"], .25)
        self.assertEqual(first["flags"], ["term_missing", "verifier_numbers_differ", "wording_differs"])
        self.assertEqual(second["sentence_token_f1"], 1)
        self.assertNotIn("historical_sha256", second)
        self.assertEqual(second["review"], "pending")

    def test_cli_no_reference(self):
        self.batch.pop("reference")
        self.batch["sentences"][0].pop("historical")
        path = self.pri.with_name("input.json")
        path.write_text(json.dumps(self.batch))
        args = [sys.executable, verify.__file__, str(path)]
        for role, (family, model, command) in zip(["translator", "verifier"], self.models):
            args.extend(["--"+role, family, str(model), "--"+role+"-adapter", command])
        run = subprocess.run(args, capture_output=True, check=True, text=True, timeout=15)
        self.assertIsNone(json.loads(run.stdout)["reference"])

    def test_reject_same_family_or_weights_before_inference(self):
        with self.assertRaisesRegex(ValueError, "independent"):
            verify.verify(self.raw, [self.models[0], ("ONE", self.sec, "nonexistent")], 5)
        self.sec.write_bytes(self.pri.read_bytes())
        with self.assertRaisesRegex(ValueError, "independent"):
            verify.verify(self.raw, self.models, 5)

    def test_reject_bad_outputs(self):
        for response in ([self.secondary[0]], self.secondary * 2, [dict(id=100, text="x")],
                         [dict(id=1, text="")], [dict(id=True, text="x")],
                         [dict(id=1, text="Hi", scores=[float("nan")])]):
            with self.subTest(response=response), self.assertRaises(ValueError):
                self.pri.write_text(json.dumps(response))
                verify.verify(self.raw, self.models, 10)

    def test_rights_and_reference_gate(self):
        for field, value in (("cleared", False), ("licence", "CC-BY-ND-4.0"),
                             ("licence", "unknown"), ("licence", "CC-BY-SA-3.0"),
                             ("language", "fr"), ("work", "unrelated"), ("sha256", "bad"),
                             ("source_url", "https://www.moderntranslationproject.com/read"),
                             ("kind", "machine-translation")):
            with self.subTest(field=field), self.assertRaises(ValueError):
                verify.validate(dict(self.batch, reference=dict(self.batch["reference"], **{field:value})))
        for kind in ("historical-translation", "modern-translation"):
            with self.assertRaises(ValueError):
                verify.validate(dict(self.batch, source=dict(self.batch["source"], kind=kind)))
        verify.validate(dict(self.batch, source=dict(self.batch["source"], tier="B", licence="CC-BY-SA-3.0")))

    def test_reject_inferred_references_anchors_and_fabricated_terms(self):
        for patch in (dict(alignment="inferred"), dict(anchor="1.2"),
                      dict(terms=[dict(source="scribo", targets=["write"])])):
            batch = deepcopy(self.batch)
            batch["sentences"][0].update(patch)
            with self.assertRaises(ValueError):
                verify.validate(batch)

    def test_unicode_and_word_boundaries(self):
        self.assertTrue(verify.contains(verify.words("योगः च"), "योगः"))
        self.assertFalse(verify.contains(verify.words("योगः च"), "योग"))
        self.assertTrue(verify.contains(verify.words("Ātman"), "a\u0304tman"))
        self.assertFalse(verify.contains(verify.words("notebooks"), "books"))
        self.assertEqual(verify.overlap("ha ha", "ha"), .6667)

    def test_sutra_include_only_unambiguous_base_text(self):
        body = """<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body>
        <p>commentary</p>
        <quote xml:id="pātañjalayogaśāstra.sū.1.1">
            <p>  test    words <label>[YS 1.1]</label></p>
        </quote>
        <quote xml:id="pātañjalayogaśāstra.sū.1.2.">
            <p>terminal period<label>[YS 1.2]</label></p>
        </quote>
        <quote xml:id="pātañjalayogaśāstra.sū.1.3..">
            <p>ambiguous id<label>[YS 1.3]</label></p>
        </quote>
        </body></text></TEI>"""
        self.assertEqual(list(passages(ET.fromstring(body))),
                         [dict(anchor="pātañjalayogaśāstra.sū.1.1", text="test words"),
                          dict(anchor="pātañjalayogaśāstra.sū.1.2.", text="terminal period")])
        with self.assertRaisesRegex(ValueError, "Duplicate canonical"):
            list(passages(ET.fromstring(body.replace("1.2.", "1.1."))))
        with self.assertRaisesRegex(ValueError, "Mismatched TEI"):
            list(passages(ET.fromstring(body.replace("[YS 1.1]", "[YS 1.3]"))))
        with self.assertRaisesRegex(ValueError, "Unexpected TEI"):
            list(passages(ET.fromstring(body.replace("test", "<note>test</note>"))))


if __name__ == "__main__":
    unittest.main()
