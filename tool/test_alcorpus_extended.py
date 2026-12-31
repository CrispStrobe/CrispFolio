import json
import os
from pathlib import Path
import unittest
import xml.etree.ElementTree as ET
from alcorpus_catalogue import xml, rights_footer, resolve_link, URL
from alcorpus_batch import edges, match, extract
from alcorpus_index import REGISTRY
from alcorpus_length import length_path
from alcorpus_acquisition import candidates, reviewed_counterpart
from alcorpus_apparatus import inspect
from alcorpus_supplement import REGISTRY as SUPPLEMENT, SPECS, record

class Extended(unittest.TestCase):
    def test_rights_and_exact_links(self):
        raw=b'<html xmlns="http://www.w3.org/1999/xhtml"><footer>Version: 0.4.0 \xc2\xb7 Data compiled: 2026 <a rel="license" href="https://creativecommons.org/licenses/by-sa/4.0/">CC</a></footer></html>'
        self.assertEqual(rights_footer(xml(raw))['version'],'0.4.0')
        with self.assertRaises(ValueError):rights_footer(xml(raw.replace(b'by-sa',b'by-nc')))
        with self.assertRaises(ValueError):xml(b'<!DOCTYPE html><html/>')
        link={'url':URL.split('/textlist/')[0]+'/text/Aris_Meteora_ar.index.xhtml','label':'Arabic'}
        self.assertEqual(resolve_link(link,'ar',{'Aris_Meteora_ar.xml':{'id':'x','sha256':'a'}})['edition_id'],'x')
        with self.assertRaises(ValueError):resolve_link(link,'la',{})
    def test_complete_pairs(self):
        result=list(edges(json.loads(REGISTRY.read_bytes())))
        self.assertEqual(len(result),58); self.assertEqual(len({(a['id'],b['id']) for a,b,*_ in result}),58)
        self.assertEqual(sum(m=='explicit partial-translation catalogue record' for *_,m in result),2)
    def test_matches_never_promote_duplicates(self):
        a={('p','1'):[{'paragraph':1,'node':2},{'paragraph':2,'node':3}]}
        b={('p','1'):[{'paragraph':1,'node':2}]}
        self.assertEqual(match(a,b,'number')[0]['status'],'ambiguous-or-unanchored')
        self.assertEqual(match(a,{},'number')[0]['status'],'one-sided')
    def test_length_ranges(self):
        for a,b in [([1,5,0,9],[3,7,5]),([30,10],[28,10]),([1,4,8],[1,4,8,2])]:
            result=length_path(a,b)
            self.assertEqual(result['status'],'unqualified-length-path')
            for side,n in [('source',len(a)),('target',len(b))]:
                self.assertEqual([i for r in result['rows'] if r[side] for i in range(r[side][0],r[side][1]+1)],list(range(1,n+1)))
        self.assertEqual(length_path([], [4])['rows'],[])
    def test_no_fuzzy_identity(self):
        row={'title':'On Animals','author':'Aristotle','languages':{'ar':{'title':'On Animals'}}}
        entry={'id':'wrong','titles':['on animal'],'sha256':'1'}
        self.assertEqual(candidates(row,'ar',{('aristotle','ar'):[entry]}),[])
        with self.assertRaises(ValueError):reviewed_counterpart({'id':'alcorpus-catalogue:transl58'},'la',{})
    def test_apparatus(self):
        doc=ET.fromstring('<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body><p><pb n="1"/><lb n="2"/>reading<note>note</note></p></body></text></TEI>')
        result=inspect(doc)
        self.assertEqual(result['tags'],{'pb':1,'lb':1,'note':1})
        self.assertEqual(result['attributes'],{'pb/n':1,'lb/n':1})
    def test_supplement_reader_pins(self):
        from alcorpus_supplement_index import rows, REVISION
        result=list(rows())
        self.assertEqual(len(result),7)
        self.assertEqual(len({r[0] for r in result}),7)
        self.assertTrue(all(r[6].endswith('|'+REVISION) and r[7]=='CC-BY-SA-4.0' for r in result))

    def test_supplement_registry_and_rights(self):
        d=json.loads(SUPPLEMENT.read_bytes())
        self.assertEqual(len(d['records']),7)
        self.assertEqual({r['variants']['source_url'].rsplit('/',1)[1] for r in d['records']},set(SPECS))
        self.assertEqual({r['variants']['licence'] for r in d['records']},{'CC-BY-SA-4.0'})
        self.assertEqual({r['variants']['tier'] for r in d['records']},{'B'})
        with self.assertRaises(ValueError):record('ibnrushd_arist_poetica-comm_talkhis-ara1.xml',b'')
        cache=os.getenv('ALCORPUS_SUPPLEMENT_CACHE')
        if cache:
            for r in d['records']:
                name=r['variants']['source_url'].rsplit('/',1)[1]
                raw=(Path(cache)/name).read_bytes()
                self.assertEqual(record(name,raw),r)
                with self.assertRaises(ValueError):record(name,raw.replace(b'https://creativecommons.org/licenses/by-sa/4.0/',b'https://creativecommons.org/licenses/by-nc/4.0/'))
if __name__=='__main__':unittest.main()
