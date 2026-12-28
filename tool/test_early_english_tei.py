import unittest
import xml.etree.ElementTree as ET

import early_english_tei as tei
from early_english_tei import T


def passages(body, words='', front='', **options):
    """What a work with this text says at which place, and what the program did not know."""
    root = ET.fromstring(f'<TEI xmlns="{T[1:-1]}"><text><front>{front}</front><body>{body}</body></text></TEI>')
    work = {'id': 'eebo.x', 'title': 'T', 'author': 'A', 'source': 'S', 'tcp': 'A1', 'by': ['book'], **options}
    w = tei.Work(work, root, tei.Words([words]))
    found = {}
    for ref, s in w.passages():
        assert ref not in found, ref
        found[ref] = s.replace('\x04', '#').replace('\x05', ' ').replace(tei.LINE, ' / ')
    return found, dict(w.unknown)


def book(n, text, kind='book'):
    return f'<div type="{kind}" n="{n}">{text}</div>'


class EarlyEnglishTei(unittest.TestCase):
    def test_letters_of_the_print(self):
        said, _ = passages(book(1, '<p>VVHen the ſunne ſhone, he ſayd no<g ref="char:EOLhyphen"/>thing.</p>'))
        self.assertEqual(said['1'], 'When the sunne shone, he sayd nothing.')

    def test_a_large_first_letter(self):
        words = 'know know know know Iulianus Iulianus'
        self.assertEqual(passages(book(1, '<p>I Know it.</p>'), words)[0]['1'], 'I know it.')
        self.assertEqual(passages(book(1, '<p>I Ulianus came.</p>'), words)[0]['1'], 'Iulianus came.')

    def test_unread_letters_are_marked_and_not_guessed(self):
        gap = '<gap reason="illegible" extent="1 letter"><desc>•</desc></gap>'
        self.assertEqual(passages(book(1, f'<p>The ho{gap}se is here.</p>'))[0]['1'], 'The ho•se is here.')

    def test_a_long_chapter_keeps_its_number(self):
        long = '<p>' + 'One two three four five six seven eight nine ten. ' * 60 + '</p>'
        said, _ = passages(book(1, book(2, long * 3, 'chapter')), by=['book', 'chapter'], units=['', 'c'])
        self.assertEqual(list(said)[:3], ['1.c2', '1.c2b', '1.c2c'])

    def test_a_misprinted_number(self):
        self.assertEqual(tei.counting([1, 2, 30, 4, None, 6]), ['1', '2', '3', '4', '5', '6'])
        self.assertEqual(tei.counting([1, 2, 2, 3]), ['1', '2', '2b', '3'])
        self.assertEqual(tei.counting([1, 3, 4, 20]), ['1', '3', '4', '20'])

    def test_two_chapters_of_one_number_do_not_hide_a_part(self):
        long = '<p>' + 'One two three four five six seven eight nine ten. ' * 60 + '</p>'
        said, _ = passages(book(1, long * 2) + book(1, '<p>Again.</p>') + book(2, '<p>Second.</p>'))
        self.assertEqual(sorted(said), ['1', '1b', '1c', '2'])
        self.assertIn('Again.', said.values())

    def test_numbers_of_today(self):
        said, _ = passages(''.join(book(n, f'<p>Poem {n}.</p>') for n in (1, 2, 3, 4)), moved=[['1', 'pr'], ['2', 3, -1]])
        self.assertEqual(said, {'pr': 'Poem 1.', '1': 'Poem 2.', '2': 'Poem 3.', '4': 'Poem 4.'})

    def test_chapters_that_belong_to_the_next_book(self):
        text = ''.join(book(n, f'<p>Chapter {n}.</p>', 'chapter') for n in (1, 2, 3, 4))
        said, _ = passages(book(7, text), by=['book', 'chapter'], moved=[['7.2', 3, -1, '8'], ['7.4', '8.m1']])
        self.assertEqual(said, {'7.1': 'Chapter 1.', '8.1': 'Chapter 2.', '8.2': 'Chapter 3.', '8.m1': 'Chapter 4.'})

    def test_verses_stay_lines(self):
        said, _ = passages(book(1, '<lg><l>I sing of arms,</l><l>and of the man.</l></lg>'), leaf='verses')
        self.assertEqual(said, {'1': 'I sing of arms, / and of the man.'})

    def test_the_words_of_the_translator_are_left_out(self):
        said, _ = passages(book(1, '<p>Text<note place="margin">A note.</note> goes on.</p>') + '<div type="to_the_reader"><p>Gentle reader.</p></div>')
        self.assertEqual(said, {'1': 'Text goes on.'})

    def test_an_unknown_division_is_reported(self):
        self.assertEqual(passages(book(1, '<p>Text.</p>') + '<div type="riddle"><p>What?</p></div>')[1], {'riddle': 1})

    def test_roman_chapters_within_a_book(self):
        said, _ = passages(book(1, '<p>I. First.</p><p>More.</p><p>II. Second.</p>'), leaf='roman')
        self.assertEqual(said, {'1.c1': 'First.\nMore.', '1.c2': 'Second.'})

    def test_some_divisions_of_a_printed_volume(self):
        body = ''.join(book(n, f'<p>Life {n}.</p>', 'life') for n in (1, 2, 3))
        self.assertEqual(list(passages(body, by=[], pick=['life', 2], leaf='numbered')[0].values()), ['Life 2.'])

    def test_a_list_of_where_the_numbers_begin(self):
        text = ''.join(f'<p>{s}</p>' for s in ('First.', '2 Second.', 'More.', 'Fourth and fifth.'))
        said, _ = passages(book(1, text, 'life'), by=[], pick=['life', 1], leaf='given', starts={'1': 1, '2': 2, '4': 4})
        self.assertEqual(said, {'1': 'First.', '2': 'Second.\nMore.', '4': 'Fourth and fifth.'})

    def test_marks_that_point_to_notes(self):
        self.assertEqual(passages(book(1, '<p>He * came to `Rome.</p>'))[0]['1'], 'He came to Rome.')
        self.assertIn('* * *', passages(book(1, '<p>He came * * * to Rome.</p>'))[0]['1'])

    def test_stanzas_have_the_numbers_of_the_print(self):
        verse = lambda n, a, b: f'<lg n="{n}"><l>{a}</l><l>{b}</l></lg>'
        body = book(1, verse(1, '1 I sing', 'of arms.') + verse(3, 'The third', 'one.') + '<p>A moral of the translator.</p>')
        self.assertEqual(passages(body, leaf='stanzas')[0], {'1.1': 'I sing / of arms.', '1.3': 'The third / one.'})

    def test_the_first_prints_are_cut_at_their_strokes(self):
        parts = tei.at_strokes(' / '.join(['And he wente to rome'] * 100))
        self.assertEqual(len(parts), 3)
        self.assertTrue(all(s.startswith('And he') for s in parts))
        self.assertTrue(all(s.endswith('/') for s in parts[:-1]))


if __name__ == '__main__':
    unittest.main()
