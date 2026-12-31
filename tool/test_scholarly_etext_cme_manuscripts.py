"""Lossless grouped-witness and registry gates for further historical CME readings."""
import json
from pathlib import Path
import unittest
from xml.etree import ElementTree as ET
from mirror_scholarly_etexts import NS, PD, selected_xml

HERE = Path(__file__).parent

class ManuscriptReview(unittest.TestCase):
    def test_grouped_selection_preserves_only_exact_witness(self):
        root=ET.fromstring('<ETS><HEADER/><EEBO><TEXT><GROUP><TEXT><BODY><DIV1>First witness.</DIV1></BODY></TEXT><TEXT LANG="enm"><BODY><DIV1>Þe <HI>word</HI> here.</DIV1><DIV1>Other chapter.</DIV1></BODY></TEXT><TEXT LANG="lat"><BODY><DIV1>Alius.</DIV1></BODY></TEXT></GROUP></TEXT></EEBO></ETS>')
        item=dict(provider='cme',language='enm',group_path='EEBO/TEXT/GROUP',group_index=1,indices=[0])
        data,count=selected_xml(root,item)
        body=ET.fromstring(data).find(NS+'text/'+NS+'body')
        self.assertEqual(''.join(body.itertext()),'Þe word here.')
        self.assertEqual(count,3)
        for override in (dict(group_index=2),dict(group_index=-1),dict(group_index=3),dict(group_path='EEBO/GROUP'),dict(group_path='EEBO/TEXT')):
            with self.subTest(override=override), self.assertRaises(ValueError):
                selected_xml(root,dict(item,**override))
        for key in ('group_index','group_path'):
            invalid=dict(item);del invalid[key]
            with self.assertRaises(ValueError):selected_xml(root,invalid)

    def test_registry_is_disjoint_and_has_grants(self):
        review=json.loads((HERE/'scholarly_etext_cme-manuscripts_audit.json').read_text())
        rows=review['editions']
        old=[e for p in HERE.glob('scholarly_etext*_audit.json') if p.name!='scholarly_etext_cme-manuscripts_audit.json'
             for e in json.loads(p.read_text())['editions']]
        self.assertEqual(len({r['url'] for r in rows}|{r['url'] for r in review['held']}),85)
        for key in ('id','path','uncompressed_sha256'):
            self.assertEqual(len({x[key] for x in rows}),len(rows))
            self.assertFalse({x[key] for x in rows}&{x.get(key) for x in old})
        self.assertFalse({x['source_sha256'] for x in rows}&{x.get('source_sha256') for x in old})
        for row in rows:
            self.assertEqual(row['licence'],PD)
            self.assertEqual(row['language'],'enm')
            self.assertIn('public domain, free of known restrictions',row['publication_statement'])
            self.assertIn('copy, modify, distribute and perform the work, even for commercial purposes',row['publication_statement'])
            self.assertTrue(row['base_edition'] and row['catalogue_citation'])
            self.assertEqual(row['rights_evidence'],row['url'])
            self.assertNotEqual('indices' in row,'reading_paths' in row)
            if 'group_index' in row:
                self.assertEqual(row['group_path'],'EEBO/TEXT/GROUP')
                self.assertGreaterEqual(row['group_index'],0)
            for key in ('source_sha256','uncompressed_sha256','sha256'):
                self.assertRegex(row[key],r'^[a-f0-9]{64}$')
        for url in {r['url'] for r in rows}:
            readings=[r for r in rows if r['url']==url]
            if len(readings)>1:
                self.assertEqual(len({r['source_sha256'] for r in readings}),1)
                bounds=[]
                for r in readings:
                    paths=r.get('reading_paths') or [[i] for i in r['indices']]
                    for path in paths:
                        full=(r.get('group_index',-1),*path)
                        self.assertFalse(any(full==b[:len(full)] or b==full[:len(b)] for b in bounds))
                        bounds.append(full)
