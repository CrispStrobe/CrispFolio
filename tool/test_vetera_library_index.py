import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

from mirror_dcgas_arabic import merge, jsonl
from publish_vetera_library import record, releases, restore
from test_vetera_catalogue import fixture, ROW
from vetera_catalogue import parse_export, digest
from vetera_library_index import rows, verify, pins, parallel_origins, ROOT


def sample():
    row={**ROW,'author_id':'test-author','title':'Example','work_url':'https://example.org/work',
         'review':'Synthetic reader test, not a publication receipt'}
    data=fixture();row['metadata']=parse_export(row,data)
    raw=json.dumps({'checked':'test','works':[row]}).encode()
    r=record(row);tables={k:{} for k in ('authors','works','sources','variants')};manifest={};merge(tables,manifest,[r])
    files={'audit/vetera-library-'+digest(raw)+'.json':raw, 'manifest.jsonl':jsonl(manifest),r['variants']['path']:data}
    files.update({'catalog/'+k+'.jsonl':jsonl(t) for k,t in tables.items()})
    return raw,files,r


class TestVeteraLibraryIndex(unittest.TestCase):
    def test_exact_remote_catalogue_and_payload(self):
        raw,files,r=sample();self.assertEqual(verify(raw,files.__getitem__),1)
        for path in ('manifest.jsonl','catalog/sources.jsonl',r['variants']['path'],'audit/vetera-library-'+digest(raw)+'.json'):
            broken={**files,path:b'{}\n'}
            with self.subTest(path=path),self.assertRaises((ValueError,KeyError)):verify(raw,broken.__getitem__)
    def test_pending_release_has_no_reader_offer(self):
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp);raw,_,_=sample();(root/'vetera_library_release.json').write_bytes(raw)
            self.assertEqual(list(rows('vetera-library-a',root)),[])
            (root/'vetera_library_revision.json').write_text(json.dumps({'schema':1,'releases':[{'registry_sha256':'0'*64,'hf_revision':'a'*40}]}))
            with self.assertRaises(ValueError):list(rows('vetera-library-a',root))
    def test_duplicate_release_id_rejected(self):
        raw,_,_=sample()
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp);(root/'vetera_library_release.json').write_bytes(raw);d=root/'vetera_library_releases';d.mkdir();(d/'20261228-b02.json').write_bytes(raw)
            with self.assertRaises(ValueError):list(releases(root))
    def test_unpublished_second_batch_does_not_break_restore(self):
        raw,files,r=sample()
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp);registry=root/'release.json';registry.write_bytes(raw);absent=root/'unpublished.json'
            other=json.loads(raw);other['works'][0]['slug']='other-work';absent.write_text(json.dumps(other))
            for path,data in files.items():
                dest=root/path;dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(data)
            tables={k:{} for k in ('authors','works','sources','variants')}
            receipts=[(registry,raw,json.loads(raw)),(absent,absent.read_bytes(),other)]
            with patch('publish_vetera_library.releases', return_value=iter(receipts)):
                self.assertEqual(restore(root,tables),1)
            self.assertEqual(tables['variants'][r['variants']['id']],r['variants'])
    def test_real_receipts_produce_unique_tier_preserving_rows_when_pinned(self):
        # Synthetic pins are confined to an ephemeral directory. Never generate
        # production index rows or record actual publication with these pins.
        with tempfile.TemporaryDirectory() as tmp:
            root=Path(tmp);d=root/'vetera_library_releases';d.mkdir();checked=list(releases())
            for path,raw,reg in checked:
                dest=root/path.relative_to(ROOT);dest.write_bytes(raw)
                af=ROOT/'vetera_library_alignment.json' if path.parent==ROOT else path.with_name(path.stem+'-alignment.json')
                (root/af.relative_to(ROOT)).write_bytes(af.read_bytes());list(parallel_origins(path,reg))
            (root/'vetera_novis_works.json').write_bytes((ROOT/'vetera_novis_works.json').read_bytes())
            (root/'vetera_library_revision.json').write_text(json.dumps({'schema':1,'releases':[{'registry_sha256':digest(raw),'hf_revision':f'{i+1:040x}'} for i,(_,raw,_) in enumerate(checked)]}))
            a=list(rows('vetera-library-a',root));b=list(rows('vetera-library-b',root));allrows=a+b
            self.assertEqual(len({r[0] for r in allrows}),len(allrows))
            self.assertEqual(len([r for r in allrows if not r[0].endswith('-section-view')]),sum(len(reg['works']) for _,_,reg in checked))
            self.assertTrue(all('SA' not in r[7] and 'NC' not in r[7] for r in a))
            self.assertTrue(any(r[0].endswith('-section-view') and r[7]=='CC-BY-SA-4.0' for r in b))
            self.assertTrue(any('(partial)' in r[5] for r in a+b))

if __name__=='__main__':unittest.main()
