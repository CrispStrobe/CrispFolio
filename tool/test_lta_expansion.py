import copy
import json
from pathlib import Path
import tempfile
import unittest

from mirror_lta_expansion import audit, inspect, rows_from, REGISTRY

TEI = b'''<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><fileDesc>
<titleStmt><title type="main">De fide</title><author ref="urn:author">Author<persName xml:lang="la">Auctor</persName></author></titleStmt>
<publicationStmt><availability><licence target="https://creativecommons.org/licenses/by-nc/4.0/">CC BY-NC 4.0</licence></availability></publicationStmt>
<sourceDesc><biblStruct type="edition"><monogr><title type="short">Edition (1890)</title></monogr></biblStruct></sourceDesc></fileDesc>
<encodingDesc><editorialDecl><p>Analytical reading</p></editorialDecl></encodingDesc>
<profileDesc><textClass><classCode scheme="https://lta.bbaw.de/schemes/LTA_Export">true</classCode></textClass><langUsage><language ident="la">Latin</language></langUsage></profileDesc></teiHeader>
<text><body><p><w info="fides@NN" status="lta-unique-wf">fides</w> <w status="lta-multiple-super-lemmata" info="ago@V">agit</w><w status="lta-multiple-wfs-unique-lemma" info="deus@NN">deo</w></p></body></text></TEI>'''


class LtaExpansionTests(unittest.TestCase):
    def test_header_and_counts(self):
        info = inspect(TEI)
        self.assertEqual(info["licence"],"CC-BY-NC-4.0")
        self.assertEqual(info["author"],"Auctor")
        self.assertEqual(info["words"],3)
        self.assertEqual(info["candidate_lemmas"],2)
        for raw in (TEI.replace(b'by-nc/4.0',b'by-nd/4.0'),TEI.replace(b'>true<',b'>false<'),
                    TEI.replace(b'ident="la"',b'ident="de"'),b'<!DOCTYPE x>'+TEI):
            with self.assertRaises((ValueError, StopIteration)):
                inspect(raw)

    def test_audit_and_immutable_replication(self):
        candidate = dict(id="123_abc",author="Auctor",author_id="auctor",title="De fide",
                         record="https://lta.bbaw.de/text/show/123_abc")
        with tempfile.TemporaryDirectory() as tmp:
            directory=Path(tmp)
            path=directory/"123_abc.xml"
            path.write_bytes(TEI)
            reg=audit([candidate],directory,None)
            rows=list(rows_from(reg,directory))
            self.assertEqual(len(rows),1)
            self.assertEqual(rows[0][1]["tier"],"B")
            self.assertEqual(rows[0][2],TEI)
            path.write_bytes(TEI+b" ")
            with self.assertRaisesRegex(ValueError,"changed"):
                list(rows_from(reg,directory))
            path.write_bytes(TEI)
            existing=directory/"existing.jsonl"
            existing.write_text(json.dumps({"sha256": reg["editions"][0]["sha256"]})+"\n")
            self.assertEqual(audit([candidate],directory,existing)["editions"][0]["decision"],"duplicate-bytes")

    def test_reviewed_registry_excludes_upstream_conflicts(self):
        reg=json.loads(REGISTRY.read_text())
        held=[e for e in reg["editions"] if e["decision"]=="hold-upstream-rights"]
        self.assertEqual({e["id"] for e in held},{"50508_al_inpol","50509_aq_sente","5905_aq_dereg"})
        self.assertEqual(sum(e["decision"]=="publish-tier-b" for e in reg["editions"]),49)
        bad=copy.deepcopy(held[0])
        bad["decision"]="publish-tier-b"
        with self.assertRaisesRegex(ValueError,"unapproved"):
            list(rows_from({"editions":[bad]}))


if __name__=="__main__":
    unittest.main()
