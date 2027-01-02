import hashlib
import json
import sys
from pathlib import Path
import unittest

sys.path.insert(0,str(Path(__file__).parent))
from audit_scta_remaining import grant
from mirror_scta_remaining import select, REGISTRY
from integrate_scta_remaining import pins, verify, snapshot
from test_doctrina import component, cc


class RemainingTests(unittest.TestCase):
    def test_select_and_pin(self):
        parts = [component('Public Domain','one'),component(cc('by'),'two'),
                 component(cc('by-nd'),'restricted'),component('unknown','unclear'),
                 component('Published under a <ref>Attribution-NonCommercial-ShareAlike 4.0 International (CC BY-NC-SA 4.0)</ref>','three'),
                 component('Published under a <ref target="https://creativecommons.org/licenses/by-sa/4.0/">Creative Commons Attribution-ShareAlike 4.0 International (CC BY-SA 4.0)</ref>','four'),
                 component('Published under a <ref target="https://creativecommons.org/licenses/by-nc-sa/4.0">Creative Commons Attribution 4.0 International</ref>','conflict'), '<div/>']
        raw = ('<teiCorpus xmlns="http://www.tei-c.org/ns/1.0">'+''.join(parts)+'</teiCorpus>').encode()
        w = dict(id='sample', author='Test Author', title='Sample', language='la', kilobytes=1)
        audit, rows = select(w,raw)
        self.assertEqual(len(rows),4)
        self.assertEqual([x['position'] for x in audit['held']],[3,4,7,8])
        self.assertEqual(rows[0][1]['reader_id'],'scta.sample')
        self.assertEqual({v['licence'] for _,v,_ in rows},{'public_domain','CC-BY-4.0','CC-BY-SA-4.0','CC-BY-NC-SA-4.0'})
        review = dict(editions=[audit])
        vs = [v for _,v,_ in rows]
        def make(vs):
            receipt = json.dumps(dict(registry=review,published=vs)).encode()
            return pins('a'*40,'audit/'+snapshot(receipt),receipt,review)
        batch = make(vs)
        for r,(_,v,data) in zip(batch['files'],rows):
            verify(r,data)
            with self.assertRaises(ValueError):
                verify(r,raw)
        for invalid in [vs[:-1],vs+vs,[dict(v,tier='A') for v in vs]]:
            with self.assertRaises(ValueError):
                make(invalid)

    def test_streamed_components_keep_credits_and_reject_late_restrictions(self):
        def check(second, count=2):
            first = component(cc('by'), 'one').replace(
                '</titleStmt>', '<editor>Z</editor><respStmt><name>A</name></respStmt></titleStmt>')
            raw = ('<teiCorpus xmlns="http://www.tei-c.org/ns/1.0">'+first+second+'</teiCorpus>').encode()
            row = dict(id='sample', licence='CC-BY-4.0', tier='A', components=count,
                       credit='SCTA.', bytes=len(raw), sha256=hashlib.sha256(raw).hexdigest())
            verify(row, raw)
            return row['credit']

        second = component(cc('by'), 'two').replace('</titleStmt>', '<editor>Z</editor></titleStmt>')
        self.assertEqual(check(second), 'SCTA. Contributors: A, Z.')
        with self.assertRaises(ValueError):
            check(component(cc('by-nd'), 'restricted'))
        with self.assertRaises(ValueError):
            check(second, 1)
        with self.assertRaises(ValueError):
            check('<div/>')

    @unittest.skipUnless(REGISTRY.exists(),'registry not yet generated')
    def test_registry_accounting(self):
        review = json.loads(REGISTRY.read_text())
        ids = [e['id'].lower() for e in review['editions']]
        self.assertEqual(len(ids),len(set(ids)))
        for e in review['editions']:
            if 'error' not in e:
                self.assertEqual(sum(p['components'] for p in e['parts'])+len(e['held']),e['total'])


if __name__ == '__main__':
    unittest.main()
