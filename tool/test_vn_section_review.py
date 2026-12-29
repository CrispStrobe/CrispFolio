from pathlib import Path
import tempfile
import unittest

from review_vn_sections import bodies, digest, inspect, NS


class TestSectionReview(unittest.TestCase):
    def test_exact_bytes_and_no_apparatus_or_lost_tail(self):
        raw = (f'<TEI xmlns="{NS[1:-1]}"><text><body><div xml:id="section-1">'
               '<div type="translation" xml:lang="la"><p>ab<hi>c</hi>d'
               '<note>divus Thomas</note> e</p></div></div></body></text></TEI>').encode()
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp)/'test.xml'
            path.write_bytes(raw)
            self.assertEqual(bodies(path, digest(raw), 'la'), {'section-1': 'abcd e'})
            with self.assertRaisesRegex(ValueError, 'wrong witness'):
                bodies(path, '0'*64, 'la')

    def test_flags_are_relative_to_the_edition_and_empty_is_separate(self):
        left = {n: str(n)*300 for n in range(7)}
        right = {n: chr(65+n)*600 for n in left}
        right.update({0: 'x'*160, 1: 'y'*1600, 2: '', 3: right[4], 5: 'divus Thomas ' + right[5]})
        flags = {r['ref']: r['flags'] for r in inspect(left, right, list(left), 'la')}
        self.assertEqual(flags, {0: ['short'], 1: ['long'], 2: ['empty-reading-body'],
                                 4: ['repeated'], 5: ['check-later-citation']})
        with self.assertRaisesRegex(ValueError, 'disagree'):
            list(inspect(left, right, [0], 'la'))
