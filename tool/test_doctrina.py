import json
from pathlib import Path
import sys
import unittest

sys.path.insert(0, str(Path(__file__).resolve().parent))
from mirror_doctrina import ET, HERE, split
from integrate_doctrina import scta_pins, snapshot


def component(notice, text):
    return f'''<TEI><teiHeader><fileDesc><titleStmt><title>Test</title></titleStmt>
      <publicationStmt><availability status="free"><p>{notice}</p></availability>
      </publicationStmt></fileDesc></teiHeader><text><body><p>{text}</p></body></text></TEI>'''


def cc(code):
    return f'Published under a <ref target="https://creativecommons.org/licenses/{code}/4.0">Creative Commons Attribution 4.0 International</ref>'


class ComponentTests(unittest.TestCase):
    def setUp(self):
        parts = [component('Public Domain','one'),component(cc('by'),'two'),
                 component(cc('by-sa'),'three'),component(cc('by-nd'),'restricted'),
                 component(cc('by')+cc('by-sa'),'conflict'),component('unknown','unclear')]
        raw = ('<teiCorpus xmlns="http://www.tei-c.org/ns/1.0">'+''.join(parts)+'</teiCorpus>').encode()
        work = dict(id='lombardsententia',author='Peter Lombard',title='Sententiae')
        e,self.rows = split(work,raw)
        self.audit = dict(editions=[e])

    def test_components(self):
        self.assertEqual(len(self.rows),3)
        self.assertEqual([x['position'] for x in self.audit['editions'][0]['held']],[4,5,6])
        for _,v,raw in self.rows:
            text = ET.fromstring(raw).findtext('.//{*}body/{*}p')
            self.assertEqual((v['licence'],v['tier']), {
                'one':('public_domain','A'),'two':('CC-BY-4.0','A'),'three':('CC-BY-SA-4.0','B')
            }[text])
            self.assertEqual(len(ET.fromstring(raw)),1)
            for bad in (b'restricted',b'conflict',b'unclear'):
                self.assertNotIn(bad,raw)

    def test_wrong_tier_or_coverage(self):
        def pins(vs):
            raw = json.dumps(dict(registry=self.audit,published=vs)).encode()
            return scta_pins('a'*40,'audit/'+snapshot(raw),raw,self.audit)
        vs = [v for _,v,_ in self.rows]
        self.assertEqual(len(pins(vs)['files']),3)
        for bad in [vs[:-1],vs+vs,[dict(v,tier='A') for v in vs],[dict(v,components=7) for v in vs]]:
            with self.assertRaises(ValueError):
                pins(bad)

    def test_review(self):
        audit = json.loads((HERE/'medieval_scta_doctrina_audit.json').read_text())
        self.assertEqual(sum(len(e['held']) for e in audit['editions']),5)
        self.assertEqual(sum(p['components'] for e in audit['editions'] for p in e['parts']),975)
        self.assertTrue(all('NoDerivs' in h['notice'] for e in audit['editions'] for h in e['held']))
