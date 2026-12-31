import gzip
import json
import unittest
import tempfile
import zipfile
from pathlib import Path
from xml.etree import ElementTree as ET

from compare_rbt_latin import compare
from mirror_scholarly_etexts import (AUDIT, DBNL_DOCTYPE, NS, PD, check_grant, check_review,
                                     selected_xml, xml, sha, staged_rows)


class ScholarlyEtexts(unittest.TestCase):
    def test_external_entity_rejected(self):
        for buf in [b'<!DOCTYPE x SYSTEM "https://example.com/dtd"><x/>',
                    b'<!DOCTYPE x [<!ENTITY z "bad">]><x>&z;</x>']:
            with self.assertRaises(ValueError):
                xml(buf, 'croala')

    def test_exact_legacy_selection(self):
        raw = DBNL_DOCTYPE+b'<TEI.2><teiHeader/><text><body><div>omit</div><div>Ab <hi>cd</hi> ef</div> tail <div>omit</div></body></text></TEI.2>'
        root = xml(raw,'dbnl')
        data,count=selected_xml(root,dict(provider='dbnl',indices=[1],language='dum'))
        result=ET.fromstring(data)
        self.assertEqual(''.join(result.find('text/body').itertext()),'Ab cd ef tail ')
        self.assertEqual(count,4)
        with self.assertRaises(ValueError):
            selected_xml(root,dict(provider='dbnl',indices=[1,1],language='dum'))

    def test_grants_fail_closed(self):
        root=ET.fromstring('<TEI xmlns="http://www.tei-c.org/ns/1.0"><publicationStmt>CC0 1.0 Universal Licence applies to this document</publicationStmt></TEI>')
        check_grant(root,dict(provider='croala',licence='CC0-1.0'))
        with self.assertRaises(ValueError):
            check_grant(root,dict(provider='croala',licence='CC-BY-4.0'))
        with self.assertRaises(ValueError):
            check_grant(root,dict(provider='dbnl',licence=PD),b'Auteursrechtvrij')

    def test_registry(self):
        rows=json.loads(AUDIT.read_text())['editions']
        selected=[x for x in rows if x['decision']=='publish-tier-a']
        self.assertEqual(len(selected),54)
        self.assertEqual(len({x['path'] for x in selected}),54)
        self.assertEqual(len({x['id'] for x in selected}),54)
        self.assertEqual({x['language'] for x in selected},{'la','dum','enm'})
        for row in selected:
            self.assertRegex(row['source_sha256'],r'^[a-f0-9]{64}$')
            self.assertRegex(row['uncompressed_sha256'],r'^[a-f0-9]{64}$')
            self.assertNotIn('NC',row['licence'])
            self.assertNotIn('SA',row['licence'])

    def test_staged_exact_payload(self):
        item=json.loads(AUDIT.read_text())['editions'][0].copy()
        data=b'<TEI><text><body><p>Fixture only</p></body></text></TEI>'
        packed=gzip.compress(data,mtime=0)
        item.update(bytes=len(packed),sha256=sha(packed),uncompressed_sha256=sha(data))
        audit=dict(editions=[item])
        with tempfile.TemporaryDirectory() as d:
            root=Path(d)
            part=root/'part-000'
            with zipfile.ZipFile(part,'w') as z:
                z.writestr('scholarly-etexts.'+item['id']+'.gz',packed)
            self.assertEqual(staged_rows(audit,root)[0][2],packed)
            with zipfile.ZipFile(part,'w') as z:
                z.writestr('scholarly-etexts.'+item['id']+'.gz',gzip.compress(b'altered',mtime=0))
            with self.assertRaises(ValueError):
                staged_rows(audit,root)

    def test_wave2_audit_is_disjoint_original_latin(self):
        path=AUDIT.with_name('scholarly_etext_wave2_audit.json')
        wave=json.loads(path.read_text())
        first=json.loads(AUDIT.read_text())
        editions=wave['editions']
        self.assertEqual(len(editions),43)
        self.assertEqual(len(wave['held']),39)
        self.assertTrue(all(e['decision']=='publish-tier-a' and e['language']=='la' for e in editions))
        self.assertEqual(len({e['path'] for e in editions}),43)
        self.assertFalse({e['path'] for e in editions} & {e['path'] for e in first['editions']})
        self.assertFalse({e['id'] for e in editions} & {e['id'] for e in wave['held']})
        self.assertEqual({e['licence'] for e in editions},{'CC0-1.0','CC-BY-4.0'})
        self.assertTrue(all(e['publication_statement'] and e['base_edition'] for e in editions))
        for item in wave['held']:
            if item['id'] in ('croala-djurdjevic-b-afflictio','croala-djurdjevic-b-prognoma'):
                self.assertIn('CAMENA',item['reason'])
                self.assertIn('CC BY-SA',item['reason'])


    def test_rbt_only_exact_latin_reading_and_grant(self):
        raw = b'''<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><fileDesc>
        <publicationStmt><publisher>Regula Benedicti Trust</publisher><availability>
        <p>The English translation, notes and editorial matter are licensed under CC BY 4.0. The Latin text is in the public domain.</p>
        <licence target="https://creativecommons.org/licenses/by/4.0/">CC BY 4.0</licence>
        </availability></publicationStmt></fileDesc></teiHeader><text><body>
        <div xml:id="chapter" n="I"><ab>
          <seg xml:id="source1" xml:lang="la" type="source">Iustitia  uita est.</seg>
          <seg xml:lang="en" type="translation">Justice is life.</seg>
          <seg xml:lang="la" type="lemma">omitted lemma</seg>
        </ab><ab><seg xml:id="source2" xml:lang="la" type="source">Sic est.</seg></ab>
        </div></body></text></TEI>'''
        root=xml(raw,'rbt')
        item=dict(provider='rbt',licence='CC-BY-4.0',language='la',segment_ids=['source1','source2'])
        check_grant(root,item)
        data,count=selected_xml(root,item)
        self.assertEqual(count,5)
        body=ET.fromstring(data).find(NS+'text/'+NS+'body')
        self.assertEqual([x.text for x in body.iter(NS+'p')],['Iustitia  uita est.','Sic est.'])
        self.assertEqual(body[0].get('n'),'I')
        self.assertNotIn(b'Justice is life',data)
        self.assertNotIn(b'omitted lemma',data)
        with self.assertRaises(ValueError):
            selected_xml(root,dict(item,segment_ids=['source1']))
        with self.assertRaises(ValueError):
            check_grant(xml(raw.replace(b'public domain',b'copyright'), 'rbt'),item)
        with self.assertRaises(ValueError):
            selected_xml(xml(raw.replace(b'Sic est.', b'<hi>Sic</hi> est.'),'rbt'),item)
        ref=b'''<TEI xmlns="http://www.tei-c.org/ns/1.0"><text><body><p><w>Justitia</w><w>vita</w><note><w>omitted</w></note><w>est</w><w>Sic</w><w>est</w></p></body></text></TEI>'''
        ev=compare(ref,raw)
        self.assertEqual((ev['reference_words'],ev['source_words'],ev['matched_words']),(5,5,5))

    def test_wave3_review_and_independent_comparison(self):
        wave=json.loads(AUDIT.with_name('scholarly_etext_wave3_audit.json').read_text())
        selected=wave['editions']
        prior=[e for p in (AUDIT,AUDIT.with_name('scholarly_etext_wave2_audit.json'))
               for e in json.loads(p.read_text())['editions']]
        self.assertEqual(len(selected),27)
        self.assertEqual(len({e['path'] for e in selected}),27)
        self.assertFalse({e['path'] for e in selected}&{e['path'] for e in prior})
        self.assertEqual({e['language'] for e in selected},{'la','dum','enm'})
        self.assertEqual(sum(e['language']=='la' for e in selected),1)
        self.assertTrue(all(e['decision']=='publish-tier-a' for e in selected))
        rbt=next(e for e in selected if e['provider']=='rbt')
        self.assertEqual(rbt['source_sha256'],rbt['collation']['source_sha256'])
        self.assertEqual(len(rbt['segment_ids']),164)
        self.assertGreater(rbt['collation']['source_match_fraction'],.99)
        check_review(rbt,rbt['source_sha256'])
        with self.assertRaises(ValueError):
            check_review(dict(rbt,collation={}),rbt['source_sha256'])
        with self.assertRaises(ValueError):
            check_review(rbt,'0'*64)
        withheld=next(e for e in wave['held'] if e['id']=='rbt-on-precept-and-dispensation-v1.1')
        self.assertLess(withheld['collation']['source_match_fraction'],.90)
