import unittest
import xml.etree.ElementTree as ET
from unittest import mock

import september_testament as tool


def mark(place):
    return f'<note type="editorial"><ref>{place}</ref></note>'


SOURCE = f'''<TEI xmlns="{tool.TEI}"><teiHeader/><text>
<front><div><head>Vorrhede</head><p>Es were wol recht.</p></div></front>
<body><div><pb n="2"/><head>Sanct Matthes.</head>
<p>{mark('Matthäus 1,1')}<hi>Dis iſt das <choice><orig>bu</orig><reg>bu-</reg></choice><lb/>ch.
{mark('Matthäus 1,2')}Abꝛaham</hi> hat <fw>A</fw>geporn</p>
<p>{mark('Matthäus 2,1')}Da Jheſus<note place="left">gloſſe</note> geporn</p></div></body></text></TEI>'''


class SeptemberTestament(unittest.TestCase):
    def setUp(self):
        for name in ('ABSENT', 'WRONG'):
            patch = mock.patch.object(tool, name, [])
            patch.start()
            self.addCleanup(patch.stop)

    def verses(self, source):
        roots = {slug: ET.fromstring(tei) for slug, tei in tool.divided(source)}
        chapters = roots['matthew'].iter(f'{{{tool.TEI}}}div')
        return roots, {f"{c.get('n')}.{v.get('n')}": ' '.join(''.join(v.itertext()).split())
                       for c in chapters for v in c.iter(f'{{{tool.TEI}}}ab')}

    def test_verses_begin_at_the_notes_of_the_archive(self):
        roots, verses = self.verses(SOURCE)
        self.assertEqual(verses, {'1.1': 'Dis iſt das buch.', '1.2': 'Abꝛaham hat geporn', '2.1': 'Da Jheſusgloſſe geporn'})
        self.assertEqual(set(roots), {'matthew', 'prefaces'})
        self.assertIn('Es were wol recht.', ''.join(roots['prefaces'].itertext()))

    def test_a_missing_verse_is_marked_and_a_wrong_number_set_right(self):
        with mock.patch.object(tool, 'ABSENT', [('Matthäus 1,2', 'Matthäus 1,3', 'hat <fw>')]), \
                mock.patch.object(tool, 'WRONG', [('Matthäus 1,2', 'Matthäus 2,1', 'Matthäus 2,2')]):
            self.assertEqual(list(self.verses(SOURCE)[1]), ['1.1', '1.2', '1.3', '2.2'])

    def test_words_that_are_not_there_stop_it(self):
        with mock.patch.object(tool, 'ABSENT', [('Matthäus 1,2', 'Matthäus 1,3', 'nicht da')]):
            with self.assertRaises(ValueError):
                self.verses(SOURCE)


if __name__ == '__main__':
    unittest.main()
