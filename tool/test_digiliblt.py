import gzip, hashlib, json, unittest
from pathlib import Path
from mirror_digiliblt import inspect, make_row, catalogue, excluded, GRANTS, reader_id, PREFIX
from licence_tiers import tier

def fixture(version='3.0',title='De arte',author='Anonymus',source_id='dlt000001',
            publisher='digilibLT',editorial='doppia rilettura integrale; esclusi apparati, introduzioni, note e commenti di editori moderni',
            lang='<language ident="la">Latin</language>'):
    return f'''<TEI xmlns="http://www.tei-c.org/ns/1.0"><teiHeader><fileDesc>
    <titleStmt><title>{title}</title><author>{author}</author>
    <respStmt><resp>Codifica XML</resp><name>Test editor</name></respStmt></titleStmt>
    <publicationStmt><publisher>{publisher}</publisher><date>2015</date>
      <availability><p><ref target="http://creativecommons.org/licenses/by-nc-sa/{version}/it/"/></p></availability>
      <idno>{source_id}</idno></publicationStmt><sourceDesc><p>Historical reference edition</p></sourceDesc>
    </fileDesc><encodingDesc><editorialDecl><p>{editorial}</p></editorialDecl></encodingDesc>
    <profileDesc><langUsage>{lang}</langUsage></profileDesc></teiHeader>
    <text><body><div n="I"><p>Ars est scientia.</p></div></body></text></TEI>'''.encode()

LEAD=dict(handle='20.500.11752/OPEN-1',uuid='00000000-0000-0000-0000-000000000001',
          title='De arte',authors=['Anonymus'],record='https://hdl.handle.net/20.500.11752/OPEN-1',
          metadata_rights=['http://creativecommons.org/licenses/by-nc/3.0/'],repository_languages=['lat'])
def bitstream(raw):
    return dict(uuid='00000000-0000-0000-0000-000000000002',name='dlt000001.xml',sizeBytes=len(raw),
                checkSum=dict(checkSumAlgorithm='MD5',value=hashlib.md5(raw).hexdigest()))

class DigilibTests(unittest.TestCase):
    def test_exact_grants_and_lossless_bytes(self):
        for v in ('2.5','3.0'):
            raw=fixture(v,publisher='DigilibLT Project')
            b=bitstream(raw); e=inspect(raw,LEAD,b)
            self.assertEqual(e['licence'],f'LicenseRef-CC-BY-NC-SA-{v}-IT')
            self.assertEqual(tier(e['licence']),'B')
            e.update(lead=LEAD,bitstream=b,content_url='https://dspace-clarin-it.ilc.cnr.it/server/api/core/bitstreams/'+b['uuid']+'/content',decision='publish-tier-b')
            _,row,data=make_row(e,raw)
            self.assertEqual(gzip.decompress(data),raw)
            self.assertEqual(row['source_sha256'],hashlib.sha256(raw).hexdigest())
            self.assertEqual(row['reader_id'],PREFIX+'open-1')
            self.assertEqual(row['licence'],e['licence'])

    def test_reject_ambiguous_or_unreviewed(self):
        for raw in [fixture('4.0'),fixture(title='Wrong title'),fixture(author='Other'),
                    fixture(editorial='OCR'),fixture(source_id='dlt000002'),fixture(publisher='Unknown'),
                    fixture(lang='<language ident="it">Italian</language>')]:
            with self.assertRaises(ValueError):inspect(raw,LEAD,bitstream(raw))
        raw=fixture()
        with self.assertRaises(ValueError):inspect(raw,LEAD,bitstream(raw+b' '))
        with self.assertRaises(ValueError):inspect(raw,dict(LEAD,metadata_rights=[]),bitstream(raw))
        with self.assertRaises(ValueError):inspect(raw.replace(b'/by-nc-sa/',b'/by-nc-nd/'),LEAD,bitstream(raw.replace(b'/by-nc-sa/',b'/by-nc-nd/')))

    def test_metadata_language_fallback(self):
        raw=fixture(lang='')
        self.assertIn('CLARIN Latin',inspect(raw,LEAD,bitstream(raw))['language_evidence'])
        with self.assertRaises(ValueError):inspect(raw,dict(LEAD,repository_languages=[]),bitstream(raw))

    def test_catalogue_and_duplicate_source_exclusion(self):
        h={e['handle'] for e in catalogue()}
        self.assertEqual(len(h),375)
        ex=excluded(); self.assertGreaterEqual(len(ex),19)
        self.assertTrue(set(ex)<=h)

if __name__=='__main__':unittest.main()
