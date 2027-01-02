import json
from pathlib import Path
import tempfile
import unittest
import xml.etree.ElementTree as ET

from mtp_standard_ebooks import REGISTRY, T, tei, validate, sha
from publish_mtp_macaulay import records, rows, PIN


def doc(content):
    return ('<html xmlns="http://www.w3.org/1999/xhtml" xmlns:epub="http://www.idpf.org/2007/ops"><head><title>Test</title></head><body><section>'+content+'</section></body></html>').encode()


class TestMtpMacaulay(unittest.TestCase):
    def test_exact_anchors_and_notes(self):
        reg=json.loads(REGISTRY.read_bytes())
        reg.update(expected_refs=[1]*9,missing_refs=[],expected_notes=1)
        files={"preface.xhtml":doc("<p>Preface.</p>"),
               "endnotes.xhtml":doc('<ol><li id="note-1"><p>Note. <a epub:type="backlink" href="book-1.xhtml#noteref-1">↩</a></p></li></ol>')}
        for i in range(1,10):
            extra='<a epub:type="noteref" href="endnotes.xhtml#note-1">1</a>' if i==1 else ''
            files[f"book-{i}.xhtml"]=doc(f'<p><span id="chapter-{i}-1">1.</span> Text {i}{extra}.</p>')
        raw,stats=tei(reg,files)
        self.assertEqual(stats["canonical_sections"],9)
        self.assertEqual(stats["notes"],1)
        root=ET.fromstring(raw)
        self.assertEqual(len(list(root.iter(T("note")))),1)
        self.assertNotIn("↩",raw.decode())
        files["book-1.xhtml"]=files["book-1.xhtml"].replace(b"note-1",b"note-2")
        with self.assertRaises(ValueError):
            tei(reg,files)

    def test_receipt_gate_and_variants(self):
        reg=json.loads(REGISTRY.read_bytes())
        rr=list(records(reg))
        self.assertEqual({r["variants"]["format"] for r in rr},{"xml","zip"})
        self.assertEqual({r["variants"]["tier"] for r in rr},{"A"})
        with tempfile.TemporaryDirectory() as d:
            root=Path(d)
            p=root/REGISTRY.name
            p.write_text(json.dumps(reg))
            self.assertEqual(list(rows(root)),[])
            (root/PIN.name).write_text(json.dumps({"registry_sha256":sha(p.read_bytes()),"hf_revision":"a"*40}))
            row,=rows(root)
            self.assertEqual(row[1],"en")
            self.assertIn("en-tei.xml",row[6])
            self.assertNotIn("source-xhtml.zip",row[6])
            with self.assertRaises(ValueError):
                validate(reg["files"][0],b"bad")


if __name__=="__main__":
    unittest.main()
