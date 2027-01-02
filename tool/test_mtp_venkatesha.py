"""Offline checks for the independently acquired Ambuda TEI batch."""
import json
from pathlib import Path
import tempfile
import unittest
import zipfile

from mirror_dcgas_arabic import merge
from mirror_mtp_venkatesha import (
    REGISTRY, PIN, PREFIX, EDITIONS, AUTHOR, ORIGINAL, NOTICE, PROOF, prepare, record, restore,
    rows, sha, validate, verify,
)


def repin(r, raw):
    digest = sha(raw)
    source = "ambuda-"+digest[:12]
    return dict(r, bytes=len(raw), sha256=digest, source_id=source,
                path=r["path"].replace(r["source_id"], source))


def fixture():
    r = json.loads(REGISTRY.read_bytes())["works"][1]
    title, editor, publisher, _ = EDITIONS[r["print_year"]]
    groups = []
    for i in range(1,12):
        number = str(i).translate(str.maketrans("0123456789","०१२३४५६७८९")) if i != 11 else ""
        lines = "<l>राम</l>"*(3 if i != 11 else 1)
        groups.append(f'<lg n="{i}">{lines}<l>राम ॥ {number} ॥</l></lg>')
    raw = f"""<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><fileDesc>
    <titleStmt><title type="main">{r['original_title']}</title><author>{ORIGINAL}</author>
      <principal>Arun Prasad</principal><respStmt><persName>Arun Prasad</persName></respStmt></titleStmt>
    <publicationStmt><authority>Ambuda (https://ambuda.org)</authority>
      <availability><p>{NOTICE}</p></availability><date>{r['issued']}</date></publicationStmt>
    <notesStmt><note>{PROOF}</note></notesStmt>
    <sourceDesc><bibl><title>{title}</title><editor>{editor}</editor>
      <publisher>{publisher}</publisher><date>{r['print_year']}</date></bibl></sourceDesc>
    </fileDesc></teiHeader><text xml:id="{r['work_id']}" xml:lang="sa">
    <body>{''.join(groups)}<trailer>{r['original_title']}</trailer></body></text></TEI>""".encode()
    return repin(r, raw), raw


class TestMtpVenkatesha(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        self.root = Path(temp.name)
        self.stage = self.root/"stage"
        self.r, self.raw = fixture()
        r = self.r
        self.reg = dict(batch=PREFIX, works=[r])
        self.registry = self.root/REGISTRY.name
        self.registry.write_text(json.dumps(self.reg))
        self.info = dict(slug=r["work_id"], license="CC0 1.0", language="sa", status="p1",
                         author=dict(name=ORIGINAL, slug=AUTHOR), title=r["original_title"], source=dict(publication_year=r["print_year"],
                         publisher=EDITIONS[r["print_year"]][2]))
        self.meta = self.root/"metadata.json"
        self.meta.write_text(json.dumps(dict(texts=[self.info])))
        with zipfile.ZipFile(self.root/"ambuda-xml.zip", "w") as archive:
            archive.writestr(r["file"], self.raw)
            archive.writestr("../ignore.xml", b"unreviewed")

    def test_inventory(self):
        works = json.loads(REGISTRY.read_bytes())["works"]
        self.assertEqual(len(works), 4)
        self.assertEqual(len({record(r)["variants"]["path"] for r in works}), 4)
        self.assertEqual(sum(r["bytes"] for r in works), 38404)

    def test_reject_licence_and_edition_even_when_repinned(self):
        validate(self.r, self.raw)
        for a,b in [(b"CC0 1.0", b"changed"), (b"Arun Prasad", b"unknown"),
                    (b"</lg><trailer>", b"</lg><note/><trailer>"),
                    (b'lang="sa"', b'lang="en"'), (b"1943", b"2024"),
                    (b'n="7"', b'n="8"'), ("४".encode(), "५".encode())]:
            raw = self.raw.replace(a,b)
            with self.assertRaises(ValueError):
                validate(repin(self.r, raw), raw)
        with self.assertRaises(ValueError):
            record(dict(self.r, file="../bad.xml"))
        with self.assertRaises(ValueError):
            validate(self.r, self.raw+b" ")

    def test_metadata_fail_closed(self):
        for info in (dict(self.info, license=None), dict(self.info, status=None),
                     dict(self.info, source={}), dict(self.info, author=None), dict(self.info, title="mismatch")):
            self.meta.write_text(json.dumps(dict(texts=[info])))
            with self.assertRaises(ValueError):
                prepare(self.reg, self.stage, self.root)
            self.assertFalse(self.stage.exists())

    def test_only_selected_members_and_immutable_audit(self):
        tables = {t:{} for t in ("authors","works","sources","variants")}
        self.assertEqual(restore(self.stage, tables, self.registry), 0)
        records = prepare(self.reg, self.stage, self.root)
        self.assertEqual(list(self.stage.rglob("*.xml")), [self.stage/self.r["path"]])
        self.assertFalse((self.root/"ignore.xml").exists())
        with self.assertRaises(ValueError):
            restore(self.stage, tables, self.registry)
        raw = self.registry.read_bytes()
        audit = self.stage/"audit"/(PREFIX+"-"+sha(raw)+".json")
        audit.parent.mkdir()
        audit.write_bytes(raw)
        self.assertEqual(restore(self.stage, tables, self.registry), 1)
        manifest = {}
        merge(tables, manifest, records)
        tables["manifest"] = manifest
        for t, values in tables.items():
            path = self.stage/("manifest.jsonl" if t == "manifest" else f"catalog/{t}.jsonl")
            path.parent.mkdir(exist_ok=True)
            path.write_text("".join(json.dumps(v)+"\n" for v in values.values()))
        read = lambda path: (self.stage/path).read_bytes()
        self.assertEqual(verify(self.registry, read), 1)
        (self.stage/self.r["path"]).write_bytes(b"changed")
        with self.assertRaises(ValueError):
            prepare(self.reg, self.stage, self.root)
        with self.assertRaises(ValueError):
            verify(self.registry, read)

    def test_receipt(self):
        self.assertEqual(list(rows(self.root)), [])
        receipt = dict(hf_revision="a"*40, registry_sha256=sha(self.registry.read_bytes()), witnesses=0)
        pin = self.root/PIN.name
        pin.write_text(json.dumps(receipt))
        with self.assertRaises(ValueError):
            list(rows(self.root))
        pin.write_text(json.dumps(dict(receipt, witnesses=1)))
        row, = rows(self.root)
        self.assertEqual(row[1], "sa")
        self.assertEqual(row[7], "CC0-1.0")
        self.assertEqual(len(row), 15)
        self.assertIn(self.r["sha256"], row[6])


if __name__ == "__main__":
    unittest.main()
