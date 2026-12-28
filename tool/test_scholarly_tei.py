import json
from pathlib import Path
import unittest
from tempfile import TemporaryDirectory
import xml.etree.ElementTree as ET
from collections import Counter
import mirror_scholarly_tei as s

class ScholarlyTEI(unittest.TestCase):
    def test_editorial_layer(self):
        el=ET.fromstring(f'<p xmlns="{s.NS[1:-1]}">a<choice><orig>x</orig><reg>b</reg><reg>duplicate</reg></choice><note>hidden</note><app><lem>c</lem><rdg>wrong</rdg></app><lb break="no"/>d<lb/>e</p>')
        a=Counter()
        self.assertEqual(s.content(el,a),'abcd e')
        self.assertEqual(a,{'choice_reg':1,'multiple_reg':1})
    def test_verse_whitespace(self):
        el=ET.fromstring(f'<milestone xmlns="{s.NS[1:-1]}" unit="verse" n="6: 17"/>')
        a=Counter()
        self.assertEqual(list(s.events(el,a)),[('verse','6:17')])
        self.assertEqual(a['verse_whitespace'],1)
    def test_unsafe(self):
        with self.assertRaises(ValueError):s.tei(b'<!DOCTYPE a><a/>')
        with self.assertRaises(ValueError):s.check(b'a',s.pin(b'b'))
        with self.assertRaises(ValueError):s.humarec(b'',b'no grant')
    def test_registry(self):
        r=json.loads(s.REGISTRY.read_bytes()); rows=[s.record(p) for p in r['works']]
        self.assertEqual(len(rows),14)
        self.assertEqual(len({x['variants']['path'] for x in rows}),14)
        self.assertEqual(sum(x['variants']['tier']=='A' for x in rows),12)
        self.assertEqual(sum(x['variants']['tier']=='B' for x in rows),2)
        for p in r['works']:
            with self.assertRaises(ValueError):s.record(dict(p,licence='unknown'))
            with self.assertRaises(ValueError):s.record(dict(p,source_id='../unsafe'))
    def test_restore_absent_vs_partial(self):
        tables={k:{} for k in ('authors','works','sources','variants')}
        with TemporaryDirectory() as d:
            root=Path(d)
            self.assertEqual(s.restore(root,tables),0)
            p=s.record(json.loads(s.REGISTRY.read_bytes())['works'][0])
            dest=root/p['variants']['path']
            dest.parent.mkdir(parents=True)
            dest.write_bytes(b'partial')
            with self.assertRaises(ValueError):s.restore(root,tables)

    def test_no_duplicates_filled(self):
        self.assertEqual(s.render([('1:5','a'),('1:5','b'),('1:7','c')]),b'1:5\ta\n1:5\tb\n1:7\tc\n')

if __name__=='__main__':unittest.main()
