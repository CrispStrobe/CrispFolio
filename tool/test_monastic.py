import json
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parent))
from integrate_monastic import HERE, scta_pins
from mirror_medieval_texts import snapshot


class MonasticTests(unittest.TestCase):
    def test_scta_pins_require_whole_corpus(self):
        e = json.loads((HERE / 'medieval_scta_monastic_audit.json').read_text())['editions'][0]
        audit = dict(editions=[e], holds={})
        key = e['id'].lower()
        count = sum(e['coverage'].values())
        v = dict(reader_id='scta.' + key, language='la', tier='B', quality='reading-text-tei',
                 path=f"authors/{e['author_id']}/works/scta-{key}/scta-reading/la-tei.xml",
                 licence='CC-BY-NC-SA-4.0', source_url=e['url'], credit='SCTA', notes='draft',
                 bytes=e['bytes'], sha256=e['sha256'], components=count, total_components=count)

        def pins(rows):
            raw = json.dumps(dict(registry=audit, published=rows)).encode()
            return scta_pins('a' * 40, 'audit/' + snapshot(raw), raw, audit)

        self.assertEqual(pins([v])['files'][0]['id'], v['reader_id'])
        for bad in ([], [v, v], [dict(v, components=count-1)], [dict(v, tier='A')],
                    [dict(v, licence='CC-BY-NC-ND-4.0')], [dict(v, sha256='0'*64)]):
            with self.assertRaises(ValueError):
                pins(bad)

    def test_published_coverage(self):
        import generate_works as g
        lta = list(g.lta_annotated())
        self.assertEqual(len(set(w[0] for w in lta)), 142)
        rows = {r[0]:r for r in g.scta()}
        review = json.loads((HERE / 'medieval_scta_monastic_audit.json').read_text())
        for e in review['editions']:
            r = rows['scta.' + e['id'].lower()]
            self.assertEqual(r[7], 'CC-BY-NC-SA-4.0')
            self.assertEqual(r[6].split('|')[-1], e['sha256'])
        selections = json.loads((HERE / 'medieval_scta_doctrina_audit.json').read_text())
        self.assertNotIn('scta.summahalensis', rows)
        for e in selections['editions']:
            self.assertIn(e['id'], review['holds'])
            for part in e['parts']:
                place = rows[part['id']][6]
                self.assertEqual(place.split('|')[-1], part['sha256'])
                self.assertNotEqual(place.split('|')[-1], e['sha256'])
