import copy
import json
from pathlib import Path
import tempfile
import unittest
from mirror_vetera_commentaries import REGISTRY, normalize, inspect, pin, record, restore, sha

class VeteraTest(unittest.TestCase):
    def setUp(self):
        self.reg=json.loads(REGISTRY.read_bytes())
        self.rows=self.reg['works']
    def test_manifest(self):
        self.assertEqual(len(self.rows),40)
        self.assertEqual(sum('reuse' in p for p in self.rows),8)
        self.assertEqual(sum(p['quality']=='historical-human-translation' for p in self.rows),2)
        self.assertEqual(sum(p['quality']=='provisional-ai-translation' for p in self.rows),18)
        groups={}
        for p in self.rows:
            groups.setdefault(p['slug'],{})[p['language']]=p['metrics']['alignment_sha256']
            if 'reuse' not in p:
                r=record(p)
                self.assertEqual(r['variants']['tier'],'B' if p['source']['license_code']=='CC-BY-SA-4.0' else 'A')
                self.assertNotEqual(r['sources']['quality'],'scholarly-gold')
        self.assertEqual(len(groups),20)
        self.assertTrue(all(g['grc']==g['en'] for g in groups.values()))
    def test_date_only(self):
        raw=b'<publicationStmt><date when="2026-12-29"/></publicationStmt><body><date when="1899-01-01"/></body>'
        self.assertEqual(normalize(raw,'2026-12-28'),raw.replace(b'2026-12-29',b'2026-12-28'))
        with self.assertRaises(ValueError):normalize(raw.replace(b'<date when="2026-12-29"/>',b''),'2026-12-28')
    def test_restore_refuses_partial_release(self):
        with tempfile.TemporaryDirectory() as d:
            root=Path(d);tables={k:{} for k in ('authors','works','sources','variants')}
            self.assertEqual(restore(root,tables),0)
            p=next(p for p in self.rows if 'reuse' not in p)
            file=root/record(p)['variants']['path'];file.parent.mkdir(parents=True);file.write_bytes(b'wrong')
            with self.assertRaises(ValueError):restore(root,tables)
    def test_tampered_licence(self):
        p=copy.deepcopy(self.rows[0])
        src=p['source'];lang=p['language'];kind='edition' if lang=='grc' else 'translation'
        from xml.sax.saxutils import escape
        u=src['license_url']
        raw=f'''<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><fileDesc><titleStmt><author>{escape(p['author'])}</author></titleStmt><publicationStmt><publisher>Vetera Novis</publisher><idno type="slug">{p['slug']}</idno></publicationStmt><sourceDesc><listBibl><bibl xml:id="src-{src['source_key']}"><ptr target="{escape(src['source_url'])}"/><availability n="{src['rights_basis']}"><licence target="{u}">{src['license_code']}</licence></availability><note type="attribution">{escape(src['attribution_text'])}</note></bibl></listBibl></sourceDesc></fileDesc><profileDesc><langUsage><language ident="{lang}"/></langUsage></profileDesc></teiHeader><text><body><div xml:id="section-1"><div type="{kind}" source="#src-{src['source_key']}" xml:lang="{lang}"><p>text</p></div></div></body></text></TEI>'''.encode()
        p['sections']=1
        self.assertEqual(inspect(raw,p)['sections'],1)
        with self.assertRaises(ValueError):inspect(raw.replace(src['license_code'].encode(),b'All rights reserved'),p)
        with self.assertRaises(ValueError):inspect(raw.replace(b'xml:id="section-1"',b'xml:id="wrong"'),p)
if __name__=='__main__':unittest.main()
