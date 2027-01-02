"""Registry consistency: the source leaf inventory, actual references and rights."""
import json,unittest
from pathlib import Path
from otzar_publish import validate
ROOT=Path(__file__).resolve().parent

class RecursiveRegistryTest(unittest.TestCase):
    def test_inventory(self):
        review=json.loads((ROOT/'otzar_recursive_review.json').read_bytes())['works']
        rows=json.loads((ROOT/'otzar_recursive_editions.json').read_bytes())['works']
        self.assertEqual(len(review),len(rows))
        for spec,row in zip(review,rows):
            validate(row)
            self.assertEqual(row['tier'],'B')
            self.assertEqual(row['licence'],'CC-BY-SA-4.0')
            self.assertEqual(row['index_revision'],spec['index_revision'])
            self.assertEqual([p['title'] for p in row['pages']],spec['pages'])
            self.assertEqual(len(row['pages']),spec['count'])
            self.assertEqual(len({p['key'] for p in row['pages']}),spec['count'])
            self.assertEqual(len({p['title'] for p in row['pages']}),spec['count'])
            self.assertEqual(row['reader_passages'],spec['reader_passages'])
            self.assertEqual(sum(p['blocks'] for p in row['pages']),row['nonempty_segments'])
            for p in row['pages']:
                check=spec['reviewed_pages'][p['title']]
                for key in ('revision','words','blocks'):self.assertEqual(p[key],check[key])
            for alias,target in spec['redirects'].items():
                self.assertNotIn(alias,spec['pages'])
                self.assertIn(target,spec['pages'])
        self.assertEqual(sum(r['reader_passages'] for r in rows),8956)
        self.assertEqual(sum(r['pointing']['hebrew_script_words'] for r in rows),689478)
