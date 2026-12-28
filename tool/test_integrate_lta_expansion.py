import copy
import hashlib
import json
import unittest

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
