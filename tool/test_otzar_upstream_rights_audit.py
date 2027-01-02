import json,unittest
from pathlib import Path
from otzar_upstream_rights_audit import provider,split_path

class UpstreamRightsTest(unittest.TestCase):
    def test_exact_host_boundary(self):
        for u in ("http://www.toratemetfreeware.com/online/a_rights.html","http://www.ateret4u.com/online/x"):
            self.assertEqual(provider(u),"torat-emet")
        self.assertEqual(provider("https://fjms.genizah.org/"),"friedberg")
        for u in ("https://eviltoratemetfreeware.com/","https://fjms.genizah.org.example.com/","https://example.com/"):
            self.assertIsNone(provider(u))
    def test_exact_version_identity(self):
        self.assertEqual(split_path("Halakhah/Tosefta/Test%20title/Hebrew/Test%20edition.json"),("Test title","Test edition"))
    def test_frozen_inventory(self):
        d=json.loads(Path(__file__).with_name("otzar_upstream_rights_audit.json").read_bytes())
        self.assertEqual((len(d["pinned"]),len(d["direct"]),len(d["representative_direct_version_checks"])),(17,277,39))
        self.assertEqual(sum(len(r["source_parts"]) for r in d["direct"]),1297)
        self.assertTrue(all(r["provider"]=="torat-emet" and len(r["reader_ids"])==1 for r in d["pinned"]))
        self.assertTrue(all(x["provider"]=="friedberg" and x["label"]=="Public Domain" for x in d["representative_direct_version_checks"]))

    def test_exact_pinned_reader_quarantine(self):
        from judaica_rights_holds import holds, pinned_held
        root=Path(__file__).parent
        audited=json.loads((root/"otzar_upstream_rights_audit.json").read_bytes())["pinned"]
        mapping=holds(root)
        claimed={r["reader_ids"][0]:r for r in audited}
        held={k:v for k,v in mapping.items() if v.get("provider")=="torat-emet"}
        self.assertEqual(set(held),set(claimed))
        generated=root.parent/"packages/folio_import/lib/src/works"
        def index(col):
            files=list(generated.glob(col+"*.g.dart"))
            self.assertTrue(files)
            return "\n".join(f.read_text() for f in files)
        for k,r in claimed.items():
            self.assertTrue(pinned_held(mapping,k,r))
            with self.assertRaises(ValueError):pinned_held(mapping,k,r|{"sha256":"0"*64})
            col=k.split(".")[0].replace("-","_")
            self.assertFalse(any(l.startswith(k+"\t") for l in index(col).splitlines()))
        new=json.loads((root/"otzar_gap_editions.json").read_bytes())["works"]
        offers=index("otzar_etext_a")
        self.assertTrue(all(("otzar-etext-a."+r["id"]+"\t") in offers and "otzar-etext-a."+r["id"] not in mapping for r in new))
