import json,re,unittest
from pathlib import Path
from judaica_rights_holds import holds,direct_held,pinned_held
from otzar_index import rows as otzar_rows
from torahcloud_index import rows as tc_rows

ROOT=Path(__file__).resolve().parent
WORKS=ROOT.parent/'packages/folio_import/lib/src/works'

class SourceRightsHoldTest(unittest.TestCase):
    def test_exact_identity_and_no_generated_exposure(self):
        held={rid:h for rid,h in holds(ROOT).items() if not h.get("provider")}
        self.assertEqual(len(held),20)
        direct=json.loads((ROOT/'sefaria_library_works.json').read_text())['works']
        legacy=[dict(r,id=r['work_id'],path=r['file']) for r in json.loads((ROOT/'sefaria_hebrew_works.json').read_text())['works']]
        pins=[r for name in ('otzar_editions','otzar_followup_editions','torahcloud_editions')
              for r in json.loads((ROOT/(name+'.json')).read_text())['works']]
        for rid,h in held.items():
            collection,key=rid.split('.',1)
            if h['kind']=='direct':
                r=next(r for r in direct if r['id']==key and r['collection']==collection)
                self.assertTrue(direct_held(held,rid,r))
                with self.assertRaises(ValueError):direct_held(held,rid,dict(r,files={'':{'path':'changed'}}))
            else:
                r=next(r for r in (legacy if collection=='sefaria-classics' else pins) if r['id']==key)
                self.assertTrue(pinned_held(held,rid,r))
                with self.assertRaises(ValueError):pinned_held(held,rid,dict(r,sha256='0'*64))
            stem=collection.replace('-','_')
            # The generator may split large collections into numbered shards.
            # Require at least one actual generated file and inspect every shard.
            paths=[p for p in WORKS.glob(stem+'*.g.dart')
                   if re.fullmatch(re.escape(stem)+r'(?:_[0-9]+)?\.g\.dart',p.name)]
            self.assertTrue(paths,collection)
            for path in paths:
                self.assertFalse(any(l.startswith(rid+'\t') for l in path.read_text().splitlines()),(rid,path.name))
        actual={r[0] for r in otzar_rows('otzar-etext-a')}|{r[0] for r in tc_rows('judaica-etext-a')}
        self.assertFalse(actual & held.keys())
        self.assertTrue(actual)

if __name__=='__main__':unittest.main()
