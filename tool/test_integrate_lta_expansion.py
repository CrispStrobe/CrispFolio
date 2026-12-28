import copy
import hashlib
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from integrate_lta_expansion import make_pins
from mirror_medieval_texts import snapshot


class ReceiptTests(unittest.TestCase):
    def setUp(self):
        self.rev="a"*40
        self.audit={"editions":[
            dict(id="1_test",author_id="auctor",work_id="work",decision="publish-tier-b",
                 author="Auctor",title="Work",edition="1890",record="https://lta.bbaw.de/text/show/1_test",
                 source_url="https://lta.bbaw.de/text/xml/1_test",bytes=3,sha256=hashlib.sha256(b"xml").hexdigest()),
            dict(id="2_held",decision="hold-upstream-rights")
        ]}
        e=self.audit["editions"][0]
        self.receipt=dict(registry=self.audit,published=[dict(path="authors/auctor/works/work/lta-1-test/la-tei.xml",
            bytes=e["bytes"],sha256=e["sha256"],language="la",licence="CC-BY-NC-4.0",tier="B",
            source_url=e["source_url"],format="xml",quality="annotated-edition-tei",credit="credit",notes="note")])

    def pins(self,receipt):
        raw=json.dumps(receipt).encode()
        return make_pins(self.rev,"audit/"+snapshot(raw),raw,self.audit)

    def test_exact_receipt(self):
        pins=self.pins(self.receipt)
        self.assertEqual(len(pins["files"]),1)
        self.assertEqual(pins["files"][0]["id"],"lta-annotated.1-test")

    def test_generator_flag_only_for_verified_pin_manifest(self):
        import generate_works as generator
        pins=self.pins(self.receipt)
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp)
            (root/"tool").mkdir()
            out=root/"works"
            out.mkdir()
            (root/"tool/medieval_lta_expansion_published.json").write_text(json.dumps(pins))
            (root/"tool/medieval_lta_expansion_audit.json").write_text(json.dumps(self.audit))
            with patch.object(generator,"HERE",str(root)), patch.object(generator,"OUT",str(out)+"/"), \
                    patch.object(generator,"COLLECTIONS",{"lta-annotated":generator.lta_annotated}):
                rows=list(generator.lta_annotated())
                self.assertEqual(len(rows),1)
                self.assertIn(self.rev,rows[0][6])
                generator.write("lta-annotated",rows)
                generator.write_library()
                self.assertIn("const hasLtaExpansion = true;",(out/"works.dart").read_text())
                # A partial manifest cannot be used to generate a catalogue.
                pins["files"]=[]
                (root/"tool/medieval_lta_expansion_published.json").write_text(json.dumps(pins))
                with self.assertRaisesRegex(ValueError,"Incomplete"):
                    list(generator.lta_annotated())

    def test_incomplete_or_wrong_receipts_rejected(self):
        incomplete=dict(registry=self.audit,published=[])
        with self.assertRaises(ValueError):
            self.pins(incomplete)
        for key,value in (("tier","A"),("sha256","0"*64),("licence","CC-BY-ND-4.0"),
                          ("path","unexpected.xml"),("source_url","https://example.org/")):
            bad=copy.deepcopy(self.receipt)
            bad["published"][0][key]=value
            with self.assertRaises(ValueError):
                self.pins(bad)
        duplicate=copy.deepcopy(self.receipt)
        duplicate["published"].append(duplicate["published"][0])
        with self.assertRaises(ValueError):
            self.pins(duplicate)
        raw=json.dumps(self.receipt).encode()
        with self.assertRaises(ValueError):
            make_pins("main","audit/"+snapshot(raw),raw,self.audit)


if __name__=="__main__":
    unittest.main()
