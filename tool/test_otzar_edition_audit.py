import json,tempfile,unittest
from pathlib import Path
from otzar_acquire import registered_source_paths
from otzar_edition_audit import exact_version,review_status

class EditionAuditTest(unittest.TestCase):
    def test_only_pinned_source_reserves_path(self):
        base="https://storage.googleapis.com/sefaria-export/json/"
        with tempfile.TemporaryDirectory() as d:
            root=Path(d)/"editions.json"
            root.write_text(json.dumps({"works":[
                {"source_url":base+"A.json","path":"authors/a/works/a/e/he-json.json","sha256":"a"*64,"bytes":42},
                {"source_url":base+"B.json","status":"held","sha256":"b"*64,"bytes":42},
                {"source_url":base+"D.json","path":"authors/a/works/d/e/he-json.json","sha256":"bad","bytes":42},
            ],"unacquired":[{"source_url":base+"C.json"}]}))
            self.assertEqual(registered_source_paths([root]),{"A.json"})
    def test_exact_version_and_language(self):
        b={"language":"Hebrew","versionTitle":"X"}
        v={"language":"he","versionTitle":"X"}
        self.assertEqual(exact_version(b,[v,{"language":"en","versionTitle":"X"}]),[v])
        self.assertEqual(len(exact_version(b,[v,v])),2)
    def test_licence_and_precedence(self):
        url="https://storage.googleapis.com/sefaria-export/json/A.json"
        def status(lic,source="",lang="he",remote=set(),pending=set(),local=set()):
            return review_status({"license":lic,"versionSource":source,"actualLanguage":lang},url,remote,local,pending)
        self.assertEqual(status("unknown"),"held: unknown or unapproved rights")
        self.assertEqual(status("Public Domain","https://he.wikisource.org/wiki/X"),"held: source share-alike conflicts with PD label")
        self.assertEqual(status("CC-BY-SA"),"candidate: edition-specific Tier B")
        self.assertEqual(status("CC-BY-NC"),"candidate: edition-specific Tier B")
        self.assertEqual(status("Public Domain",lang="jrb"),"candidate: edition-specific Tier A")
        self.assertEqual(status("Public Domain",remote={"A.json"}),"existing exact HF edition")
        self.assertEqual(status("Public Domain",pending={"A.json"}),"reserved in pending TC registry")
        self.assertEqual(status("Public Domain",local={"A.json"}),"reserved in pending/published OTZ registry")
if __name__=="__main__":unittest.main()
