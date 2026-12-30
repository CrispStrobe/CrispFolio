"""Registry and lossless nested reading-boundary tests for further CME texts."""
import json
from pathlib import Path
import unittest
from xml.etree import ElementTree as ET
from mirror_scholarly_etexts import NS, PD, selected_xml

HERE = Path(__file__).parent

class HistoryReview(unittest.TestCase):
    def test_nested_selection_exact_and_fail_closed(self):
        root=ET.fromstring('<ETS><HEADER/><EEBO><TEXT><BODY><DIV1><DIV2>foreign introduction</DIV2><DIV2>Þe <HI>word</HI> here.</DIV2><DIV2>Second.</DIV2></DIV1></BODY></TEXT></EEBO></ETS>')
        item=dict(provider='cme',language='enm',reading_paths=[[0,1],[0,2]])
        data,count=selected_xml(root,item)
        body=ET.fromstring(data).find(NS+'text/'+NS+'body')
        self.assertEqual(''.join(body.itertext()),'Þe word here.Second.')
        self.assertEqual(count,4)
        for paths in ([[0],[0,1]],[[0,1],[0,1]],[[0,2],[0,1]],[[0,4]],[[0,1,0]],[[-1]]):
            with self.subTest(paths=paths), self.assertRaises(ValueError):
                selected_xml(root,dict(item,reading_paths=paths))
        with self.assertRaises(ValueError):
            selected_xml(root,dict(item,indices=[0]))

    def test_registry_is_disjoint_and_has_grants(self):
        review=json.loads((HERE/'scholarly_etext_cme-history_audit.json').read_text())
        rows=review['editions']
        old=[e for p in HERE.glob('scholarly_etext*_audit.json') if p.name!='scholarly_etext_cme-history_audit.json'
             for e in json.loads(p.read_text())['editions']]
        self.assertEqual(len(rows),45)
        self.assertEqual(len({x['url'] for x in rows}),44)
        self.assertEqual(len(review['held']),22)
        self.assertEqual(len({x['url'] for x in review['held']}|{x['url'] for x in rows}),66)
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
            for key in ('source_sha256','uncompressed_sha256','sha256'):
                self.assertRegex(row[key],r'^[a-f0-9]{64}$')
