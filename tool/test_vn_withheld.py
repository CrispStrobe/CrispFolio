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
        from publish_vetera_library import releases
        from vetera_library_index import pins
        from vetera_catalogue import digest
        published = sum(len(reg['works']) for _, raw, reg in releases() if digest(raw) in pins())
        self.assertEqual(self.data['inventory_states']['published-verified'], published)
        self.assertEqual(self.data['uninspected_candidates'], self.data['inventory_states'].get('candidate', 0))
        self.assertGreaterEqual(len(self.rows), 58)
        self.assertTrue(all(r['catalogue_state'] != 'published-verified' for r in self.rows.values()))

    def test_blocked_not_retried(self):
        blocked = [r for r in self.rows.values() if r['category'] == 'access-blocked']
        self.assertGreaterEqual(len(blocked), 7)
        self.assertTrue(all(r['vn_retry_allowed'] is False for r in blocked))
        for lang in ('grc', 'en'):
            self.assertEqual(self.rows['michael-in-ethica-v',lang]['category'], 'access-blocked')

    def test_legacy_scope_holds(self):
        for key in [('elementatio-theologica-proclus','grc'),('proclus-in-platonis-cratylum','en')]:
            self.assertEqual(self.rows[key]['category'], 'legacy-reader-hold')
        dart = ROOT.parent / 'packages/folio_import/lib/src/works/vetera_novis.g.dart'
        self.assertNotIn('vetera-novis.elementatio-theologica-proclus\t', dart.read_text())

    def test_partial_different_from_excluded(self):
        gaps = {(r['slug'], r['language']): r['missing_sections'] for r in self.data['partial_published']}
        self.assertEqual(gaps['caietani-commentaria-in-primam-partem', 'es'], 305)
        self.assertEqual(gaps['caietani-quaestiones-de-sacramentis', 'en'], 30)
        for row in load('vetera_library_inventory.json')['rows']:
            info = row.get('inspection', {})
            cov = info.get('coverage') or {}
            if info.get('state') == 'published-verified' and cov.get('original_only', 0):
                self.assertEqual(gaps[row['slug'], row['language']], cov['original_only'])
        for r in self.data['partial_published']:
            self.assertNotIn((r['slug'], r['language']),self.rows)

    def test_alternatives_preserve_separate_licences(self):
        for key in [('plotinus-enneades','grc'),('michael-in-ethica-v','grc')]:
            self.assertEqual(self.rows[key]['alternatives'][0]['licence'],'CC-BY-SA-4.0')
        self.assertEqual(self.rows['itinerarium-mentis-in-deum','en']['alternatives'][0]['licence'],'CC-BY-NC-4.0')
        for lang in ('grc', 'en'):
            lead, = [a for a in self.rows['michael-in-ethica-v',lang]['alternatives']
                     if 'humanitext.ai' in a.get('url', '')]
            self.assertEqual(lead['status'], 'link-only-export-pending')
            self.assertEqual(lead['licence'], 'CC-BY-4.0')
            self.assertNotIn('reader_id', lead)
        self.assertEqual(self.rows['suarez-disputationes-metaphysicae','la']['alternatives'][0]['status'],'permission-needed')

    def test_generated_outputs(self):
        self.assertEqual(self.data,load('vn_withheld_editions.json'))
        self.assertEqual(markdown(self.data),(ROOT.parent/'docs/VN-WITHHELD-EDITIONS.md').read_text())

if __name__ == '__main__':
    unittest.main()
