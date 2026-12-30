import io,json,unittest,zipfile
from pathlib import Path
from xml.etree import ElementTree as ET
from otzar_beeri_odf import embedded,xml_text,file_pin,validate_row,T,O,ITEM,RIGHTS
from otzar_publish import validate
REG=Path(__file__).with_name("otzar_beeri_odf_editions.json")
def odf(content):
    b=io.BytesIO()
    with zipfile.ZipFile(b,"w") as z:
        z.writestr("mimetype","application/vnd.oasis.opendocument.text")
        z.writestr("content.xml",content)
    return b.getvalue()
class BeeriOdfTests(unittest.TestCase):
    def test_native_zip_not_pdf_text(self):
        raw=odf(b"<test/>")
        self.assertEqual(embedded(b"%PDF-1.4 fake stream\n"+raw+b"\n%%EOF"),(raw,b"<test/>"))
        with self.assertRaises(ValueError):embedded(b"%PDF-1.4 corrupt text only")
        with self.assertRaises(ValueError):embedded(raw+raw)
    def test_span_and_space_and_marker(self):
        p=ET.fromstring(f'<p xmlns="{T[1:-1]}" xmlns:t="{T[1:-1]}">מִ< span/> </p>'.replace("< span","<span"))
        self.assertEqual(xml_text(p),"מִ ")
        p=ET.fromstring(f'<p xmlns="{T[1:-1]}" xmlns:t="{T[1:-1]}">מִ<span>לָּה</span><s t:c="2"/>נוֹסֶפֶת<soft-page-break/>!</p>')
        self.assertEqual(xml_text(p),"מִלָּה  נוֹסֶפֶת!")
    def test_file_licence_exact_source(self):
        f={"name":"test.pdf","source":"original","format":"Text PDF","sha1":"a"*40,"size":"10"}
        meta={"metadata":{"identifier":ITEM,"creator":"Rabbi Dan Be'eri","licenseurl":RIGHTS,"description":"hybrid"},"files":[f]}
        self.assertEqual(file_pin(meta,"test.pdf")["sha1"],"a"*40)
        meta["metadata"]["licenseurl"]="https://creativecommons.org/licenses/by-nc/4.0/"
        with self.assertRaises(ValueError):file_pin(meta,"test.pdf")
    def test_registry(self):
        rows=json.loads(REG.read_bytes())["works"]
        self.assertEqual(sum(len(x["source_structure"]["chapter_coverage"]) for x in rows),20)
        for r in rows:
            validate(r);self.assertEqual(r["licence"],"CC-BY-SA-3.0")
            broken=json.loads(json.dumps(r));broken["source_structure"]["chapter_coverage"]=[99]
            with self.assertRaises(ValueError):validate_row(broken)
if __name__=="__main__":unittest.main()
