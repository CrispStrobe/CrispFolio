import unittest
import xml.etree.ElementTree as ET

import fathers_tei
from fathers_tei import Writer, places, renumber, twice

TEI = fathers_tei.TEI


def text(thml, **work):
    """The TEI of a work with the parts in [thml], and what was left out."""
    work = {'title': 'T', 'author': 'A', **work}
    writer = Writer(work)
    writer.parts([d for d in ET.fromstring(f'<div>{thml}</div>') if fathers_tei.is_div(d) and not fathers_tei.is_editors(d)])
    out = fathers_tei.header(work, ['S']) + '\n'.join(writer.out) + '\n</div></body></text></TEI>\n'
    if len(work) > 2 or twice(out):
        out, left = renumber(work, out)
        writer.left += left
    return out, writer.left


def passages(tei):
    top = ET.fromstring(tei.encode()).find(f'.//{TEI}body')[0]
    found = {}

    def walk(e, path):
        parts = [c for c in e if c.tag == TEI + 'div']
        for c in parts:
            walk(c, (*path, c.get('n')))
        if not parts:
            found['.'.join(path)] = ' '.join(' '.join(fathers_tei.spoken(p)).strip() for p in e.iter(TEI + 'p'))

    walk(top, ())
    return found


def heads(tei):
    return [' '.join(' '.join(fathers_tei.spoken(h)).split()) for h in ET.fromstring(tei.encode()).iter(TEI + 'head')]


LONG = 'And this is what he said to them on that day, when they had all come together in the city.'


class FathersTei(unittest.TestCase):
    def test_sections_with_numbers_are_the_places(self):
        tei, _ = text(
            f'<div2 title="Chapter I. Of Praise"><p>Chapter I. Of Praise</p><p>1. {LONG}</p><p>More of it, {LONG}</p></div2>'
            f'<div2 title="Chapter II. Of Prayer"><p>2. {LONG}</p><p>3. {LONG}</p></div2>')
        self.assertEqual(list(passages(tei)), ['1.1', '2.2', '2.3'])
        self.assertIn('More of it', passages(tei)['1.1'])
        self.assertFalse(passages(tei)['2.2'].startswith('2'), 'the number is in the division')
        self.assertEqual(heads(tei), ['Chapter I. Of Praise', 'Chapter II. Of Prayer'])

    def test_introductions_and_notes_of_the_editors_are_left_out_and_reported(self):
        tei, left = text(
            f'<div2 title="Introductory Note"><p>{LONG}</p></div2>'
            f'<div2 title="Chapter I."><p>{LONG}</p><p>General Note.</p><p>The reader will do well to compare it.</p></div2>')
        self.assertEqual(passages(tei), {'1': LONG})
        self.assertIn(('General Note. Chapter I.', 10), left)

    def test_lines_of_the_title_page_in_the_first_chapter(self):
        tei, left = text(
            '<div2 title="Chapter I."><p>Apology.</p><p>[Translated by the Rev. S. Thelwall.]</p><p>Chapter I.</p>'
            f'<p>{LONG}</p></div2><div2 title="Chapter II."><p>{LONG}</p></div2>')
        self.assertEqual(passages(tei), {'1': LONG, '2': LONG})
        self.assertEqual([t for t, _ in left], ['title lines of Chapter I.'])
        greeting = 'Clement to James, the lord, and the bishop of bishops, peace be always.'
        tei, _ = text(f'<div2 title="Chapter I."><p>{greeting}</p><p>Chapter I.—His Martyrdom.</p><p>{LONG}</p></div2>')
        self.assertTrue(passages(tei)['1'].startswith(greeting), 'the salutation is text')

    def test_letters_of_which_there_is_only_a_summary(self):
        tei, left = text(
            f'<div2 title="Letter I. To Innocent"><p>He writes from the desert to his friend.</p><p>1. {LONG}</p></div2>'
            '<div2 title="Letter II. To Theodosius"><p>This letter thanks the monks.</p></div2>', summaries=True)
        self.assertEqual([p for p, t in passages(tei).items() if t], ['1.1'])
        self.assertIn('only a summary: Letter II. To Theodosius', [t for t, _ in left])

    def test_one_section_in_each_chapter_with_its_number(self):
        tei, _ = text(''.join(f'<div2 title="Chapter {n}."><p>{n}. {LONG}</p></div2>' for n in range(1, 6)))
        self.assertEqual(list(passages(tei)), ['1', '2', '3', '4', '5'])

    def test_the_numbers_of_the_original(self):
        chapters = ''.join(f'<div2 title="Chapter {n}."><p>{LONG}</p></div2>' for n in range(1, 4))
        self.assertEqual(list(passages(text(chapters, shift={'': [[2, 1]]})[0])), ['1', '3', '4'])
        self.assertEqual(list(passages(text(chapters, places={'3': '5'})[0])), ['1', '2', '5'])
        self.assertEqual(list(passages(text(chapters, **{'as': [['^', '7.']]})[0])), ['7.1', '7.2', '7.3'])
        # The first sections of each chapter of the original.
        self.assertEqual(list(passages(text(chapters, chapters={'': [1, 3]})[0])), ['1.1', '1.2', '2.3'])
        tei, left = text(chapters, drop=['1'])
        self.assertEqual(list(passages(tei)), ['2', '3'])
        self.assertEqual(left[-1][0], 'introduction 1')

    def test_notes_pages_and_references_to_the_bible(self):
        tei, _ = text('<div2 title="Chapter I."><p>Blessed<note n="4">Or happy.</note> <pb n="12"/>are the '
                      '<scripRef osisRef="Bible:Matt.5.8">pure</scripRef>.</p></div2>')
        self.assertIn('<note n="4" place="foot">Or happy.</note>', tei.replace(' xmlns=""', ''))
        self.assertIn('<pb n="12"', tei)
        self.assertRegex(tei, r'<ref target="[^"]*5[^"]*8[^"]*">pure</ref>')

    def test_every_work_has_one_file_and_known_rules(self):
        with open(fathers_tei.HERE + '/fathers_works.json', encoding='utf-8') as f:
            works = fathers_tei.json.load(f)['works']
        self.assertEqual(len({w['id'] for w in works}), len(works))
        self.assertEqual(len({w['file'] for w in works}), len(works))
        known = {'id', 'author', 'title', 'file', 'from', 'of', 'join', 'plain', 'number', 'psalms', 'summaries', 'translators',
                 'begin', 'count', 'add', 'chapters', 'shift', 'places', 'drop', 'as'}
        self.assertEqual(set().union(*works) - known, set())


if __name__ == '__main__':
    unittest.main()
