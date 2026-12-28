import json
from pathlib import Path
import tempfile
import unittest
import xml.etree.ElementTree as ET
from mirror_neoplatonic_witnesses import REGISTRY, Q, prepare, record, restore, wroot

REG=json.loads(REGISTRY.read_bytes())

class TestIndependentWitnesses(unittest.TestCase):
    def test_pins_and_tier(self):
        rows=[record(r)['variants'] for r in REG['works']]
        self.assertEqual(len({r['path'] for r in rows}),7)
        self.assertEqual(sum(r['bytes'] for r in rows),3431274)
        self.assertTrue(all(r['tier']=='A' and len(r['sha256'])==64 for r in rows))
        self.assertFalse(REG['alignment']['elements']['lexical_verified'])
        self.assertEqual(len(REG['alignment']['elements']['propositions']),13)
        self.assertEqual(REG['alignment']['reception']['links'][-1]['primary'],[])
    def test_source_rights_and_no_translation_leak(self):
        row=next(r for r in REG['works'] if r['parser']=='wroot')
        row={**row,'units':['el.12']}
        unit=dict(id='el.12',locator=dict(prop=12,creuzer_page='20-22'),lemma='λόγος',text='θεός',translation={'text':'not imported'})
        work=dict(id=row['member'],language='grc',pd_status={'us':True,'eu':True},digital_base={'source':None,'license':None})
        j=dict(generated='2026-09-29',license_own_work='CC BY 4.0',works=[work],passages={row['member']:[unit]})
        xml=wroot(row,json.dumps(j).encode())
        self.assertNotIn(b'not imported',xml)
        self.assertEqual(ET.fromstring(xml).find('.//'+Q('div')).get('n'),'12')
        work['digital_base']['license']='CC BY-SA 4.0'
        with self.assertRaises(ValueError):wroot(row,json.dumps(j).encode())
    def test_absent_release_and_partial_fail_closed(self):
        with tempfile.TemporaryDirectory() as d:
            out=Path(d);tables={k:{} for k in ('authors','works','sources','variants')}
            self.assertEqual(restore(out,tables),0)
            path=out/record(REG['works'][0])['variants']['path']
            path.parent.mkdir(parents=True)
            path.write_bytes(b'wrong')
            with self.assertRaises(ValueError):restore(out,tables)
    def test_input_pin_fails_before_parse(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)
            first=REG['inputs'][REG['works'][0]['input']]
            (p/first['filename']).write_bytes(b'wrong')
            with self.assertRaisesRegex(ValueError,'source changed'):prepare(REG,p,p)

if __name__=='__main__':unittest.main()
