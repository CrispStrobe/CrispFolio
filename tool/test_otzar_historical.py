import json
import unittest
from pathlib import Path
from otzar_gap_stage import checked_metadata
from otzar_historical_stage import FAMILIES
from otzar_publish import validate

class HistoricalTest(unittest.TestCase):
    def test_exact_historical_grant_and_language(self):
        title="Melammed Lehoil Part I"
        v=dict(versionTitle="Frankfurt am Main, 1926-1932", language="he", actualLanguage="he", license="Public Domain",versionSource="https://www.nli.org.il/he/books/example")
        b=dict(title=title,versionTitle=v["versionTitle"],language="Hebrew")
        i=dict(authors=["david-zvi-hoffmann"])
        checked_metadata(b,[v],i,FAMILIES)
        for override in (dict(license="unknown"),dict(license="CC-BY-NC"),dict(actualLanguage="en"),dict(versionNotes="OCR"),dict(unreleased=True),dict(versionSource="https://nli.org.il.example.org")):
            with self.assertRaises(ValueError):
                checked_metadata(b,[v|override],i,FAMILIES)
        with self.assertRaises(ValueError):
            checked_metadata(b,[v],dict(authors=[]),FAMILIES)

    def test_registry_receipt_inputs(self):
        root=Path(__file__).parent
        rows=json.loads((root/"otzar_historical_editions.json").read_bytes())["works"]
        self.assertEqual(len(rows),34)
        self.assertEqual(len({r["id"] for r in rows}),34)
        self.assertEqual(sum(r["reader_passages"] for r in rows),60845)
        for r in rows:
            validate(r)
            self.assertEqual(r["tier"],"A")
            if r["version"]=="Sefaria Responsa Anthology":
                self.assertIn("not a complete",r["scope"])
            if r["title"].startswith("Hasagot HaRa'avad"):
                self.assertIn("Partial",r["scope"])
            if r["title"]=="Teshuvot haRashba part I":
                self.assertIn("Fragment",r["scope"])
        decisions=json.loads((root/"otzar_historical_audit.json").read_bytes())["decisions"]
        self.assertEqual(sum(d["status"]=="staged" for d in decisions),34)
        self.assertEqual(sum(d["status"]=="held" for d in decisions),10)
