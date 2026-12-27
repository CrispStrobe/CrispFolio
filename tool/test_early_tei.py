import unittest
import xml.etree.ElementTree as ET

import early_tei

N = '{http://www.tei-c.org/ns/1.0}'


class Pages:
    """Volumes that hold only these blocks."""

    def __init__(self, blocks):
        self.of = blocks

    def blocks(self, volume, files):
        return self.of


def passages(blocks, **options):
    """What a work with these blocks says at which place."""
    work = {'id': 'early.x', 'title': 'T', 'author': 'A', 'source': 'S', 'copy': 'C', 'volume': '01', 'files': ['a'], **options}
    tei, count = early_tei.convert(work, Pages([(k, s) for k, s in blocks]))
    top = ET.fromstring(tei.encode()).find(f'.//{N}body')[0]
    found = {}

    def walk(e, path):
        parts = e.findall(N + 'div')
        for c in parts:
            walk(c, (*path, c.get('n')))
        if not parts:
            found['.'.join(path)] = ' '.join(' '.join(p.itertext()).strip() for p in e.iter(N + 'p'))

    walk(top, ())
    assert len(found) == count
    return found


class EarlyTei(unittest.TestCase):
    def test_paragraphs_are_counted_where_the_print_has_no_numbers(self):
        self.assertEqual(passages([('p', 'In the beginning.'), ('p', 'And then.')]), {'p1': 'In the beginning.', 'p2': 'And then.'})

    def test_numbers_of_the_print_are_the_places(self):
        found = passages([('p', '1. Hear, my son. 2. Walk in the way.'), ('p', '3. Be still.')], numbers='dot')
        self.assertEqual(found, {'1': 'Hear, my son.', '2': 'Walk in the way.', '3': 'Be still.'})

    def test_a_number_in_a_sentence_is_no_place(self):
        found = passages([('p', '1. He reigned 40. After him came 2. Another king. 3. And a third.')], numbers='dot')
        self.assertEqual(list(found), ['1', '2', '3'])
        self.assertIn('reigned 40. After him', found['1'])

    def test_a_lost_number_does_not_stop_the_count(self):
        found = passages([('p', '1. One. 2. Two and three. 4. Four. 5. Five.')], numbers='dot')
        self.assertEqual(list(found), ['1', '2', '4', '5'])

    def test_chapters_that_were_read_as_text(self):
        blocks = [('h4', 'CHAPTER I.'), ('p', '1. One.'), ('p', 'Two. CHAPTER, II. 1. Of Rome.')]
        found = passages(blocks, numbers='dot', within=r'(CHAPTER,? [IVXLC]+)\.')
        self.assertEqual(found['2.1'], 'Of Rome.')

    def test_long_passages_are_divided_at_their_paragraphs(self):
        found = passages([('p', '1. ' + 'word ' * 500), ('p', 'more ' * 500)], numbers='dot')
        self.assertEqual(list(found), ['1', '1b'])

    def test_dashes_and_signs_of_the_transcription(self):
        self.assertEqual(early_tei.squeeze('the Son,----the Son [~~on~~] here\\* and'), 'the Son,—the Son [on] here and')


if __name__ == '__main__':
    unittest.main()
