"""Regression tests for the separately audited Textor second batch."""
import unittest
from mirror_textor_second import checked_reading, KEY, RIGHTS

def fixture():
    books = []
    for num, size, pages in [('I', 717, 18), ('II', 516, 17)]:
        verses = ''.join(f'<l n="{n}">Versus {n}.</l>' for n in range(1, size + 1))
        markers = ''.join(f'<pb n="{n}"/>' for n in range(1, pages + 1))
        books.append(f'<div n="{num}">{markers}{verses}</div>')
    return f'''<teiCorpus xmlns="http://www.tei-c.org/ns/1.0">
    <teiHeader><fileDesc><titleStmt><title>Fixture</title><editor>Michele Vescovo</editor></titleStmt>
    <publicationStmt><publisher>CESURA</publisher><idno type="URI">https://www.cesura.info/textor/{KEY}</idno>
    <idno type="DOI">10.5281/zenodo.25013504</idno>
    <availability status="free"><licence target="{RIGHTS}">CC BY-NC-SA 4.0</licence></availability>
    </publicationStmt></fileDesc></teiHeader>
    <TEI><text type="testo" xml:lang="la"><body>{''.join(books)}</body></text></TEI>
    </teiCorpus>'''.encode()

class TextorSecondTests(unittest.TestCase):
    def test_complete_reading(self):
        e, _ = checked_reading(fixture())
        self.assertEqual(e['language_counts'], {'la': 1})
        self.assertEqual(e['roles'], {'testo': 1})

    def test_reject_incomplete_or_wrong_reading(self):
        f = fixture()
        for invalid in (
            f.replace(b'<l n="3">Versus 3.</l>', b'', 1),
            f.replace(b'<l n="3">Versus 3.</l>', b'<l n="2">Versus 3.</l>', 1),
            f.replace(b'Versus 3.', b' ', 1),
            f.replace(b'<pb n="1"/>', b'', 1),
            f.replace(b'<div n="II">', b'<div n="III">'),
            f.replace(b'Michele Vescovo', b'Anonymous'),
            f.replace(b'10.5281/zenodo.25013504', b'10.5281/zenodo.0'),
            f.replace(b'CC BY-NC-SA 4.0', b'CC BY-SA 4.0').replace(b'by-nc-sa/4.0', b'by-sa/4.0'),
            f.replace(b'Versus 3.', b'Versus 3.<note>Note</note>', 1),
            f.replace(b'xml:lang="la"', b'xml:lang="it"'),
        ):
            with self.subTest(case=invalid[:80]):
                with self.assertRaises(ValueError):
                    checked_reading(invalid)

if __name__ == '__main__':
    unittest.main()
