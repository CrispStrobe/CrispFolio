import json
from pathlib import Path
import runpy
import sys
import tempfile
import unittest
from unittest.mock import patch

import hammer_correspondence as h
from publish_author_expansion import registry


SAMPLE=b'''<TEI xmlns="http://www.tei-c.org/ns/1.0" xml:id="L_1"><teiHeader><fileDesc>
<titleStmt><title type="main" xml:lang="de">Brief</title><title type="sub" xml:lang="de">1794</title>
<respStmt><resp>Edition</resp><name>Test editor</name></respStmt></titleStmt>
<publicationStmt><availability><licence target="https://creativecommons.org/licenses/by-nc/4.0/"/></availability></publicationStmt><sourceDesc><p>Test</p></sourceDesc></fileDesc>
<profileDesc><langUsage><language ident="de">German</language></langUsage><correspDesc><correspAction type="sent"><persName><surname>Hammer-Purgstall</surname><forename>Joseph</forename><nameLink>von</nameLink></persName></correspAction></correspDesc></profileDesc></teiHeader>
<text><body><div><p>Text<note>Editorial annotation</note> continued.</p></div></body></text></TEI>'''


class AuthorExpansionTests(unittest.TestCase):
    def test_letter_preserves_source_and_excludes_note_from_count(self):
        e=h.audit_one('1',SAMPLE)
        self.assertEqual(e['letter_characters'],len('Text continued.'))
        common,v,raw=h.records(e,SAMPLE)
        self.assertEqual(raw,SAMPLE)
        self.assertEqual(v['licence'],'CC-BY-NC-4.0')
        self.assertEqual(v['tier'],'B')
        self.assertEqual(common[0]['name'],'Joseph von Hammer-Purgstall')
        self.assertIn('Test editor',v['credit'])
        with self.assertRaises(ValueError):
            h.records(e,SAMPLE+b' ')

    def test_metadata_only_and_restrictions(self):
        empty=SAMPLE.replace(b'Text<note>Editorial annotation</note> continued.',b'<note>Editorial annotation</note>')
        e=h.audit_one('1',empty)
        self.assertEqual(e['decision'],'metadata-only')
        with self.assertRaises(ValueError):
            h.records(e,empty)
        for raw in (SAMPLE.replace(b'by-nc/4.0',b'by-nd/4.0'),SAMPLE.replace(b'L_1',b'L_2'),b'<!DOCTYPE test>'+SAMPLE):
            with self.assertRaises(ValueError):
                h.audit_one('1',raw)

    def test_registry_scope_and_paths(self):
        audit=registry();ls=audit['hammer']['editions'];cs=audit['chartres']['editions']
        self.assertEqual(len(ls),46)
        self.assertEqual(sum(v['decision']=='metadata-only' for v in ls),21)
        self.assertEqual(sum(v['decision']=='publish-tier-b' for v in ls),25)
        self.assertEqual(len({v['id'] for v in ls}),46)
        self.assertEqual(len(cs),17)
        self.assertTrue(all(v['licence']=='CC-BY-NC-4.0' and v['decision']=='publish-tier-b' and v['export'] for v in cs))
        self.assertEqual(sum(v['words'] for v in cs),198829)
        self.assertTrue(all(v.get('path','').endswith('.xml') for v in ls if v['decision']=='publish-tier-b'))

    def test_catalogue_gate_rejects_missing_or_changed_receipt_rows(self):
        audit=registry(); files=[]
        for batch in ('hammer','chartres'):
            for e in audit[batch]['editions']:
                if e['decision']!='publish-tier-b':
                    continue
                path=e.get('path') or f"authors/{e['author_id']}/works/{e['work_id']}/lta-{e['id'].replace('_','-')}/la-tei.xml"
                files.append(dict(path=path,sha256=e['sha256'],bytes=e['bytes'],licence=e['licence'],tier='B',
                                  language=e.get('language','la'),format='xml',reader_title=e['title'],
                                  reader_author=e['author'],reader_edition=e.get('edition',e.get('date','')),
                                  reader_source=e.get('source_url'),notes='test',credit='test'))
        script=Path(__file__).with_name('generate_works.py')
        with patch.object(sys,'argv',[str(script),'/tmp']):
            env=runpy.run_path(str(script))
        generate=env['author_expansion']
        with tempfile.TemporaryDirectory() as tmp:
            base=Path(tmp)/'tool';base.mkdir()
            generate.__globals__['HERE']=tmp
            (base/'hammer_correspondence_audit.json').write_text(json.dumps(audit['hammer']))
            (base/'medieval_lta_chartres_audit.json').write_text(json.dumps(audit['chartres']))
            dest=base/'author_expansion_published.json'
            fake=dict(revision='a'*40,receipt='audit/medieval_'+'b'*64+'.json',files=files)
            dest.write_text(json.dumps(fake))
            rows=list(generate())
            self.assertEqual(len(rows),42)
            self.assertTrue(any('(attributed)' in row[4] for row in rows))
            fake['files']=files[:-1];dest.write_text(json.dumps(fake))
            with self.assertRaises(ValueError):
                list(generate())
            fake['files']=files;files[0]['sha256']='c'*64;dest.write_text(json.dumps(fake))
            with self.assertRaises(ValueError):
                list(generate())


if __name__=='__main__':
    unittest.main()
