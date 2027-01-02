"""Offline geometry, OCR, correction, and provenance tests."""

from io import StringIO
import json
from georges_tei import write_tei
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
import xml.etree.ElementTree as ET

from audit_georges1843 import audit
from georges1843 import (
    DATA,
    Line,
    VOLUMES,
    entries,
    export,
    lines,
    page_lines,
    reviews,
    split_head,
    senses,
)


def line(ident, text, indent=0):
    return Line("44", ident, text, (180, 600, 650, 32), indent)


class GeorgesTest(unittest.TestCase):
    def test_recover_latin_before_intervening_translation(self):
        text = "Licht: lux aestiva, das Sommerlicht, Virg.: luce clarius, Cic."
        original = list(senses(text))
        expanded = list(senses(text, {"lux", "aestiva", "das", "sommerlicht"}))
        self.assertEqual(original[0][:2], expanded[0][:2])
        self.assertEqual(original[0][2], ["luce clarius"])
        self.assertEqual(expanded[0][2], ["luce clarius", "lux aestiva"])
        self.assertEqual(list(senses(text, {"lux"})), original)

    def test_context_does_not_cross_sense_or_clause(self):
        words = {"nox", "longa", "lux", "clara"}
        parts = list(
            senses(
                "1) Abend: nox longa, Abend. 2) Licht: lux clara, Licht, Cic.", words
            )
        )
        self.assertNotIn("nox longa", parts[1][2])
        self.assertIn("lux clara", parts[1][2])
        self.assertNotIn("nox longa", parts[0][2])

    def test_tei_excludes_unchecked_and_preserves_citations(self):
        article = dict(
            id="g1",
            lemma="una",
            head="ūna",
            grammar="adv.",
            pos="ADV",
            source="https://www.e-rara.ch/i3f/v20/28180910/canvas/28180943",
            senses=[
                dict(
                    id="g1.1",
                    label="I",
                    definition="a & b",
                    citations=["a < b"],
                    reviewed=True,
                ),
                dict(
                    id="g1.2", label="II", definition="c", citations=[], reviewed=False
                ),
            ],
        )
        for include in (True, False):
            output = StringIO()
            self.assertEqual(write_tei([json.dumps(article)], output, include), 1)
            tree = ET.fromstring(output.getvalue())
            self.assertEqual(tree.findtext(".//{*}quote"), "a < b")
            self.assertEqual(tree.findtext(".//{*}def"), "a & b")
            self.assertEqual(len(tree.findall(".//{*}sense")), 2 if include else 1)
            self.assertIn("28180943", tree.findtext(".//{*}note"))

    def test_column_order_and_crossing_line(self):
        page = ET.fromstring("""<Page xmlns="urn:alto" ID="p44" WIDTH="1810">
          <TextLine HPOS="900" VPOS="269" WIDTH="650" HEIGHT="26" ID="b">
            <String HPOS="900" WIDTH="50" CONTENT="right"/>
          </TextLine>
          <TextLine HPOS="214" VPOS="201" WIDTH="485" HEIGHT="28" ID="head">
            <String HPOS="214" WIDTH="100" CONTENT="header"/>
          </TextLine>
          <TextLine HPOS="210" VPOS="300" WIDTH="1350" HEIGHT="26" ID="a">
            <String HPOS="210" WIDTH="70" CONTENT="left"/><SP/>
            <String HPOS="290" WIDTH="40" CONTENT="side"/>
            <String HPOS="950" WIDTH="50" CONTENT="more"/>
          </TextLine>
        </Page>""")
        found = list(page_lines(page))
        self.assertEqual(
            [(ln.ident, ln.text) for ln in found],
            [("a.l", "left side"), ("b", "right"), ("a.r", "more")],
        )
        self.assertEqual(found[0].box, (210, 300, 120, 26))

    def test_grammar_numbering_and_sources(self):
        raw = [
            line("x", "2. in-cipio, epi, eptum, ere, 1) etwas anfan-", 33),
            line("y", "gen, quid incipiam, Ter. II) beginnen, der Anfang, Cic."),
            line("z", "nox, noctis, /. die Nacht.", 30),
        ]
        verb, noun = list(entries(raw, "vol", {}))
        self.assertEqual(
            (verb["lemma"], verb["pos"], verb["grammar"]),
            ("incipio", "VERB", "epi, eptum, ere"),
        )
        self.assertIn("anfan-\ngen", verb["ocr"])
        self.assertEqual([s["label"] for s in verb["senses"]], ["1", "II"])
        self.assertEqual(verb["senses"][0]["definition"], "etwas anfangen")
        self.assertEqual(verb["senses"][0]["citations"], ["quid incipiam"])
        self.assertEqual(verb["senses"][1]["citations"], [])
        self.assertEqual(noun["pos"], "NOUN")
        self.assertFalse(noun["senses"][0]["reviewed"])
        self.assertEqual(noun["lines"][0], ["44", "z", 180, 600, 650, 32])
        self.assertEqual(split_head("fortis, e, stark")[2], "ADJ")
        self.assertIsNone(split_head("2) eine Bedeutung"))

    def test_review_boundaries_and_mismatch(self):
        review = dict(
            start="x",
            end="y",
            page="44",
            head="dō",
            lemma="do",
            pos="VERB",
            grammar="dedi, datum, dare",
            senses=[["I", "geben", ["dona dat"]]],
            explicit={"I": [0]},
        )
        raw = [line("x", "d0, dedi"), line("y", "nox, noctis, /. note", 32)]
        (item,) = entries(raw, "vol", {"x": review})
        self.assertEqual(item["head"], "dō")
        self.assertIn("d0", item["ocr"])
        self.assertTrue(item["senses"][0]["reviewed"])
        self.assertEqual(item["senses"][0]["citation_modes"], ["explicit"])
        for bad in [dict(end="z"), dict(page="45")]:
            with self.assertRaises(ValueError):
                list(entries(raw, "vol", {"x": {**review, **bad}}))

    def test_all_reviews(self):
        path = DATA / "georges1843_reviews.json"
        regions = json.loads(path.read_text())
        self.assertEqual({r["volume"] for r in regions}, set(VOLUMES))
        for region in regions:
            for image in [region] + (
                [region["continued"]] if "continued" in region else []
            ):
                self.assertRegex(image["sha256"], r"^[0-9a-f]{64}$")
                self.assertEqual(len(image["region"]), 4)
        ids = set()
        for volume in VOLUMES:
            check = reviews(path, volume)
            self.assertEqual(
                len(check),
                sum(len(v["articles"]) for v in regions if v["volume"] == volume),
            )
            for ident, r in check.items():
                sample = export([line(ident, "ocr")], volume, r)
                labels = {s["label"] for s in sample["senses"]}
                self.assertTrue(set(r["explicit"]) <= labels)
                for s in sample["senses"]:
                    self.assertNotIn(s["id"], ids)
                    ids.add(s["id"])
                    self.assertTrue(s["definition"])
                    self.assertEqual(
                        s["citation_modes"].count("explicit"),
                        len(r["explicit"].get(s["label"], [])),
                    )

    def test_audit_excludes_corrections(self):
        item = export(
            [line("x", "nox, noctis, /. die Nacht, ante noctem, Cic.")], "vol"
        )
        expected = {
            item["id"]: dict(
                lemma="nox",
                pos="NOUN",
                end="x",
                senses=[["", "die Nacht", ["ante noctem"]]],
            )
        }
        score = audit([item], expected)
        self.assertEqual(score["example_recovered"], 1)
        self.assertEqual(score["definition_recovered"], 1)
        item["senses"][0]["reviewed"] = True
        with self.assertRaises(ValueError):
            audit([item], expected)

    def test_pin_before_parsing(self):
        with TemporaryDirectory() as folder:
            p = Path(folder) / "corrupt.xml"
            p.write_text("invalid")
            with self.assertRaisesRegex(ValueError, "Unexpected ETH ALTO"):
                list(lines(p, "28179890"))


if __name__ == "__main__":
    unittest.main()
