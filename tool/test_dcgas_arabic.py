import copy
import json
from pathlib import Path
import tempfile
import unittest
from mirror_dcgas_arabic import REGISTRY, metadata, record, acquire, merge, restore, sha, TABLES, RIGHTS


def fixture(licence=RIGHTS,ns=True):
    body=' '.join(['كِتَابٌ']*120)
    namespace = 'xmlns="http://www.tei-c.org/ns/1.0"' if ns else ''
    return (f'<TEI {namespace}><teiHeader><fileDesc><titleStmt><title>Test</title><author>Author</author></titleStmt><respStmt><resp>transcription</resp><name>Editor</name></respStmt><publicationStmt><distributor>A Digital Corpus for Graeco-Arabic Studies (DCGAS)</distributor><availability><licence target="{licence}"/></availability><date>2025</date></publicationStmt><sourceDesc><bibl>Edition</bibl></sourceDesc></fileDesc></teiHeader><text><body><p>{body}</p></body></text></TEI>').encode()


class DCGASTests(unittest.TestCase):
    def test_rights_and_namespace(self):
        for ns in (True,False):
            info=metadata('test.xml',fixture(ns=ns))
            self.assertEqual(info['coverage'],{'arabic_words':120,'marked_words':120})
            self.assertEqual(info['tier'],'B')
        for bad in (fixture(licence='https://example.com/'),fixture().replace(b'<licence ',b'<unknown '),b'<!DOCTYPE TEI>'+fixture()):
            with self.assertRaises(ValueError):
                metadata('test.xml',bad)

    def test_registry_and_paths(self):
        reg=json.loads(REGISTRY.read_bytes());rows=[record(r) for r in reg['works']]
        self.assertEqual(len(rows),15);self.assertEqual(len({r['variants']['path'] for r in rows}),15)
        self.assertTrue(all(r['variants']['tier']=='B' and r['variants']['format']=='xml' for r in rows))
        self.assertEqual(sum(r['variants']['coverage']['arabic_words'] for r in rows),255644)
        self.assertEqual(sum(r['variants']['coverage']['marked_words'] for r in rows),16552)
        self.assertEqual(reg['excluded'][0]['name'],'ibnrushd_arist_poetica-comm_talkhis-ara1.xml')
        self.assertTrue(any(r['works']['id']=='ibn-al-nadim/al-fihrist' for r in rows))
        tables={t:{} for t in TABLES};manifest={};tables['authors']['aristotle']={'id':'aristotle','name':'Existing name'}
        merge(tables,manifest,rows);merge(tables,manifest,rows)
        self.assertEqual(len(manifest),15);self.assertEqual(tables['authors']['aristotle']['name'],'Existing name')
        bad=copy.deepcopy(rows);bad[0]['variants']['bytes']+=1
        with self.assertRaises(ValueError):merge(tables,manifest,bad)

    def test_payload_pin(self):
        raw=fixture();m=metadata('test.xml',raw);reg={'works':[dict(author_id='author',author_name='Author',work_id='work',work_title='Work',source_id='test',title='Title',scope='Test scope',metadata=m)]}
        with tempfile.TemporaryDirectory() as d:
            root=Path(d);cache=root/'cache';cache.mkdir();out=root/'out';(cache/'test.xml').write_bytes(raw)
            row,=acquire(reg,out,cache);self.assertEqual((out/row['variants']['path']).read_bytes(),raw)
            (cache/'test.xml').write_bytes(raw+b' ')
            with self.assertRaises(ValueError):acquire(reg,out,cache)
    def test_restore_release(self):
        raw=fixture();m=metadata('test.xml',raw)
        reg={'works':[dict(author_id='author',author_name='Author',work_id='work',work_title='Work',source_id='test',title='Title',scope='Test scope',metadata=m)]}
        with tempfile.TemporaryDirectory() as d:
            root=Path(d);cache=root/'cache';cache.mkdir();out=root/'out'
            registry=root/'registry.json';registry.write_bytes(json.dumps(reg).encode())
            tables={t:{} for t in TABLES}
            self.assertEqual(restore(out,tables,registry),0)
            (cache/'test.xml').write_bytes(raw)
            row,=acquire(reg,out,cache)
            with self.assertRaisesRegex(ValueError,'release audit'):
                restore(out,tables,registry)
            audit=out/'audit';audit.mkdir()
            pin=audit/('dcgas-arabic-'+sha(registry.read_bytes())+'.json')
            pin.write_bytes(registry.read_bytes())
            self.assertEqual(restore(out,tables,registry),1)
            self.assertEqual(tables['variants'][row['variants']['id']],row['variants'])
            self.assertEqual(restore(out,tables,registry),1)
            payload=out/row['variants']['path']
            payload.write_bytes(raw+b' ')
            with self.assertRaisesRegex(ValueError,'payload mismatch'):
                restore(out,{t:{} for t in TABLES},registry)
            payload.unlink()
            with self.assertRaisesRegex(ValueError,'missing DCGAS staged payload'):
                restore(out,{t:{} for t in TABLES},registry)
            pin.unlink()
            (out/'catalog').mkdir()
            (out/'catalog'/'variants.jsonl').write_text(json.dumps(row['variants'])+'\n',encoding='utf-8')
            with self.assertRaisesRegex(ValueError,'release audit'):
                restore(out,{t:{} for t in TABLES},registry)

if __name__=='__main__':unittest.main()
