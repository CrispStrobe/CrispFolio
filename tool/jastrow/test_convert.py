"""Small synthetic fixtures. No Jastrow article text or network required."""

import json
from pathlib import Path
import tempfile
import unittest
from xml.etree import ElementTree as ET

from convert import convert, EDITION, LETTERS, PARENT


class Converter(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.source, self.output, self.versions, self.schema = [
            Path(tmp.name) / n
            for n in ("in.jsonl", "out.xml", "versions.json", "schema.json")
        ]
        self.metadata = {
            "title": "Jastrow",
            "language": "en",
            "versionTitle": EDITION,
            "license": "Public Domain",
            "digitizedBySefaria": True,
        }
        self.versions.write_text(json.dumps([self.metadata]))
        node = {
            "nodeType": "DictionaryNode",
            "lexiconName": PARENT,
            "firstWord": "א",
            "lastWord": "תתנא",
            "headwordMap": [[letter, ""] for letter in LETTERS],
        }
        self.schema.write_text(
            json.dumps({"title": "Jastrow", "schema": {"nodes": [node]}})
        )
        keys = ["א", "א ²", *LETTERS[1:], "תתנא"]
        self.rows = [
            {
                "parent_lexicon": PARENT,
                "rid": f"A{i:05}",
                "headword": key,
                "prev_hw": keys[i - 1] if i else None,
                "next_hw": keys[i + 1] if i + 1 < len(keys) else None,
                "content": {"senses": [{"definition": "test"}]},
            }
            for i, key in enumerate(keys)
        ]

    def run_import(self):
        self.source.write_text("".join(json.dumps(r) + "\n" for r in self.rows))
        return convert(self.source, self.output, self.versions, self.schema)

    def test_entries(self):
        record = self.rows[0]
        record["content"]["senses"] = [
            {
                "grammar": {"verbal_stem": "stem", "binyan_form": ["א"]},
                "senses": [
                    {
                        "definition": '<a data-ref="Example 1">ABC</a> &amp; DEF<script>omit</script>'
                    }
                ],
            }
        ]
        record["refs"] = ["Example 1"]
        record["alt_headwords"] = ["אַ"]
        self.assertEqual(self.run_import(), len(self.rows))
        entries = ET.parse(self.output).findall(".//{*}entry")
        self.assertEqual([e.find(".//{*}orth").text for e in entries[:2]], ["א", "א"])
        self.assertEqual(entries[1].get("n"), "א ²")
        self.assertEqual(entries[0].find(".//{*}def").text, "ABC & DEF")
        self.assertEqual(entries[0].find("{*}note").text, "Example 1")
        self.assertEqual(entries[0].find('.//{*}orth[@type="variant"]').text, "אַ")
        self.assertEqual(entries[0].find(".//{*}gramGrp").text, "stem א")
        with self.assertRaises(FileExistsError):
            self.run_import()

    def test_incomplete(self):
        for i in (0, 7, -1):
            with self.subTest(index=i):
                orig = self.rows.copy()
                self.rows.pop(i)
                with self.assertRaises(ValueError):
                    self.run_import()
                self.assertFalse(self.output.exists())
                self.rows = orig

    def test_cross_reference_and_bare_heading(self):
        self.rows[1]["content"] = {"senses": []}
        self.rows[2]["content"] = {"senses": [{}]}
        head = "ב = א"
        self.rows[1]["next_hw"] = self.rows[3]["prev_hw"] = self.rows[2]["headword"] = head
        self.run_import()
        xml = ET.parse(self.output)
        self.assertEqual(len(xml.findall(".//{*}gap")), 1)
        self.assertEqual(xml.findtext(".//{*}xr"), "= א")
        self.assertEqual(len(xml.findall(".//{*}def")), len(self.rows) - 2)

    def test_homograph_key(self):
        head = "*בָּרָא II"
        self.rows[1]["next_hw"] = self.rows[3]["prev_hw"] = self.rows[2]["headword"] = head
        self.run_import()
        article = ET.parse(self.output).findall(".//{*}entry")[2]
        self.assertEqual(article.findtext(".//{*}orth"), "בָּרָא")
        self.assertEqual(article.findtext(".//{*}gramGrp"), head)

    def test_wrong_edition(self):
        for change in (
            {"license": "CC-BY-NC"},
            {"digitizedBySefaria": False},
            {"versionTitle": "Other"},
        ):
            self.versions.write_text(json.dumps([self.metadata | change]))
            with self.assertRaises(ValueError):
                self.run_import()
            self.assertFalse(self.output.exists())

    def test_mixed_or_invalid(self):
        for change in (
            {"parent_lexicon": "Other"},
            {"rid": "A00001"},
            {"content": {}},
            {"headword": "א"},
            {"content": {"senses": [{"definition": "bad\x00"}]}},
        ):
            orig = self.rows[4]
            self.rows[4] = orig | change
            with self.assertRaises((ValueError, ET.ParseError)):
                self.run_import()
            self.assertFalse(self.output.exists())
            self.rows[4] = orig


if __name__ == "__main__":
    unittest.main()
