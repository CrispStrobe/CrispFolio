from pathlib import Path
from tempfile import TemporaryDirectory
import copy
import unittest
from unittest.mock import patch
from mirror_medieval_etexts import acquire, edition, variants, verify, append_catalog, TABLES

def sample(license='https://creativecommons.org/licenses/by/4.0', status='h_revised'):
    return f'''<TEI xmlns="http://www.tei-c.org/ns/1.0" xml:id="W0001">
    <teiHeader><fileDesc><titleStmt><title type="short">De iure</title><author>Auctor</author></titleStmt>
    <editionStmt><edition>Complete digitized edition, 2025.</edition></editionStmt>
    <publicationStmt><availability><licence target="{license}"/></availability></publicationStmt>
    <sourceDesc><biblStruct><monogr><imprint><date when="1600"/></imprint></monogr></biblStruct></sourceDesc>
    </fileDesc><profileDesc><langUsage><language ident="la" n="main"/></langUsage></profileDesc>
    <revisionDesc status="{status}"/></teiHeader>
    <text xml:lang="la"><group><text n="1"><body><p>Prima pars.</p></body></text>
    <text n="2"><body><p>Secunda pars.<note>Nota.</note></p></body></text></group></text>
    </TEI>'''.encode()

class MirrorTest(unittest.TestCase):
    def setUp(self):
        self.raw=sample()
        self.meta,root,parts=edition('salamanca','W0001',self.raw)
        self.meta['author_id']='auctor'
        self.meta['variants']=[v for v,_ in variants(self.meta,root,parts,self.raw)]

    def test_individual_salamanca_without_bulk_archive(self):
        for key in ('W0012', 'W0027'):
            raw = self.raw.replace(b'W0001', key.encode())
            meta, root, parts = edition('salamanca', key, raw)
            meta['author_id'] = 'auctor'
            meta['variants'] = [v for v, _ in variants(meta, root, parts, raw)]
            with TemporaryDirectory() as tmp, patch('mirror_medieval_etexts.fetch', return_value=raw) as get:
                acquire({'editions': [meta]}, Path(tmp))
                get.assert_called_once_with(f'https://www.salamanca.school/data/{key}/{key}.xml', 'salamanca.school')
                self.assertEqual((Path(tmp) / meta['variants'][0]['path']).read_bytes(), raw)
                get.return_value = raw.replace(b'Prima pars', b'Changed')
                with self.assertRaisesRegex(ValueError, 'edition changed'):
                    acquire({'editions': [meta]}, Path(tmp))

    def test_split_and_original(self):
        files=verify(self.meta,self.raw)
        self.assertEqual(len(files),3)
        self.assertEqual(files[0][1],self.raw)
        self.assertIn(b'Prima pars.',files[1][1])
        self.assertNotIn(b'Secunda pars.',files[1][1])
        self.assertIn(b'<note>Nota.</note>',files[2][1])
        self.assertEqual(files[2][0]['volume'],'2')

    def test_reject_licences_quality_and_identity(self):
        for raw in (sample('https://creativecommons.org/licenses/by-nc/4.0'),
                    sample(''), sample(status='draft'), self.raw.replace(b'W0001',b'W0002'),
                    b'<!DOCTYPE TEI>'+self.raw):
            with self.assertRaises(ValueError):
                edition('salamanca','W0001',raw)

    def test_mgh_corpus(self):
        raw = b'''<teiCorpus xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><publicationStmt><idno type="BSB">bsb00000001</idno>
          <idno type="MGH">DD test</idno><availability><licence target="http://creativecommons.org/licenses/by/4.0/"/></availability>
          </publicationStmt><sourceDesc><bibl><titleStmt><title>Charters</title></titleStmt></bibl></sourceDesc></fileDesc></teiHeader>
          <TEI><text><body><p>Prima.</p></body></text></TEI>
          <TEI><text><body><p>Secunda.</p></body></text></TEI></teiCorpus>'''
        meta,root,parts=edition('openmgh','bsb00000001',raw)
        meta.update(author='Various authors',author_id='various-authors',language='mul')
        files=variants(meta,root,parts,raw)
        self.assertEqual(len(files),1)
        self.assertEqual(files[0][1],raw)
        with self.assertRaises(ValueError):
            edition('openmgh','bsb00000001',raw.replace(
                b'<TEI><text>', b'<TEI><teiHeader><licence target="https://creativecommons.org/licenses/by-nc/4.0"/></teiHeader><text>',1))
        with self.assertRaises(ValueError):
            edition('openmgh','bsb00000002',raw)

    def test_salamanca_project_default_is_narrow(self):
        raw = sample().replace(b'W0001', b'W0004').replace(
            b'<availability><licence target="https://creativecommons.org/licenses/by/4.0"/></availability>',
            b'<publisher><ref target="https://www.salamanca.school">Project</ref></publisher>'
            b'<idno>https://id.salamanca.school/texts/W0004</idno>')
        meta,_,_=edition('salamanca','W0004',raw)
        self.assertEqual(meta['licence'], 'CC-BY-4.0')
        for invalid in (
            raw.replace(b'W0004', b'W0005'),
            raw.replace(b'https://www.salamanca.school', b'https://example.org'),
            raw.replace(b'</publicationStmt>', b'<availability><licence target="https://creativecommons.org/licenses/by-nc/4.0"/></availability></publicationStmt>'),
            raw.replace(b'</publicationStmt>', b'<availability>All rights reserved</availability></publicationStmt>'),
        ):
            with self.assertRaises(ValueError):
                edition('salamanca','W0004',invalid)

    def test_mgh_catalogue_fallback_is_narrow(self):
        raw = b'''<teiCorpus xmlns="http://www.tei-c.org/ns/1.0">
          <teiHeader><fileDesc><publicationStmt>
          <publisher>Monumenta Germaniae Historica (MGH)</publisher>
          <publisher>Bavarian State Library (BSB), Muenchen</publisher>
          <availability><licence>Distributed under the Creative Commons Attribution 4.0 International (CC BY 4.0) license.</licence></availability>
          </publicationStmt><sourceDesc/></fileDesc></teiHeader>
          <TEI><text><body><p>Prima.</p></body></text></TEI></teiCorpus>'''.replace(b'Muenchen', 'München'.encode())
        with patch.dict('mirror_medieval_etexts.MGH_CATALOGUE', {'bsb00000001': ('Charters', 'DD 1', 1)}):
            meta, _, _ = edition('openmgh','bsb00000001',raw)
            self.assertEqual(meta['edition'], 'DD 1')
            for invalid in (raw.replace(b'Distributed under', b'Not distributed under'),
                            raw.replace(b'Monumenta Germaniae Historica', b'Other'),
                            raw.replace(b'<TEI>', b'<TEI><teiHeader><licence target="https://creativecommons.org/licenses/by-nc/4.0"/></teiHeader>'),
                            raw.replace(b'<publicationStmt>', b'<publicationStmt><idno type="BSB">bsb00000002</idno>')):
                with self.assertRaises(ValueError):
                    edition('openmgh','bsb00000001',invalid)
            with self.assertRaises(ValueError):
                edition('openmgh','bsb00000002',raw)

    def test_pin(self):
        with self.assertRaises(ValueError):
            verify(self.meta,self.raw.replace(b'Prima pars.',b'Altera pars.'))
        altered=copy.deepcopy(self.meta); altered['variants'][0]['path']='other.xml'
        with self.assertRaises(ValueError):
            verify(altered,self.raw)

    def test_catalogue_idempotence_and_conflict(self):
        tables={t:{} for t in TABLES}; manifest={}
        append_catalog(tables,manifest,self.meta)
        append_catalog(tables,manifest,self.meta)
        self.assertEqual(len(manifest),3)
        self.assertEqual(len(tables['works']),1)
        altered=copy.deepcopy(self.meta); altered['variants'][0]['sha256']='bad'
        with self.assertRaises(ValueError):
            append_catalog(tables,manifest,altered)

if __name__=='__main__':
    unittest.main()
