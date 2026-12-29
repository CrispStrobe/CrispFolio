import json
from pathlib import Path
import sys
import unittest

sys.path.insert(0,str(Path(__file__).resolve().parent))
from integrate_sentences import pins, snapshot, REGISTRY, OUTPUT


class SelectionTests(unittest.TestCase):
    def test_partial_cannot_revert_to_full(self):
        e = next(e for e in json.loads(REGISTRY.read_text())['editions'] if e['held'])
        audit = {'editions':[e],'holds':{}}
        item = dict(reader_id='scta.hiltalingencommentary',source_url=e['url'],language='la',
                    path='authors/john-of-basel/works/scta-hiltalingencommentary/scta-reading/la-tei.xml',
                    quality='reading-text-tei',tier='B',licence='CC-BY-NC-SA-4.0',
                    components=27,total_components=35,bytes=e['selection_bytes'],
                    sha256=e['selection_sha256'],credit='SCTA',notes='partial')

        def check(rows):
            raw = json.dumps(dict(registry=audit,published=rows)).encode()
            return pins('a'*40,'audit/'+snapshot(raw),raw,audit)

        self.assertIn('27/35',check([item])['files'][0]['edition'])
        for bad in ([],[item,item],[dict(item,sha256=e['sha256'],bytes=e['bytes'])],
                    [dict(item,components=35)],[dict(item,tier='A')]):
            with self.assertRaises(ValueError):
                check(bad)

    def test_catalogue(self):
        import generate_works
        rows = {r[0]:r for r in generate_works.scta()}
        batch = json.loads(OUTPUT.read_text())
        self.assertEqual(len(batch['files']),32)
        self.assertEqual(sum(f['components'] for f in batch['files']),3954)
        self.assertNotIn('scta.dinkelsbuhllectura',rows)
        for f in batch['files']:
            self.assertEqual(rows[f['id']][6], '|'.join((f['path'],batch['revision'],f['sha256'])))
            self.assertEqual(rows[f['id']][7],'CC-BY-NC-SA-4.0')
