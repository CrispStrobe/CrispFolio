import json, tempfile, unittest
from pathlib import Path
from dcgas_full import inspect, group, repaired, rawjson, sha, RIGHTS, source_id
from dcgas_full_reader import build_row, materialize

HEADER=b'''<?xml version="1.0" encoding="utf-8"?><TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><fileDesc><titleStmt><title>De anima</title><author>Aristotle</author><respStmt><resp>transcription</resp><name>Test editor</name></respStmt></titleStmt><publicationStmt><distributor>A Digital Corpus for Graeco-Arabic Studies (DCGAS)</distributor><availability><licence target="https://creativecommons.org/licenses/by-sa/4.0/">CC BY-SA</licence></availability><date>2025</date></publicationStmt><sourceDesc><bibl>Verified edition</bibl></sourceDesc></fileDesc></teiHeader>'''
BODY='<text><body><p>λόγος ἀλήθεια λόγος ἀλήθεια</p></body></text></TEI>'.encode()
NAME='arist_deanima-orig-gr1.xml'

def header(raw=HEADER):return {'header_sha256':sha(raw),'author':'Aristotle','title':'De anima'}

class FullDcgTests(unittest.TestCase):
    def test_strict_identity_rights_and_script(self):
        data=HEADER+BODY; m=inspect(NAME,data,header())
        self.assertEqual((m['language'],m['tier'],m['sha256']),('grc','B',sha(data)))
        self.assertEqual(group('nicdam.deplantis-transl-ar1.xml'),('nicdam-deplantis','transl','ar'))
        self.assertEqual(group('ibnzurah_gal_deelem-summ_fusul-ar1.xml'),('ibnzurah-gal-deelem-summ-fusul','summ_fusul','ar'))
        self.assertEqual(source_id('gal_devenarterdissect.orig-gr1.xml'),'dcgas-2025-gal-devenarterdissect-orig-gr1')
        with self.assertRaises(ValueError):inspect(NAME,data,header(b'wrong'))
        altered=HEADER.replace(b'/by-sa/4.0/',b'/by-nd/4.0/')
        with self.assertRaises(ValueError):inspect(NAME,altered+BODY,header(altered))
        with self.assertRaises(ValueError):inspect(NAME,HEADER+b'<text><body><p>the wrong script</p></body></text></TEI>',header())
        with self.assertRaises(ValueError):inspect(NAME,b'<!DOCTYPE TEI>'+data,header())

    def test_reviewed_tag_repair(self):
        raw=b'<TEI><text><body><div1 type="sentence" n="0"><head>head</head>\n\t\t\t<div1 type="sentence" n="1">text</div1></body></text></TEI>'
        fixed=repaired('anon_gal_detemp-summ_jumal-ar1.xml',raw)
        self.assertEqual(fixed,raw.replace(b'</head>\n',b'</head>\n\t\t\t</div1>\n',1))
        self.assertEqual(repaired('other.xml',raw),raw)
        with self.assertRaises(ValueError):repaired('anon_gal_detemp-summ_jumal-ar1.xml',b'<TEI/>')

    def test_reader_requires_exact_catalogue_and_tier(self):
        v=dict(id='aristotle/da/dcgas-2025-arist-deanima-orig-gr1/grc-tei',source='dcgas-2025-arist-deanima-orig-gr1',path='authors/aristotle/works/da/dcgas-2025-arist-deanima-orig-gr1/grc-tei.xml',language='grc',licence='CC-BY-SA-4.0',tier='B',sha256='a'*64,bytes=100,credit='Test edition',source_url='https://example.org',notes='Source')
        rec=dict(authors={'name':'Aristotle'},works={'title':'De anima'},sources={'publisher':'DCGAS','year':'2025','relationship':'orig','title':'De anima','bibliography':'Test edition','licence':v['licence'],'tier':v['tier']},variants=v)
        self.assertEqual(build_row(rec,'b'*40)[0],'dcgas.'+v['source'])
        wrong=dict(rec,variants=dict(v,tier='A'))
        with self.assertRaises(ValueError):build_row(wrong,'b'*40)
        with tempfile.TemporaryDirectory() as d:
            p=Path(d);(p/'tool').mkdir();rc=p/'receipt.json';cat=p/'variants.jsonl';cv=p/'coverage.jsonl';rc.write_bytes(rawjson({'records':[rec]}));cat.write_bytes(rawjson(v));cv.write_text('')
            self.assertEqual(materialize(rc,'b'*40,cat,cv,p),1)
            cat.write_bytes(rawjson(dict(v,bytes=99)))
            with self.assertRaises(ValueError):materialize(rc,'b'*40,cat,cv,p)

if __name__=='__main__':unittest.main()
