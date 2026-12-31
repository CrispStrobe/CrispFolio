import copy,json,tempfile,unittest
from pathlib import Path
from otzar_acquire import sha,dump
from otzar_bundle import exact_existing,apply_rights_holds,write_receipts,BATCHES,ROOT

class BundleTest(unittest.TestCase):
    def exact_fixture(self,root):
        rec=copy.deepcopy(json.loads((ROOT/"otzar_rabbinic_editions.json").read_bytes())["reconciled_exact"][0])
        r=rec["row"];raw=b"exact independently checked text";r.update(sha256=sha(raw),bytes=len(raw))
        k=rec["existing_id"];sid=k.rsplit("/",1)[0]
        v={f:r[f] for f in ("sha256","bytes","source_url","licence","tier","language","work")}
        v.update(path=rec["existing_path"],author=rec["existing_author"],id=k)
        s=dict(id=sid,licence=r["licence"],edition=r["version"],source_author_topics=r["source_author_topics"],rights={"pass":True})
        tables={"variants":{k:v},"sources":{sid:s}}
        manifest={k:{"variant":copy.deepcopy(v),"source":copy.deepcopy(s)}}
        (root/"judaica_etext_a.g.dart").write_text("\t".join([rec["existing_reader_id"],"he","1","a","b","c","|".join((v["path"],v["sha256"],rec["reader_revision"])),v["licence"]]))
        return rec,tables,manifest,raw
    def test_exact_existing_checks_rights_provenance_and_bytes(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d);rec,tables,manifest,raw=self.exact_fixture(root)
            exact_existing(tables,manifest,rec,lambda _:raw,root)
            with self.assertRaises(ValueError):exact_existing(tables,manifest,rec,lambda _:b"wrong",root)
            for field,value in (("source_url","https://else.invalid"),("licence","CC-BY-SA-4.0"),("sha256","0"*64),("author","different-author")):
                bad=copy.deepcopy(tables);bad["variants"][rec["existing_id"]][field]=value
                with self.assertRaises(ValueError):exact_existing(bad,manifest,rec,lambda _:raw,root)
            bad=copy.deepcopy(tables);bad["sources"][rec["existing_id"].rsplit("/",1)[0]]["rights"]["pass"]=False
            with self.assertRaises(ValueError):exact_existing(bad,manifest,rec,lambda _:raw,root)
            bad=copy.deepcopy(tables);bad["sources"][rec["existing_id"].rsplit("/",1)[0]]["source_author_topics"]=["different"]
            with self.assertRaises(ValueError):exact_existing(bad,manifest,rec,lambda _:raw,root)
    def test_rights_hold_is_pinned_and_idempotent(self):
        h=next(h for h in json.loads((ROOT/"judaica_rights_holds.json").read_bytes())["items"] if h["kind"]=="pinned")
        k="a/b/c/he-json";v=dict(id=k,path=h["path"],sha256=h["sha256"],licence=h["claimed_licence"],credit=h["source"],tier="A")
        s=dict(id="a/b/c",licence=h["claimed_licence"],rights={"pass":True,"label":"Public Domain"})
        tables={"variants":{k:v},"sources":{s["id"]:s}};manifest={k:{"variant":copy.deepcopy(v),"source":copy.deepcopy(s)}}
        before=copy.deepcopy(v)
        apply_rights_holds(tables,manifest,{"items":[h]});assert s["rights"]["pass"] is False
        for key in before:self.assertEqual(v[key],before[key])
        self.assertEqual(v["rights_hold"]["status"],"held")
        snap=copy.deepcopy((tables,manifest));apply_rights_holds(tables,manifest,{"items":[h]});self.assertEqual((tables,manifest),snap)
        bad=dict(h,sha256="0"*64)
        with self.assertRaises(ValueError):apply_rights_holds(tables,manifest,{"items":[bad]})
    def test_legacy_provenance_requires_exact_catalog_identity(self):
        h=next(h for h in json.loads((ROOT/"judaica_rights_holds.json").read_bytes())["items"] if h.get("legacy_catalog_source"))
        k="a/b/c/he-json"
        v=dict(id=k,path=h["path"],sha256=h["sha256"],licence=h["claimed_licence"],credit=h["legacy_credit"],source_url=h["legacy_catalog_source"])
        s=dict(id="a/b/c",licence=h["claimed_licence"],rights={"pass":True},url=h["legacy_catalog_source"],credit=h["legacy_credit"],edition=h["version"])
        tables={"variants":{k:v},"sources":{s["id"]:s}}
        manifest={k:{"variant":copy.deepcopy(v),"source":copy.deepcopy(s)}}
        apply_rights_holds(tables,manifest,{"items":[h]})
        self.assertFalse(s["rights"]["pass"])
        for f in ("legacy_catalog_source","legacy_credit","provenance_evidence"):
            with self.assertRaises(ValueError):apply_rights_holds(tables,manifest,{"items":[dict(h,**{f:""})]})
    def test_independent_receipts_only_after_complete_bundle(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d);regs=[]
            for name in BATCHES:
                r={"works":[{"path":name}]};p=root/(name+".json");p.write_bytes(dump(r));regs.append((name,p,r))
            receipt={"revision":"a"*40,"registry_sha256":"b"*64,"verified_files":9}
            with self.assertRaises(ValueError):write_receipts(regs,root,receipt)
            self.assertFalse(any(root.glob("*_revision.json")))
            receipt["verified_files"]=10
            write_receipts(regs,root,receipt)
            for name,p,_ in regs:
                pin=json.loads((root/(name+"_revision.json")).read_bytes());self.assertEqual(pin["verified_files"],7);self.assertEqual(pin["registry_sha256"],sha(p.read_bytes()))

if __name__=="__main__":unittest.main()
