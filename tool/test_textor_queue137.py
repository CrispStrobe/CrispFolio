import hashlib
import json
import unittest
from pathlib import Path
from compare_textor_digilib import compare
from mirror_textor_expanded import GRANTS, QUALITY

HERE=Path(__file__).parent
def read(name):return json.loads((HERE/name).read_text())

class Queue137Tests(unittest.TestCase):
    def test_exact_disposition(self):
        audit=read('medieval_textor_queue137_audit.json')
        rows=audit['editions']
        self.assertEqual(len(rows),137)
        self.assertEqual(len({e['id'] for e in rows}),137)
        self.assertEqual(len({e['source_sha256'] for e in rows}),137)
        previous={e['id'] for e in read('medieval_textor_queue81_audit.json')['editions']}
        self.assertFalse(previous.intersection(e['id'] for e in rows))
        approved=[e for e in rows if e['decision']=='publish-tier-b']
        self.assertEqual(len(approved),41)
        self.assertEqual(len({(e['author_id'],e['work']) for e in approved}),41)
        self.assertTrue(all(e['review_note'] for e in rows))
        for e in approved:
            self.assertIn(e['rights_uri'],GRANTS)
            self.assertIn(e['kind'],QUALITY)
            self.assertEqual(set(e['language_counts']),{'la'})
            if e['kind']=='upstream-proofread-tei':
                ev=e['digilib_evidence']; z=e['digilib_comparison']
                self.assertEqual(ev['grant'],['http://creativecommons.org/licenses/by-nc-sa/3.0/it/'])
                self.assertTrue(ev['double_proofread'])
                self.assertEqual(e['licence'],'CC BY-NC-SA 4.0')
                self.assertGreaterEqual(z['ref_agreement'],.997)
                self.assertGreaterEqual(z['textor_agreement'],.997)
                self.assertEqual(len(ev['source_sha256']),64)
                self.assertTrue(e['digital_editor'])
            else:self.assertTrue(e['print_editor'] and e['print_edition'])
            if 'ocr' in e['kind']:self.assertIn('provisional',QUALITY[e['kind']][0])
        self.assertEqual(sum(e['kind']=='upstream-proofread-tei' for e in approved),19)

    def test_labels_only(self):
        prefix='<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body><p>'
        suffix='</p></body></text></TEI>'
        def xml(content):return (prefix+content+suffix).encode()
        a=xml('verbum 99 aliud')
        b=xml('<label>1A</label> verbum 99 aliud')
        r=compare(a,b)
        self.assertEqual(r['labels_removed'],1)
        self.assertEqual(r['textor_agreement'],1)
        self.assertLess(compare(a,xml('verbum 100 aliud'))['ref_agreement'],1)
        self.assertLess(compare(a,xml('<label>titulus</label> verbum 99 aliud'))['textor_agreement'],1)

    def test_published_catalogue(self):
        pin=HERE/'medieval_textor_queue137_published.json'
        if not pin.exists():self.skipTest('Batch not activated yet')
        import verify_catalog
        pins=json.loads(pin.read_text())
        raw=(HERE/'medieval_textor_queue137_receipt.json').read_bytes()
        self.assertEqual(pins['receipt'],'audit/medieval_'+hashlib.sha256(raw).hexdigest()+'.json')
        expected={w['id']:(pins['revision'],w['path'],w['sha256'],w['licence']) for w in pins['files']}
        self.assertEqual(len(expected),41)
        actual={key:(rev,path,digest,licence) for rev,key,path,digest,licence in verify_catalog.entries() if key in expected}
        self.assertEqual(actual,expected)

if __name__=='__main__':unittest.main()
