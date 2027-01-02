import hashlib
import json
from pathlib import Path
import tempfile
import unittest

from mirror_mtp_sarit import REGISTRY, PIN, PREFIX, prepare, record, rows, sha, validate, verify, restore
from mirror_mtp_sarit import SECOND, SECOND_PREFIX, checked_batch
from mirror_dcgas_arabic import merge


def fixture():
    raw = b'<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><fileDesc><publicationStmt><availability><licence target="https://creativecommons.org/licenses/by-sa/3.0/"/></availability></publicationStmt></fileDesc></teiHeader><text xml:lang="sa-Latn"><body><p>test</p></body></text></TEI>'
    r = dict(json.loads(REGISTRY.read_bytes())["works"][0])
    r.update(bytes=len(raw), sha256=sha(raw), paragraphs=1,
             git_blob=hashlib.sha1(f"blob {len(raw)}\0".encode()+raw).hexdigest())
    return r, raw


class TestMtpSarit(unittest.TestCase):
    def test_buddhacarita_is_separately_licensed(self):
        data = json.loads(SECOND.read_bytes())
        self.assertEqual(checked_batch(data), SECOND_PREFIX)
        r, = data["works"]
        row = record(r)
        self.assertEqual(row["variants"]["licence"], "CC-BY-SA-4.0")
        self.assertEqual(row["sources"]["rights"]["uri"], "https://creativecommons.org/licenses/by-sa/4.0/")
        self.assertIn("Peter Schreiner", row["sources"]["credit"])
        with self.assertRaises(ValueError):
            record(dict(r, licence="CC-BY-SA-3.0"))
        with self.assertRaises(ValueError):
            checked_batch(dict(data, works=[r,fixture()[0]]))
        with self.assertRaises(ValueError):
            checked_batch(dict(data, batch=PREFIX))
        with self.assertRaises(ValueError):
            checked_batch(dict(works=[]))

    def test_pins_and_bytes(self):
        r, raw = fixture()
        validate(r, raw)
        with self.assertRaises(ValueError):
            validate(r, raw+b" ")
        with self.assertRaises(ValueError):
            record(dict(r, tier="A"))
        with self.assertRaises(ValueError):
            record(dict(r, source_url="https://example.com/unpinned.xml"))

    def test_source_stage_restore_readback(self):
        r, raw = fixture()
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            cache = root/"cache"
            cache.mkdir()
            (cache/r["file"]).write_bytes(raw)
            registry = root/REGISTRY.name
            reg = {"works":[r]}
            registry.write_text(json.dumps(reg))
            stage = root/"stage"
            records = prepare(reg, stage, cache)
            tables = {t:{} for t in ("authors","works","sources","variants")}
            self.assertRaises(ValueError, restore, stage, tables, registry)
            audit = stage/"audit"/(PREFIX+"-"+sha(registry.read_bytes())+".json")
            audit.parent.mkdir()
            audit.write_bytes(registry.read_bytes())
            self.assertEqual(restore(stage,tables,registry),1)
            manifest = {}
            merge(tables,manifest,records)
            tables["manifest"] = manifest
            for t, values in tables.items():
                p = stage/("manifest.jsonl" if t == "manifest" else f"catalog/{t}.jsonl")
                p.parent.mkdir(exist_ok=True)
                p.write_text("".join(json.dumps(v)+"\n" for v in values.values()))
            self.assertEqual(verify(registry, lambda p:(stage/p).read_bytes()),1)
            (stage/r["path"]).write_bytes(raw+b" ")
            with self.assertRaises(ValueError):
                verify(registry, lambda p:(stage/p).read_bytes())

    def test_reader_gated(self):
        r, raw = fixture()
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            p = root/REGISTRY.name
            p.write_text(json.dumps({"works":[r]}))
            self.assertEqual(list(rows(root)),[])
            (root/PIN.name).write_text(json.dumps({"registry_sha256":"0"*64,"hf_revision":"a"*40}))
            with self.assertRaises(ValueError):
                list(rows(root))
            (root/PIN.name).write_text(json.dumps({"registry_sha256":sha(p.read_bytes()),"hf_revision":"a"*40}))
            row, = rows(root)
            self.assertEqual(row[1],"sa")
            self.assertEqual(row[7],"CC-BY-SA-3.0")
            self.assertIn("a"*40,row[6])


if __name__ == "__main__":
    unittest.main()
