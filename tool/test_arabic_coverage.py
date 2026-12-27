import json
import unittest

from arabic_coverage import INDEX, ROOT, entry, measure, sha
from thaqalayn_volumes import BATCHES


class CoverageTests(unittest.TestCase):
    def test_reference_is_not_text(self):
        data = '"قَالَ","هذا نص"\n"2","حَقٌّ"\n'.encode()
        self.assertEqual(measure(data, 'csv', sha(data)), dict(words=3, marked_words=1))
        with self.assertRaises(ValueError):
            measure(data, 'csv', '0'*64)

    def test_unmeasured_and_zero(self):
        v = dict(path='file', sha256='digest')
        for raw, status in [('123', 'unknown'), ('نص', 'unmarked'), ('حَقٌّ', 'all-marked')]:
            data = raw.encode()
            self.assertEqual(entry('test', v, measure(data, 'txt', sha(data)))['status'], status)

    def test_registered_counts(self):
        data = json.loads((INDEX.parent/'thaqalayn_mixed.json').read_text())
        self.assertEqual(data['inventory']['5.3']['/chapter/5/3/112'], [0, 0])
        for book, (count, _) in BATCHES['mixed'].items():
            self.assertEqual(sum(v[0] for v in data['inventory'][book].values()), count)

    def test_index_matches_reader_payloads(self):
        rows = {}
        for file in (ROOT / 'packages/folio_import/lib/src/works').glob('*.g.dart'):
            for line in file.read_text().splitlines():
                cells = line.split('\t')
                if len(cells) >= 7 and cells[1] == 'ar':
                    rows[cells[0]] = cells[6].split('|')
        seen = set()
        for x in map(json.loads, INDEX.read_text().splitlines()):
            key = x['reader']
            self.assertNotIn(key, seen)
            seen.add(key)
            self.assertEqual(x, entry(key, x, x))
            self.assertEqual(rows[key][0], x['path'])
            if len(rows[key]) > 1:
                self.assertEqual(rows[key][1], x['sha256'])
        self.assertIn('hq-arabic.al-saduq.al-tawhid.thaqalayn.ar-text', seen)
