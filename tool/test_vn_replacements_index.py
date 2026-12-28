import json
from tempfile import TemporaryDirectory
from pathlib import Path
import unittest

from mirror_vn_replacements import REGISTRY, PREFIX, record, sha, tei, merge
from vn_replacements_index import PIN, rows, verify

class IndexTests(unittest.TestCase):
    def fixtures(self):
        r=json.loads(REGISTRY.read_text())['works'][0]
        r=dict(r,paragraph_counts=[1])
        payload=tei(r,[['Example historical paragraph.']])
        r.update(bytes=len(payload),sha256=sha(payload))
        raw=json.dumps({'works':[r]}).encode()
        rec=record(r);v=rec['variants']
        tables={k:{} for k in ('authors','works','sources','variants')};manifest={}
        merge(tables,manifest,[rec])
        files={'audit/'+PREFIX+'-'+sha(raw)+'.json':raw,v['path']:payload}
        files.update({'catalog/'+k+'.jsonl':b'\n'.join(json.dumps(x).encode() for x in t.values()) for k,t in tables.items()})
        files['manifest.jsonl']=b'\n'.join(json.dumps(x).encode() for x in manifest.values())
        return raw,files,v

    def test_verify_complete_and_corrupted(self):
        raw,files,v=self.fixtures();self.assertEqual(verify(raw,files.__getitem__),1)
        files[v['path']]+=b' ';self.assertRaises(ValueError,verify,raw,files.__getitem__)

    def test_no_reader_without_exact_pin(self):
        raw,files,v=self.fixtures()
        with TemporaryDirectory() as d:
            root=Path(d);(root/REGISTRY.name).write_bytes(raw)
            self.assertEqual(list(rows(root)),[])
            (root/PIN.name).write_text(json.dumps({'registry_sha256':'invalid','hf_revision':'a'*40}))
            self.assertRaises(ValueError,list,rows(root))
            (root/PIN.name).write_text(json.dumps({'registry_sha256':sha(raw),'hf_revision':'a'*40}))
            r,=rows(root);self.assertEqual(r[6],v['path']+'|'+'a'*40+'|'+v['sha256'])
            self.assertEqual(r[7],'LicenseRef-Public-Domain')
