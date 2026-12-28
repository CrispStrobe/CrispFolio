import unittest

from neoplatonic_timaeus import DEST, TEI, generate, links, target_refs


def fixture(label):
    body = ''.join(
        f'<div type="book" n="{book}"><head>Book</head>' +
        (f'<p>Introduction</p><p>{label}</p>' if book == 'I' else '') +
        '</div>' for book in ('I', 'II', 'III', 'IV', 'V'))
    return (f'<TEI xmlns="{TEI[1:-1]}"><text><body>{body}'
            '<div type="notes"><p>[Tim. 18a–18b] Later note.</p></div>'
            '</body></text></TEI>').encode()


class TimaeusLinksTest(unittest.TestCase):
    def test_book_paragraph_and_attested_columns(self):
        raw = fixture('[Tim. 17d–18a] Lemma.')
        self.assertEqual(links(raw, ['17d', '18a', '18b']), [('I.2', '17d', '18a')])
        self.assertEqual(links(fixture('See [Tim. 17d–18a] later.'), ['17d', '18a']), [])

    def test_invalid_or_unresolved_ranges(self):
        for label in ('[Tim. 17d–18a]', '[Tim. 17d–18f] Lemma.', '[Tim. 18a–17d] Lemma.',
                      '[Tim. 17a–17d] Lemma.', '[Tim. 17d–18b] Lemma.',
                      '[Tim. 17d–18a] Lemma.</p><p>[Tim. 17d–18a] Duplicate.'):
            with self.subTest(label=label), self.assertRaises(ValueError):
                links(fixture(label), ['17d', '18a', '18b'])

    def test_changed_witness_and_duplicate_targets(self):
        with self.assertRaisesRegex(ValueError, 'digest'):
            generate(b'changed')
        with self.assertRaisesRegex(ValueError, 'duplicate'):
            target_refs(b'[{"ref":"18a","text":"a"},{"ref":"18a","text":"b"}]')

    def test_generated_coverage(self):
        rows = [line.split('\t') for line in DEST.read_text().splitlines() if '\t' in line]
        self.assertEqual(len(rows), 41)
        self.assertEqual(len({row[0] for row in rows}), 41)
        self.assertEqual(rows[0], ['I.69', '17d', '18a'])
        self.assertEqual(rows[-1], ['V.348', '44c', '44d'])
        self.assertEqual({row[0].split('.')[0] for row in rows}, {'I', 'II', 'III', 'IV', 'V'})


if __name__ == '__main__':
    unittest.main()
