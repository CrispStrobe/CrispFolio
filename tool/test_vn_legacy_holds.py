import copy
import unittest
from vn_legacy_holds import HOLDS, held, path_for, remove_active

class LegacyHoldTests(unittest.TestCase):
    def fixtures(self):
        tables = {t: {} for t in ('authors', 'works', 'sources', 'variants')}
        manifest = {}
        for ident, sha in HOLDS.values():
            source = ident.rsplit('/',1)[0]
            tables['sources'][source] = {'id': source}
            row = {'id': ident, 'sha256': sha, 'path': path_for(ident)}
            tables['variants'][ident] = row
            manifest[ident] = {'id': ident, 'variant': dict(row)}
        other = 'proclus/proclus-in-platonis-cratylum/vetera-novis/grc-tei'
        tables['variants'][other]={'id':other}
        manifest[other]={'id':other}
        tables['sources'][other.rsplit('/',1)[0]]={'id':other.rsplit('/',1)[0]}
        return tables,manifest,other

    def test_exact_scope_and_idempotence(self):
        tables,manifest,other = self.fixtures()
        remove_active(tables,manifest)
        self.assertEqual(list(tables['variants']), [other])
        self.assertEqual(list(manifest), [other])
        self.assertEqual(list(tables['sources']), [other.rsplit('/',1)[0]])
        expected=copy.deepcopy((tables,manifest))
        remove_active(tables,manifest)
        self.assertEqual((tables,manifest),expected)

    def test_changed_digest_or_path_refused(self):
        for field in ('sha256','path'):
            tables,manifest,_ = self.fixtures()
            ident=next(iter(tables['variants']))
            tables['variants'][ident][field]='changed'
            with self.assertRaises(ValueError):remove_active(tables,manifest)

    def test_source_kept_if_another_variant_uses_it(self):
        tables,manifest,_=self.fixtures()
        ident=next(iter(tables['variants']))
        source=ident.rsplit('/',1)[0]
        tables['variants'][source+'/other']={'id':source+'/other'}
        remove_active(tables,manifest)
        self.assertIn(source,tables['sources'])

    def test_unrelated_language_not_held(self):
        self.assertTrue(held({'slug':'proclus-in-platonis-cratylum','language':'en'}))
        self.assertFalse(held({'slug':'proclus-in-platonis-cratylum','language':'grc'}))

if __name__ == '__main__':unittest.main()
