import unittest
from generate_vn_withheld import build, load, markdown, ROOT

class WithheldRegisterTests(unittest.TestCase):
    def setUp(self):
        self.data = build()
        self.rows = {(r['slug'], r['language']): r for r in self.data['records']}

    def test_inventory_reconciled(self):
        self.assertEqual(self.data['inventory_rows'], sum(self.data['inventory_states'].values()))
        self.assertEqual(len(self.rows), len(self.data['records']))
        self.assertEqual(len(self.rows), sum(self.data['counts'].values()))
        self.assertEqual(self.data['inventory_states']['published-verified'], 36)
        self.assertEqual(self.data['uninspected_candidates'], 253)
        self.assertEqual(len(self.rows), 58)
        self.assertTrue(all(r['catalogue_state'] != 'published-verified' for r in self.rows.values()))

    def test_blocked_not_retried(self):
        blocked = [r for r in self.rows.values() if r['category'] == 'access-blocked']
        self.assertEqual(len(blocked), 7)
        self.assertTrue(all(r['vn_retry_allowed'] is False for r in blocked))
        for lang in ('grc', 'en'):
            self.assertEqual(self.rows['michael-in-ethica-v',lang]['category'], 'access-blocked')

    def test_legacy_scope_holds(self):
        for key in [('elementatio-theologica-proclus','grc'),('proclus-in-platonis-cratylum','en')]:
            self.assertEqual(self.rows[key]['category'], 'legacy-reader-hold')
        dart = ROOT.parent / 'packages/folio_import/lib/src/works/vetera_novis.g.dart'
        self.assertNotIn('vetera-novis.elementatio-theologica-proclus\t', dart.read_text())

    def test_partial_different_from_excluded(self):
        self.assertEqual(sorted(r['missing_sections'] for r in self.data['partial_published']), [30,305])
        for r in self.data['partial_published']:
            self.assertNotIn((r['slug'], r['language']),self.rows)

    def test_alternatives_preserve_separate_licences(self):
        for key in [('plotinus-enneades','grc'),('michael-in-ethica-v','grc')]:
            self.assertEqual(self.rows[key]['alternatives'][0]['licence'],'CC-BY-SA-4.0')
        self.assertEqual(self.rows['itinerarium-mentis-in-deum','en']['alternatives'][0]['licence'],'CC-BY-NC-4.0')
        self.assertEqual(self.rows['michael-in-ethica-v','en']['alternatives'],[])
        self.assertEqual(self.rows['suarez-disputationes-metaphysicae','la']['alternatives'][0]['status'],'permission-needed')

    def test_generated_outputs(self):
        self.assertEqual(self.data,load('vn_withheld_editions.json'))
        self.assertEqual(markdown(self.data),(ROOT.parent/'docs/VN-WITHHELD-EDITIONS.md').read_text())

if __name__ == '__main__':
    unittest.main()
