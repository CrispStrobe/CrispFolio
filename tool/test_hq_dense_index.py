import json
import hashlib
from pathlib import Path
import unittest
import hq_etext_index as index

ROOT = Path(__file__).resolve().parents[1]

class DenseIndexTest(unittest.TestCase):
    def test_exact_pins_and_coverage(self):
        registry = (ROOT / 'tool/hq_arabic_dense_supplement.json').read_bytes()
        pin = json.loads((ROOT / 'tool/hq_arabic_dense_revision.json').read_text())
        self.assertEqual(hashlib.sha256(registry).hexdigest(), pin['registry_sha256'])
        rows = list(index.rows('hq-arabic', ROOT))
        by_id = {r[0]:r for r in rows}
        self.assertEqual(len(by_id),len(rows))
        coverage = {r['reader']:r for r in map(json.loads,(ROOT/'tool/arabic_coverage.jsonl').read_text().splitlines())}
        from hq_reader_files import generated_rows
        self.assertEqual(generated_rows("hq-arabic"), ["\t".join(r) for r in rows])
        for book in json.loads(registry)['books']:
            key = 'hq-arabic.'+book['booknr']
            row = by_id[key]
            self.assertEqual(row[6], '|'.join([book['path'],book['sha256'],pin['revision']]))
            self.assertEqual(row[7],'CC-BY-4.0')
            self.assertEqual(coverage[key]['sha256'],book['sha256'])
            self.assertEqual(coverage[key]['words'],book['pointing']['arabic_words'])
            self.assertEqual(coverage[key]['marked_words'],book['pointing']['marked_words'])
            self.assertEqual(coverage[key]['licence_tier'],'A')
            if book['metadata']['translation']=='TRUE':
                self.assertIn('Modern Arabic translation',row[5])
                self.assertIn(book['translator'],row[8])
                self.assertIn(book['reviewer'],row[8])

if __name__ == '__main__':
    unittest.main()
