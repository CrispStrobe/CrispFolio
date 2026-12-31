"""Offline and optional staged checks for the independently acquired English text."""
import json
import os
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import mirror_mtp_cowell as c


class Cowell(unittest.TestCase):
    def test_rights_and_source_identity(self):
        r, = json.loads(c.REG.read_bytes())["works"]
        rec = c.record(r)
        self.assertEqual(rec["variants"]["tier"], "B")
        self.assertEqual(rec["sources"]["rights"]["evidence"], c.RIGHTS)
        self.assertEqual(rec["variants"]["licence"], "CC-BY-SA-3.0")
        self.assertIn("Ānandajoti Bhikkhu", rec["variants"]["credit"])
        self.assertEqual(sum(c.LENGTHS), 1037)
        self.assertEqual(r["links"], 1009)
        with self.assertRaises(ValueError):
            c.extract(b"changed EPUB", b"")
        with self.assertRaises(ValueError):
            c.check(r, b"wrong bytes")

    def test_sanskrit_edition_has_separate_identity_and_credit(self):
        r, = json.loads(c.SA_REG.read_bytes())["works"]
        rec = c.record(r)
        self.assertEqual(rec["variants"]["language"], "sa")
        self.assertIn("Peter Schreiner", rec["variants"]["credit"])
        self.assertEqual(rec["sources"]["collection"], c.SA_PREFIX)
        self.assertEqual(rec["variants"]["tier"], "B")
        self.assertTrue(rec["variants"]["path"].endswith("/sa-tei.xml"))
        with self.assertRaises(ValueError):
            c.record(dict(r, language="fr"))
        with self.assertRaises(ValueError):
            c.check(r, b"wrong bytes")

    def test_unverified_file_cannot_enter_reader(self):
        with tempfile.TemporaryDirectory() as d:
            pin = Path(d)/"pin.json"
            with patch.object(c, "PIN", pin), patch.object(c, "SA_PIN", pin):
                self.assertEqual(list(c.rows()), [])
                pin.write_text(json.dumps(dict(hf_revision="main",registry_sha256=c.sha(c.REG.read_bytes()))))
                with self.assertRaises(ValueError):
                    list(c.rows())

    @unittest.skipUnless(os.environ.get("FOLIO_BUDDHACARITA_STAGE"), "requires staged downloads")
    def test_rebuild_keeps_three_editions(self):
        import mirror_mtp_sarit as sarit
        from shutil import copyfile
        origin = Path(os.environ["FOLIO_BUDDHACARITA_STAGE"])
        with tempfile.TemporaryDirectory() as d:
            stage = Path(d)
            (stage/"audit").mkdir()
            tables = {k:{} for k in ("authors","works","sources","variants")}
            for module, registry, prefix in ((sarit, sarit.SECOND, sarit.SECOND_PREFIX),
                                              (c, c.REG, c.PREFIX), (c, c.SA_REG, c.SA_PREFIX)):
                raw = registry.read_bytes()
                r, = json.loads(raw)["works"]
                path = module.record(r)["variants"]["path"]
                (stage/path).parent.mkdir(parents=True,exist_ok=True)
                copyfile(origin/path,stage/path)
                with self.assertRaises((ValueError, FileNotFoundError)):
                    module.restore(stage, tables)
                (stage/"audit"/(prefix+"-"+c.sha(raw)+".json")).write_bytes(raw)
                self.assertEqual(module.restore(stage,tables),2 if registry == c.SA_REG else 1)
            self.assertEqual(len(tables["works"]),1)
            self.assertEqual(len(tables["sources"]),3)
            self.assertEqual({v["language"] for v in tables["variants"].values()}, {"sa","en"})
