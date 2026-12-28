#!/usr/bin/env python3
"""Tests of french_thought.py: python3 -m unittest tool/test_french_thought.py"""
import os
import sys
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import french_thought  # noqa: E402
import wikisource_tei  # noqa: E402

HEAD = '<noinclude><pagequality level="{}" user="x" />{}</noinclude>'


def volume(*pages, pagelist='1=1', **work):
    """The TEI of a book that has these (level, running head, text)."""
    wikisource_tei.LOCAL = french_thought.local
    work = {'id': 'x', 'index': 'x.djvu', 'pagelist': pagelist, **work}
    scans = {f'Page:x.djvu/{i}': HEAD.format(level, head) + text for i, (level, head, text) in enumerate(pages, 1)}
    text, notes, left, _ = french_thought.volume(work, scans)
    return french_thought.tei(work, text, notes), left


class FrenchThought(unittest.TestCase):
    def test_a_word_and_a_paragraph_go_on_over_the_page(self):
        text, _ = volume((4, '', 'Le com{{tiret|mence|ment}}'), (4, '', '{{tiret2|mence|ment}} de la fin.'))
        self.assertIn('Le commencement', text.replace('<pb n="2"/>', '').replace('  ', ' '))
        self.assertEqual(text.count('<p>'), 1)

    def test_notes_with_templates_and_notes_within(self):
        text, _ = volume((4, '', 'Le mot{{#tag:ref|Voir {{pg|54}} et la suite<ref group=NdT>Du traducteur.</ref>, enfin.}} suit.'))
        self.assertIn('54', text)
        self.assertIn('et la suite (Du traducteur.), enfin.</note> suit.', text)

    def test_a_note_goes_on_under_the_next_page(self):
        text, _ = volume((4, '', 'Un mot<ref name="a">Note qui</ref> et'), (4, '', 'la suite.<ref follow="a">finit ici.</ref>'))
        self.assertIn('<note place="foot">Note qui finit ici.</note>', text)

    def test_lines_in_another_language(self):
        text, _ = volume((4, '', '<poem>{{lang|it|\nO Giovanetti\nV’ammantan}}</poem>'))
        self.assertEqual(text.count('<l><foreign xml:lang="it">'), 2)

    def test_misprinted_numbers_in_running_heads(self):
        heads = [430 + i - (100 if i in (5, 7, 9) else 0) for i in range(16)]
        text, _ = volume(*[(4, f'{{{{nr|{h}|TITRE|}}}}', f'Page {i}.') for i, h in enumerate(heads)], pagelist='1=430')
        self.assertNotIn('<pb n="335"/>', text)
        self.assertIn('<pb n="435"/>', text)

    def test_pages_without_text_are_left_out(self):
        text, left = volume((0, '', 'CATALOGUE du libraire'), (3, '', 'Le texte.'))
        self.assertNotIn('CATALOGUE', text)
        self.assertEqual(left['blank'], 1)

    def test_a_table_goes_on_over_the_page(self):
        pages = [(4, '{| class="x"', '\n|-\n| a || b\n<noinclude>|}</noinclude>')]
        text, _ = volume(*pages)
        self.assertIn('<cell>a</cell><cell>b</cell>', text)

    def test_a_space_is_no_number(self):
        self.assertEqual(french_thought.local('iv', {'1': '1em'}), ' ')
        self.assertEqual(french_thought.local('iv', {}), 'IV')


if __name__ == '__main__':
    unittest.main()
