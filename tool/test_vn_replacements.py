import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from mirror_vn_replacements import REGISTRY, PREFIX, extract, canonical, record, restore, sha, tei, prepare, Q

HTML=b"""<html><div class="source">Thomas Davidson, 'The Soul's Progress in God', Journal of Speculative Philosophy vol. 21 no. 3 (July 1887), pp. 288-325, public domain</div><div class="source">Status: not stated \xc2\xb7 License: Public domain</div><div id="body-en"><details>TOC</details><h2 id="en-s1">Prologus<button>Cite</button></h2><p>1. An example paragraph.</p><h2 id="en-s2">Caput I</h2><p>1. Second example paragraph.</p></div><div id="body-la"><p>Separate Latin.</p></div><p>Modern UI</p></html>"""

class IndependentReplacementsTest(unittest.TestCase):
    def test_extract_only_historical_body(self):
        self.assertEqual(extract(HTML),[['An example paragraph.'],['Second example paragraph.']])
        for bad in (HTML.replace(b'License: Public domain',b'License: unknown'),
                    HTML.replace(b'en-s2',b'en-s3'),
                    HTML.replace(b'1. Second',b'4. Second'),
                    HTML.replace(b'An example paragraph.',b'<em>An example paragraph.</em>')):
            with self.assertRaises(ValueError):extract(bad)

    def test_prepare_restore_integrity(self):
        source=json.loads(REGISTRY.read_text())['works'][0]
        sections=extract(HTML);r=dict(source,paragraph_counts=[1,1],body_sha256=sha(canonical(sections)))
        payload=tei(r,sections);r.update(bytes=len(payload),sha256=sha(payload))
        reg={'works':[r]};audit=json.dumps(reg).encode()
        with TemporaryDirectory() as d:
            root=Path(d);cache=root/'cache';cache.mkdir();out=root/'out'
            (cache/r['filename']).write_bytes(HTML)
            rows=prepare(reg,out,cache)
            self.assertEqual(rows,[record(r)])
            self.assertNotIn(b'1. An example',payload)
            self.assertNotIn(b'Separate Latin',payload)
            dest=out/rows[0]['variants']['path']
            reg_path=root/'registry.json';reg_path.write_bytes(audit)
            tables={k:{} for k in ('authors','works','sources','variants')}
            with self.assertRaises(ValueError):restore(out,tables,reg_path)
            (out/'audit').mkdir();(out/'audit'/f'{PREFIX}-{sha(audit)}.json').write_bytes(audit)
            self.assertEqual(restore(out,tables,reg_path),1)
            dest.write_bytes(payload+b'changed')
            with self.assertRaises(ValueError):restore(out,tables,reg_path)

    def test_registry(self):
        r=json.loads(REGISTRY.read_text())['works'][0]
        self.assertEqual(r['licence'],'LicenseRef-Public-Domain')
        self.assertEqual(sum(r['paragraph_counts']),69)
        self.assertEqual(record(r)['variants']['tier'],'A')
        self.assertEqual(len(r['sha256']),64)
