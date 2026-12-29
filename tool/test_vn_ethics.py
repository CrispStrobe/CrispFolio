import unittest

from vn_ethics import DEST, generate, resolve


class TestEthics(unittest.TestCase):
    def test_corrupt_marginal_label_needs_unique_full_lemma(self):
        lemma = 'ἔτι ἐκ τοῦ κατ’ ἀξίαν τοῦτο δῆλον'
        lines = {'1131a24': 'νέμωνται. ἔτι ἐκ τοῦ κατ’ ἀξίαν', '1131a25': 'τοῦτο δῆλον.'}
        self.assertEqual(resolve('113a24', lemma, lines), '1131a24')
        with self.assertRaisesRegex(ValueError, 'uncertain'):
            resolve('113a24', lemma, {**lines, '1131a25': ''})
        with self.assertRaisesRegex(ValueError, 'uncertain'):
            resolve('113a24', lemma, {**lines, '1132a24': lines['1131a24'],
                                       '1132a25': lines['1131a25']})
        with self.assertRaisesRegex(ValueError, 'unattested'):
            resolve('113b24', lemma, lines)

    def test_cross_column_start_requires_unique_adjacent_text(self):
        lemma = 'Εἰς σχῆ μὰ δ’ ἀναλογίας οὐ δεῖ ἄγειν'
        start = "εἰς σχῆμα δ' ἀναλογίας οὐ δεῖ ἄγειν, ὅταν"
        lines = {'1133a33': 'σκυτοτόμον', '1133b1': start}
        self.assertEqual(resolve('1133a33', lemma, lines), '1133b1')
        for bad in [{**lines, '1133b2': start}, {'1133b1': start},
                    {'1133a33': 'α', '1133a34': 'β', '1133b1': start}]:
            with self.assertRaisesRegex(ValueError, 'uncertain'):
                resolve('1133a33', lemma, bad)
        with self.assertRaisesRegex(ValueError, 'uncertain'):
            resolve('1133a33', 'ἄλλο', lines)

    def test_exact_source_required(self):
        with self.assertRaisesRegex(ValueError, 'digest'):
            generate(b'invalid', b'', b'')

    def test_three_documented_differences_and_thirteen_external_refs(self):
        rows = [r.split('\t') for r in DEST.read_text().splitlines() if '\t' in r]
        self.assertEqual(len(rows), 76)
        self.assertEqual([r for r in rows if r[1] != r[2]], [
            ['1.p26', '1131a9', '1131a10', '-'],
            ['1.p30', '113a24', '1131a24', '-'],
            ['1.p69', '1133a33', '1133b1', '-'],
        ])
        self.assertEqual([int(r[3]) for r in rows if r[3] != '-'], list(range(140585, 140598)))
