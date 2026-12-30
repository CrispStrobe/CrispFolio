import json,unittest
from pathlib import Path
from otzar_acquire import index_structure, verified_sefaria
from otzar_gap_stage import checked_metadata
from otzar_publish import records, validate
from otzar_gap_links import compare

class GapTest(unittest.TestCase):
    def test_metadata_strict(self):
        b=dict(title="Brief Commentary on Bava Batra",versionTitle="The Tosefta according to to codex Vienna. Third Augmented Edition, JTS 2001",language="Hebrew")
        v=dict(versionTitle=b["versionTitle"],language="he",actualLanguage="he",license="CC-BY",versionSource="https://www.nli.org.il/he/books/test")
        idx=dict(authors=["saul-lieberman"])
        checked_metadata(b,[v],idx)
        for override in (dict(license="unknown"),dict(license="CC-BY-ND"),dict(unreleased=True),dict(versionSource="https://www.nli.org.il.example.com"),dict(actualLanguage="en"),dict(versionNotes="OCR")):
            with self.assertRaises(ValueError):checked_metadata(b,[v|override],idx)
        with self.assertRaises(ValueError):checked_metadata(b,[v],dict(authors=[]))
        with self.assertRaises(ValueError):checked_metadata(b,[v,v],idx)

    def test_exact_export_schema_and_provenance(self):
        registry=json.loads(Path(__file__).with_name("otzar_gap_editions.json").read_text())
        r=next(r for r in registry["works"] if r["title"].startswith("Brief Commentary"))
        source=dict(title=r["title"],versionTitle=r["version"],language="he",license=r["source_license"],
                    versionSource=r["version_source"],sectionNames=r["source_structure"]["section_names"],text=[[["אב"]]])
        v=dict(versionTitle=r["version"],language="he",actualLanguage="he",license=r["source_license"],
               versionSource=r["version_source"],versionNotes=r["version_notes"])
        verified_sefaria(r,json.dumps(source).encode(),[v])
        for change in (dict(sectionNames=["Daf","Comment"]),dict(versionSource="https://example.com")):
            with self.assertRaises(ValueError):verified_sefaria(r,json.dumps(source|change).encode(),[v])

    def test_structural_metadata_not_alignment(self):
        desc=dict(base_text_titles=["Berakhot"],base_text_mapping=None,schema=dict(key="x",description="irrelevant",nodes=[dict(key="y",addressTypes=["Talmud"],sectionNames=["Daf"])]))
        structure=index_structure(desc)
        self.assertEqual(structure["index_schema"]["nodes"][0]["addressTypes"],["Talmud"])
        self.assertNotIn("description",structure["index_schema"])
        self.assertNotEqual(index_structure(desc|{"base_text_titles":["Shabbat"]}),structure)
        r=next(iter(json.loads(Path(__file__).with_name("otzar_gap_editions.json").read_text())["works"]))
        validate(r)
        rec=records(r|{"reader_passages":1})
        self.assertEqual(rec["variants"]["source_structure"],r["source_structure"])
        self.assertEqual(rec["variants"]["reader_passages"],1)
        self.assertNotIn("alignment",rec["variants"])


    def test_explicit_reference_candidates_preserve_empty_base_slots(self):
        row={"source_structure":{"base_text_mapping":"many_to_one","base_text_titles":["Base"]}}
        base={"title":"Base","sectionNames":["Chapter","Halakhah"],"text":[["אב","","גד"]]}
        comment={"sectionNames":["Chapter","Halakhah","DH"],"text":[[["א","ב"],["ג"],["ד"]]]}
        out=compare(row,comment,base)
        self.assertEqual((out["mapped_candidates"],out["unmatched_comment_segments"],out["matched_base_refs"]),(3,1,2))
        self.assertEqual(out["review_status"],"unreviewed-explicit-address-candidates")
        with self.assertRaises(ValueError):compare(row,comment,base|{"title":"Another edition"})
        with self.assertRaises(ValueError):compare(row,comment,base|{"sectionNames":["Chapter","Verse"]})

    def test_ocr_grant_is_edition_specific(self):
        from otzar_commentary_pd import FAMILIES, REVIEWED
        f=FAMILIES[0]
        title,version,_,_,topics,*_=f
        source,notes=REVIEWED[(title,version)]
        b=dict(title=title,versionTitle=version,language="Hebrew")
        v=dict(versionTitle=version,language="he",actualLanguage="he",license="Public Domain",versionSource=source,versionNotes=notes)
        idx=dict(authors=list(topics))
        checked_metadata(b,[v],idx,FAMILIES,REVIEWED)
        for change in (dict(versionNotes=notes+" Changed"),dict(versionNotes=""),dict(versionSource=source+"1"),dict(license="unknown"),dict(unreleased=True)):
            with self.assertRaises(ValueError):checked_metadata(b,[v|change],idx,FAMILIES,REVIEWED)
        with self.assertRaises(ValueError):checked_metadata(b,[v],idx,FAMILIES)
