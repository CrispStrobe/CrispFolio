#!/usr/bin/env python3
"""Tests of spanish_thought.py: python3 -m unittest tool/test_spanish_thought.py"""
import json
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import spanish_thought  # noqa: E402

HEAD = '<noinclude><pagequality level="{}" user="x" />{}</noinclude>'


def volume(*pages, level=4, **work):
    """The TEI of a book that has these (running head, text)."""
    work = {'id': 'x', 'index': 'x.djvu', 'pagelist': '1=1', 'title': 'x', 'author': 'x', 'edition': 'x', **work}
    scans = {f'Página:x.djvu/{i}': HEAD.format(level, head) + text for i, (head, text) in enumerate(pages, 1)}
    with tempfile.TemporaryDirectory() as folder:
        _, _, _, _, unknown, rest = spanish_thought.make((work, scans, folder + '/x.xml'))
        assert not unknown and not rest, json.dumps([unknown, rest])
        return open(folder + '/x.xml', encoding='utf8').read().split('<body>')[1]


class SpanishThought(unittest.TestCase):
    def test_a_word_goes_on_over_the_page(self):
        text = volume(('', 'En el orden {{Guión|so-|social}}'), ('', '{{guión|cial}} de las cosas.'))
        self.assertIn('orden social <pb n="2"/>de las cosas.', text)

    def test_printed_numbers(self):
        text = volume(*[(f'{{{{CP||TÍTULO|{n}}}}}', f'Página {n}.') for n in (6, 7, 8)], pagelist='1to3=-')
        self.assertIn('<pb n="7"/>', text)

    def test_titles(self):
        self.assertIn('<head>IX<lb/>LA MORAL</head>', volume(('', '{{t3|IX|sub=LA MORAL}}\n\nTexto.')))
        self.assertIn('<head>POR<lb/>FEDERICO ENGELS</head>', volume(('', '{{título|\n{_}\nPOR\n{++}FEDERICO ENGELS\n}}\n\nTexto.')))

    def test_speakers_are_no_headings(self):
        text = volume(('', '{{c|SÓCRATES.|clase=dialogo}}\n\n¿Qué es esto?'))
        self.assertIn('<speaker>SÓCRATES.</speaker>', text)

    def test_a_note_stands_at_its_sign(self):
        text = volume(('', 'Un punto<ref name="a"></ref> firme.\n<ref follow="a">La nota.</ref>'))
        self.assertIn('punto<note place="foot">La nota.</note> firme.', text)

    def test_signs_of_notes_that_nobody_typed(self):
        self.assertIn('La Poética y', volume(('', 'La Poética<ref name="C1N1">{{zw}}</ref> y sus partes.')))

    def test_a_page_that_nobody_corrected_is_marked(self):
        text = volume(('', 'Primera'), ('', 'Borrcn dcl'), ('', 'tercera.'), missing=[2])
        self.assertIn('<pb n="2"/>[página no corregida]', text)
        self.assertNotIn('Borrcn', text)

    def test_verses_of_the_bible(self):
        text = volume(('', '{{vers|8|1}} Habiendo bajado. {{biblia|apoc|11:3|\'\'Apoc. XI. v\'\'. 3}}.\n\n{{vers|c=8|v=2}} Y viniendo.'))
        self.assertIn('<p>1 Habiendo bajado. <hi rend="italic">Apoc. XI. v</hi>. 3.</p>\n<p>2 Y viniendo.</p>', text)


if __name__ == '__main__':
    unittest.main()
