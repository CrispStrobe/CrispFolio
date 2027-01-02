import copy,json,unittest
from unittest.mock import patch
from otzar_gap_stage import checked_metadata
from otzar_next_stage import FAMILIES
from otzar_upstream_holds_publish import approved_items,apply
import otzar_opensiddur as osp

class NextTest(unittest.TestCase):
    def test_french_metadata(self):
        title="Jerusalem Talmud Berakhot"
        f=next(f for f in FAMILIES if f[-1]=="fr")
        b=dict(title=title,versionTitle=f[1],language="English")
        v=dict(versionTitle=f[1],language="en",actualLanguage="fr",license="PD",versionSource="https://www.nli.org.il/en/books/example")
        self.assertEqual(checked_metadata(b,[v],{},FAMILIES)[2],"fr")
        for diff in (dict(actualLanguage="en"),dict(license="unknown"),dict(license="CC-BY-ND"),dict(versionSource="https://nli.org.il.example.com"),dict(unreleased=True)):
            with self.assertRaises(ValueError):checked_metadata(b,[v|diff],{},FAMILIES)
        with self.assertRaises(ValueError):checked_metadata(b,[v,v],{},FAMILIES)

    def test_hold_fail_closed_idempotent(self):
        items=approved_items()
        self.assertEqual(len(items),17)
        tables={"variants":{},"sources":{}};manifest={}
        for i in items:
            h,p=i["hold"],i["evidence"];k=p["variant"];sid=k.rsplit("/",1)[0]
            s=dict(licence=h["claimed_licence"],edition=h["version"],url=p["export_url"],credit="test",rights={"pass":True})
            v=dict(path=h["path"],sha256=h["sha256"],source_url=p["export_url"],licence=h["claimed_licence"],credit="test")
            tables["variants"][k]=v;tables["sources"][sid]=s
            manifest[k]={"variant":copy.deepcopy(v),"source":copy.deepcopy(s)}
        original=copy.deepcopy(tables)
        altered=copy.deepcopy(items);altered[0]["hold"]["reason"]="unknown"
        with self.assertRaises(ValueError):apply(tables,manifest,altered)
        self.assertEqual(tables,original)
        k=items[0]["evidence"]["variant"]
        bad=copy.deepcopy(tables);bad["variants"][k]["sha256"]="0"*64
        with self.assertRaises(ValueError):apply(bad,manifest,items)
        apply(tables,manifest,items)
        frozen=copy.deepcopy((tables,manifest))
        apply(tables,manifest,items)
        self.assertEqual((tables,manifest),frozen)
        for k,v in tables["variants"].items():
            self.assertEqual(v["sha256"],original["variants"][k]["sha256"])
            self.assertEqual(v["rights_hold"]["status"],"held")
            self.assertFalse(manifest[k]["source"]["rights"]["pass"])

    def test_opensiddur_structure_and_grant(self):
        note_links="".join(f"<a><sup>[{i}]</sup></a>" for i in range(1,21))
        header="<tr><th>Source (Hebrew)</th><th>Translation (English)</th></tr>"
        cells="<tr><td>אָב"+note_links+"<script>omitted</script></td><td>Example</td></tr>"+"<tr><td>אָב</td><td>Example</td></tr>"*6
        notes="".join(f"<tr><td>{i}</td><td>Note {i}</td></tr>" for i in range(1,21))
        j=dict(post_id=osp.POST,source_link=osp.STABLE,coauthors=[{"name":n} for n in osp.CONTRIBUTORS],title="original Aramaic",tags=["Aramaic"],custom_fields={"open_content_license":[f'<a href="{osp.LICENSE_URI}">CC BY-SA</a>']},content=f"<table>{header}{cells}</table><table>{notes}</table>")
        raw=json.dumps(j).encode()
        with self.assertRaises(ValueError):osp.extract(raw)
        with patch.object(osp,"DIGEST",osp.sha(raw)):
            rows=osp.prepare(raw)
            self.assertEqual([r["reader_passages"] for r,_ in rows],[7,7])
            self.assertEqual([r["tier"] for r,_ in rows],["B","B"])
            self.assertEqual(sum(t.count("footnote-marker") for t in json.loads(rows[0][1])["text"]),20)
            self.assertNotIn(b"omitted",rows[0][1])
        j["custom_fields"]["open_content_license"]=[]
        raw=json.dumps(j).encode()
        with patch.object(osp,"DIGEST",osp.sha(raw)):
            with self.assertRaises(ValueError):osp.extract(raw)
