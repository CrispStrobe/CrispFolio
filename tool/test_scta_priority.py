import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from mirror_medieval_followup import NCSA, BYSA, scta_sections
from mirror_medieval_priority import sha
from publish_scta_priority import REGISTRY, contributed, source_url, verify

TEI=b'<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><fileDesc><titleStmt><title>Quaestio</title><author>Author</author></titleStmt><publicationStmt><availability><licence target="https://creativecommons.org/licenses/by-sa/4.0/"/></availability></publicationStmt><sourceDesc><p>Edition</p></sourceDesc></fileDesc></teiHeader><text><body><p xml:id="q1">Verbum.</p></body></text></TEI>'

class Priority(unittest.TestCase):
    def test_exact_reviewed_scope(self):
        a=json.loads(REGISTRY.read_text())
        self.assertEqual(len(a['reading']),13)
        self.assertEqual(len(a['held_reading']),2)
        self.assertEqual(len(a['contributed']),4)
        self.assertEqual(len(a['payloads']),72)
        self.assertEqual(sum(f['components'] for f in a['payloads']),2524)
        self.assertEqual(len({f['reader_id'] for f in a['payloads']}),72)
        self.assertTrue(all(f['tier']=='B' for f in a['payloads']))
        self.assertEqual(sum(e['decision']=='publish-tier-b' for e in a['hammer']['editions']),55)
        self.assertEqual(sum(e['decision']=='metadata-only' for e in a['hammer']['editions']),34)
        for m in a['contributed']:
            for f in m['files']:
                self.assertIn(m['commit'],source_url(m,f))

    def test_contributed_exact_grant_and_author(self):
        meta=dict(id='test',commit='a'*40,author='Author',author_id='author',title='Quaestio',
                  language='la',edition='Partial',credit='Editor',quality='critical-transcription-tei',
                  notes='Partial',grant=BYSA,
                  files=[dict(path='q1/q1.xml',bytes=len(TEI),sha256=sha(TEI),authors=['Author'])])
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp); path=root/'test/q1/q1.xml';path.parent.mkdir(parents=True);path.write_bytes(TEI)
            _,variant,raw=contributed(meta,root)[0]
            self.assertEqual(variant['licence'],'CC-BY-SA-4.0')
            self.assertIn(b'q1',raw)
            self.assertEqual(variant['tier'],'B')
            path.write_bytes(TEI+b' ')
            with self.assertRaises(ValueError): contributed(meta,root)
            nd=TEI.replace(b'by-sa/4.0',b'by-nd/4.0')
            path.write_bytes(nd)
            meta['files'][0].update(bytes=len(nd),sha256=sha(nd))
            with self.assertRaises(ValueError): contributed(meta,root)
        meta['commit']='main'
        with self.assertRaises(ValueError): source_url(meta,meta['files'][0])

    def test_verify_rejects_unpinned_or_bad_receipt(self):
        with self.assertRaises(ValueError): verify('main','invalid',{},[])
        with patch('publish_scta_priority.read',return_value=b'{}'):
            with self.assertRaises(ValueError): verify('a'*40,'audit/medieval_'+'b'*64+'.json',{},[])

if __name__=='__main__': unittest.main()
