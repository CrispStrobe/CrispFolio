import gzip
import json
from pathlib import Path
import unittest

from mirror_textor import inspect, selection, REGISTRY, PINS, NS, xml


def example(grant='CC BY-NC-SA 4.0',uri='https://creativecommons.org/licenses/by-nc-sa/4.0/'):
    return f'''<teiCorpus xmlns="http://www.tei-c.org/ns/1.0">
    <teiHeader><fileDesc><titleStmt><title>Monarchia</title><author>Dante</author><editor>Editor</editor></titleStmt>
    <publicationStmt><publisher>CESURA</publisher><idno type="URI">https://www.cesura.info/textor/dante-monarchia</idno>
    <availability status="free"><licence target="{uri}">{grant}</licence></availability></publicationStmt></fileDesc></teiHeader>
    <TEI><text type="testo" xml:lang="la"><body><p>Latin.</p></body></text></TEI>
    <TEI><text type="traduzione" xml:lang="it"><body><p>Translation.</p></body></text></TEI>
    <TEI><text type="pagina" xml:lang="it"><body><p>Introduction.</p></body></text></TEI>
    </teiCorpus>'''.encode()


class TextorTests(unittest.TestCase):
    def test_select_original(self):
        e,(_,v,data)=selection('dante-monarchia',example())
        self.assertEqual(e['decision'],'publish-tier-b')
        self.assertEqual(v['licence'],'CC-BY-NC-SA-4.0')
        r=xml(gzip.decompress(data))
        self.assertEqual(len(list(r.iter(NS+'text'))),1)
        self.assertNotIn(b'Translation',gzip.decompress(data))
        self.assertNotIn(b'Introduction',gzip.decompress(data))
        self.assertTrue(v['path'].endswith('/la-tei.xml.gz'))

    def test_hold_conflicts(self):
        for raw in (example('CC BY-NC-ND 4.0','https://creativecommons.org/licenses/by-nc-nd/4.0/'),
                    example('CC BY-SA 4.0'),
                    example().replace(b'Introduction.',b'ALIM source edition.'),
                    example().replace(b'<body><p>Latin.</p>',b'<body><p>Latin.</p><availability/>')):
            with self.assertRaises(ValueError):
                selection('dante-monarchia',raw)

    def test_catalogue_review(self):
        data=json.loads(REGISTRY.read_text())
        self.assertEqual(len(data['editions']),60)
        approved={r['reader_id']:r for r in data['editions'] if r['decision']=='publish-tier-b'}
        self.assertEqual(len(approved),11)
        if PINS.exists():
            import verify_catalog
            pins=json.loads(PINS.read_text())
            self.assertEqual({w['id'] for w in pins['files']},set(approved))
            actual={key:(rev,path,digest,licence) for rev,key,path,digest,licence in verify_catalog.entries() if key in approved}
            self.assertEqual(actual,{w['id']:(pins['revision'],w['path'],w['sha256'],w['licence']) for w in pins['files']})


if __name__=='__main__':
    unittest.main()
