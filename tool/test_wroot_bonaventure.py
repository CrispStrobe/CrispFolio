import unittest
from xml.etree import ElementTree as ET
from mirror_wroot_bonaventure import (NS, load_chunk, make_tei, apparatus_definitions)
from mirror_reichenau_remaining import pending

FIXTURE=b'''---
id: bon-test-1
volume: 1
source: Quaracchi page 12
attribution: dubium
---
## Latin
<!-- page 12 -->
**Verbum** [^1] alterum.

## English
<!-- page 12 -->
A word [^1] and another.
## Apparatus
[^1]: Variant reading.
## Notes
Do not treat this as source words.
'''

class WrootTest(unittest.TestCase):
    def test_exact_chunk_and_apparatus(self):
        meta,sections=load_chunk('vol1/bon-test-1.md',FIXTURE)
        work=dict(title='Test',tome='1',id_prefix='bon-test',attribution='dubium')
        for lang in ('la','en'):
            raw=make_tei(work,[('test',meta,sections,FIXTURE)],lang)
            root=ET.fromstring(raw); ns={'t':NS}
            chunk=root.find('.//t:ab',ns)
            self.assertEqual(chunk.get('n'),'bon-test-1')
            self.assertEqual(chunk.get('ana'),'dubium')
            self.assertEqual(chunk.find('t:pb',ns).get('n'),'12')
            self.assertEqual(chunk.find("t:note[@type='apparatus']",ns).text,'Variant reading.')
            self.assertNotIn('Do not treat',raw.decode())
            self.assertIn('working draft',raw.decode())
            self.assertIn('creativecommons.org/licenses/by-nc/4.0/',raw.decode())
            self.assertIn('Verbum ' if lang=='la' else 'A word ',raw.decode())

    def test_no_invented_pair_or_duplicate_definition(self):
        with self.assertRaises(ValueError):
            load_chunk('vol1/bon-test-1.md',FIXTURE.replace(b'## English',b'## Latin'))
        self.assertIsNone(apparatus_definitions('[^1]: First\n[^1]: Second')['1'])
        with self.assertRaises(ValueError):
            load_chunk('vol1/bon-test-2.md',FIXTURE)

    def test_only_reviewed_status_repair(self):
        path='vol5/bon-serm-s3.md'; raw=FIXTURE.replace(b'bon-test-1',b'bon-serm-s3').replace(b'volume: 1',b'volume: 5\ntranscription_status: "a "quoted" detail"')
        meta,_=load_chunk(path,raw)
        self.assertEqual(meta['transcription_status'],'a "quoted" detail')
        with self.assertRaises(Exception):
            load_chunk('vol1/bon-serm-s3.md',raw)

    def test_only_absent_bls(self):
        registry={'blb':{'candidates':[{'source':f'blb-{i}'} for i in range(1,5)]}}
        published=[{'files':[{'id':'medieval-ocr.blb-1'}]}]
        existing=['authors/a/works/x/blb-2/la-ocr.txt','authors/a/works/x/blb-2/la-alto.xml','authors/a/works/x/blb-3/la-ocr.txt']
        self.assertEqual(list(pending(registry,published,existing)),[{'source':'blb-4'}])

if __name__=='__main__': unittest.main()
