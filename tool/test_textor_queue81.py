import json
import unittest
from pathlib import Path
from mirror_textor_expanded import GRANTS,QUALITY
HERE=Path(__file__).parent

class Queue81Tests(unittest.TestCase):
    def test_exact_disposition(self):
        queue=json.loads((HERE/'medieval_textor_candidate_queue.json').read_text())
        audit=json.loads((HERE/'medieval_textor_queue81_audit.json').read_text())
        rows=audit['editions']
        self.assertEqual(len(rows),81)
        self.assertEqual({e['id'] for e in rows},{e['id'] for e in queue['candidates']})
        self.assertEqual(len({e['source_sha256'] for e in rows}),81)
        approved=[e for e in rows if e['decision']=='publish-tier-b']
        self.assertEqual(len(approved),49)
        self.assertEqual(len({(e['author_id'],e['work']) for e in approved}),49)
        for e in approved:
            self.assertIn(e['rights_uri'],GRANTS)
            self.assertIn(e['kind'],QUALITY)
            self.assertTrue(e['editors'] or e.get('print_editor'))
            if e['kind']=='same-base-annotated':
                for z in e['comparisons']:
                    self.assertGreaterEqual(1-z.get('changed_ref',0)/z['ref_tokens'],.997)
                    self.assertGreaterEqual(1-z.get('changed_textor',0)/z['textor_tokens'],.997)
            if 'ocr' in e['kind']:
                self.assertIn('provisional',QUALITY[e['kind']][0].lower())
        self.assertTrue(all(e['review_note'] for e in rows))

if __name__=='__main__':
    unittest.main()
