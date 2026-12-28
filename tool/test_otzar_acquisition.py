import io, json, unittest, zipfile, tempfile
from pathlib import Path
from otzar_acquire import safe_pages, pair_info, marks, dicta_payload, sha
from otzar_publish import validate, records, merge, TABLES
from otzar_index import rows as index_rows
from otzar_alignment import reference_paths,schema_sig

class OtzarTest(unittest.TestCase):
    def archive(self, files):
        s=io.BytesIO()
        with zipfile.ZipFile(s,"w") as z:
            for n,t in files:z.writestr(n,t)
        return s.getvalue()

    def test_bad_archive(self):
        for name in ("../book-001.txt","book-001.exe","other-001.txt"):
            with self.assertRaises(ValueError):safe_pages(self.archive([(name,"אב")]),"book",False)

    def test_missing_and_identity(self):
        a=safe_pages(self.archive([("book-003.txt","אב"),("book-005.txt","גד")]),"book",False)
        b=safe_pages(self.archive([("book-003__nikud_meteg.txt","אָב"),("book-005__nikud_meteg.txt","גָד")]),"book",True)
        x=pair_info(a,b)
        self.assertEqual(x["missing_page_numbers"],[1,2,4])
        self.assertEqual(x["equal_hebrew_letter_pages"],2)
        with self.assertRaises(ValueError):pair_info(a,{3:"אב"})
        row=dict(provider_id="book",pointed=False,title="Book",heTitle="ספר",version="old")
        data,_=dicta_payload(row,self.archive([("book-003.txt","אב")]))
        self.assertEqual(json.loads(data)["text"],["","","אב"])

    def test_vowels_not_cantillation_or_meteg(self):
        a=marks(["אָב אַב אב אֽב א֑ב אּב"])
        self.assertEqual((a["hebrew_script_words"],a["marked_vowel_words"],a["meteg_words"],a["cantillation_words"]),(6,2,1,1))

    def test_reader_receipt(self):
        raw=Path(__file__).with_name("otzar_editions.json").read_bytes()
        count=len(json.loads(raw)["works"])
        with tempfile.TemporaryDirectory() as d:
            root=Path(d);(root/"otzar_editions.json").write_bytes(raw)
            self.assertEqual(list(index_rows("otzar-etext-a",root)),[])
            receipt={"revision":"a"*40,"registry_sha256":sha(raw),"verified_files":count+6}
            (root/"otzar_revision.json").write_text(json.dumps(receipt))
            out=list(index_rows("otzar-etext-a",root))+list(index_rows("otzar-etext-b",root))+list(index_rows("otzar-dicta",root))
            self.assertEqual(len(out),count)
            self.assertTrue(all(x[6].split("|")[1]=="a"*40 for x in out))
            receipt["registry_sha256"]="0"*64
            (root/"otzar_revision.json").write_text(json.dumps(receipt))
            with self.assertRaises(ValueError):list(index_rows("otzar-etext-a",root))

    def test_registry_and_pair_catalog(self):
        rows=json.loads(Path(__file__).with_name("otzar_editions.json").read_text())["works"]
        tables={t:{} for t in TABLES};manifest={}
        for r in rows:validate(r)
        merge(tables,manifest,rows)
        self.assertEqual(len(manifest),len(rows))
        merge(tables,manifest,rows)
        self.assertEqual(len(manifest),len(rows))
        r=next(r for r in rows if r["provider"]=="dicta")
        with self.assertRaises(ValueError):validate(dict(r,tier="A"))
        with self.assertRaises(ValueError):validate(dict(r,path="../bad"))
        with self.assertRaises(ValueError):merge(tables,manifest,[dict(r,sha256="0"*64)])

    def test_incremental_receipts_preserve_first_pin(self):
        primary=Path(__file__).with_name("otzar_editions.json").read_bytes()
        data=json.loads(primary)
        first=data["works"][0]
        second=dict(first,id=first["id"]+"-alternate",path=first["path"].replace(".json","-alternate.json"))
        raw=json.dumps({"schema":1,"works":[second]}).encode()
        with tempfile.TemporaryDirectory() as d:
            root=Path(d)
            for name,registry in [("otzar",primary),("otzar_followup",raw)]:
                (root/(name+"_editions.json")).write_bytes(registry)
            def pin(name,registry,rev):
                (root/(name+"_revision.json")).write_text(json.dumps({
                    "revision":rev,"registry_sha256":sha(registry),
                    "verified_files":len(json.loads(registry)["works"])+6}))
            pin("otzar",primary,"a"*40)
            before=list(index_rows("otzar-etext-a",root))
            self.assertTrue(before)
            pin("otzar_followup",raw,"b"*40)
            after=list(index_rows("otzar-etext-a",root))
            self.assertEqual(after[:-1],before)
            self.assertEqual(after[-1][6].split("|")[1],"b"*40)
            (root/"otzar_followup_editions.json").write_bytes(primary)
            pin("otzar_followup",primary,"b"*40)
            with self.assertRaises(ValueError):list(index_rows("otzar-etext-a",root))

    def test_reference_audit_preserves_empty_slots_and_node_keys(self):
        self.assertEqual(list(reference_paths({"Intro":["", "text"],"Body":[["<i></i>","x"],["y"]]})),
                         [("Intro",2),("Body",1,2),("Body",2,1)])
        self.assertNotEqual(schema_sig({"sectionNames":["Chapter","Verse"]}),
                            schema_sig({"sectionNames":["Chapter","Comment"]}))

if __name__=="__main__":unittest.main()
