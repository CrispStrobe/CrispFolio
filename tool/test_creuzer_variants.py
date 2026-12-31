import json
from pathlib import Path
import tempfile
import unittest

from verify_creuzer_variants import (
    SUPPLEMENT, audit, digest, joined_proof, line_map, print_audit, print_lines, tokens, verify_scans,
)


class TestCreuzerVariants(unittest.TestCase):
    def setUp(self):
        self.data = json.loads(SUPPLEMENT.read_bytes())
        self.rows = self.data['continuations']

    def test_exact_print_endings(self):
        self.assertFalse(self.data['benchmark_gold'])
        self.assertEqual(self.data['licence'], 'LicenseRef-Public-Domain')
        self.assertEqual(self.data['archive_id'],
                         'creuzer-initia-philosophiae-ac-theologiae-ex-platonicis-fontibus-ducta-gr-lat-t.-3-1822')
        self.assertEqual([(r['proposition'], r['page'], r['leaf'], len(tokens(r['text'])))
                          for r in self.rows], [(12, 22, 37, 104), (57, 92, 107, 31), (171, 256, 271, 18)])
        for row in self.rows:
            self.assertTrue(row['scan_member'].endswith(f"_{row['leaf']:04}.jp2"))
            self.assertEqual(digest(row['text']), row['text_sha256'])
            self.assertTrue(row['uncertainties'])

    def test_append_once_only_at_exact_boundary(self):
        for row in self.rows:
            unit = dict(id=row['base_id'], text='ἀρχή.',
                        locator=dict(prop=row['proposition']))
            expected = unit['text'] + '\n\n' + row['text']
            proof = dict(row, base_text_sha256=digest(unit['text']),
                         joined_text_sha256=digest(expected))
            self.assertEqual(joined_proof(unit, proof), expected)
            with self.assertRaisesRegex(ValueError, 'selection'):
                joined_proof(dict(unit, text=expected), proof)
            for changed in (dict(proof, leaf=35), dict(proof, text=proof['text'] + ' '),
                            dict(proof, joined_text_sha256='0'*64)):
                with self.assertRaises(ValueError):
                    joined_proof(unit, changed)
            with self.assertRaises(ValueError):
                joined_proof(dict(unit, id='el.56'), proof)

    def test_rejects_other_print_image(self):
        with tempfile.TemporaryDirectory() as tmp:
            directory = Path(tmp)
            (directory/'leaf37.jp2').write_bytes(b'wrong image')
            with self.assertRaisesRegex(ValueError, 'wrong Creuzer image'):
                verify_scans(directory, self.rows)

    def test_print_lines_and_splits(self):
        layout = line_map()
        for row, count in zip(self.rows, [13, 4, 2], strict=True):
            pages = layout[str(row['proposition'])]['supplement']
            lines = print_lines(row['text'], pages)
            self.assertEqual(len(lines), count)
            self.assertEqual({line['page'] for line in lines}, {row['page']})
            joined = ' '.join(line['reading'] for line in lines).replace('- ', '')
            self.assertEqual(joined, ' '.join(row['text'].split()))
        lines = print_lines(self.rows[1]['text'], layout['57']['supplement'])
        self.assertTrue(lines[2]['reading'].endswith('εἶ-'))
        self.assertEqual(lines[3]['reading'], 'δος ὤν.')

    def test_invalid_line_map_and_wrong_export(self):
        with self.assertRaisesRegex(ValueError, 'digest'):
            print_audit(b'wrong export')
        for ends, splits in [([1], {}), ([1, 1], {}), ([3], {}),
                             ([1, 2], {'0': 'wrong'}), ([2], {'0': 'εἶ'})]:
            with self.assertRaises(ValueError):
                print_lines('εἶδος ὤν.', [dict(page=92, first=3, ends=ends, splits=splits)])

    def test_requires_pinned_witnesses_before_collation(self):
        with self.assertRaisesRegex(ValueError, 'digest mismatch'):
            audit(b'changed source', b'changed comparator')


if __name__ == '__main__':
    unittest.main()
