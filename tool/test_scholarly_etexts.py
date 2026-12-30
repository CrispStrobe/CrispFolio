import gzip
import json
import unittest
import tempfile
import zipfile
from pathlib import Path
from xml.etree import ElementTree as ET

from mirror_scholarly_etexts import (AUDIT, DBNL_DOCTYPE, NS, PD, check_grant,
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
