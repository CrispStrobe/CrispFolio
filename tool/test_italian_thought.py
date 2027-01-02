#!/usr/bin/env python3
"""Tests of italian_thought.py: python3 -m unittest tool/test_italian_thought.py"""
import os
import sys
import tempfile
import unittest

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import french_thought  # noqa: E402
import italian_thought  # noqa: E402
import wikisource_tei  # noqa: E402

HEAD = '<noinclude><pagequality level="4" user="x" />{}</noinclude>'


def volume(*pages, pagelist='1=1', **work):
    """The TEI of a book that has these (running head, text)."""
    wikisource_tei.LOCAL = italian_thought.local
    work = {'id': 'x', 'index': 'x.djvu', 'pagelist': pagelist, **work}
    scans = {f'Pagina:x.djvu/{i}': HEAD.format(head) + text for i, (head, text) in enumerate(pages, 1)}
    scans = {t.replace('Pagina:', 'Page:'): italian_thought.titled(s) for t, s in italian_thought.section(scans).items()}
    text, notes, _, _ = french_thought.volume(work, scans)
    if work.get('modern'):
        text, notes = italian_thought.older(text, notes)
    return french_thought.tei(work, text, notes)


class ItalianThought(unittest.TestCase):
    def test_a_word_goes_on_over_the_page(self):
        text = volume(('', 'La natu-{{Pt|ra|}}'.replace('natu-{{Pt|ra|}}', '{{Pt|natu-|}}')), ('', '{{Pt|ra|natura}} delle cose.'))
        self.assertIn('<pb n="2"/>natura delle cose.', text)
        self.assertNotIn('natu-', text)

    def test_a_misprint_is_set_right(self):
        self.assertIn('egli disse', volume(('', 'egli {{Ec|dsise|disse}}')))

    def test_roman_numbers_of_an_introduction(self):
        text = volume(*[(f'{{{{RigaIntestazione|{{{{rl|{n}}}}}|prefazione|}}}}', f'Pagina {n}.') for n in (6, 7, 8)], pagelist='1=6 1to3=roman')
        self.assertIn('<pb n="vii"/>', text)

    def test_margins_and_notes(self):
        text = volume(('', 'Il moto {{Annotazione a lato|Moto retto.}}è retto<ref>Nota.</ref>.'))
        self.assertIn('<note place="margin">Moto retto.</note>', text)
        self.assertIn('<note place="foot">Nota.</note>', text)

    def test_the_apostrophe_before_italics(self):
        self.assertIn('dell’<hi rend="italic">Iliade</hi>', volume(('', "Il canto dell'''Iliade'' è bello.")))

    def test_a_template_opened_at_the_end_of_a_line_of_verse(self):
        text = volume(('', '<poem>\n{{smaller|\nPrimo verso\nSecondo verso}}\n</poem>'))
        self.assertIn('<l>Primo verso</l>\n<l>Secondo verso</l>', text)

    def test_what_a_modern_editor_added(self):
        text = volume(('', '{{Ct|[Degli elementi]}}\n\n{{Ct|I}}\n\n{{np|120}}L’uomo<ref>[L’ed. princ. legge altro].</ref> crede.<ref>Tacito.</ref>'), modern=True)
        for word in ('Degli elementi', '120', 'princ'):
            self.assertNotIn(word, text)
        self.assertIn('L’uomo crede.<note place="foot">Tacito.</note>', text)

    def test_a_page_whose_words_are_missing_is_marked(self):
        work = {'id': 'x', 'index': 'x.djvu', 'pagelist': '1=1', 'title': 'x', 'author': 'x', 'edition': 'x', 'missing': [2]}
        scans = {f'Pagina:x.djvu/{i}': HEAD.format('') + text for i, text in enumerate(('Prima', 'Altra pagina', 'terza.'), 1)}
        with tempfile.TemporaryDirectory() as folder:
            italian_thought.make((work, scans, folder + '/x.xml'))
            text = open(folder + '/x.xml', encoding='utf8').read()
        self.assertIn('Prima <pb n="2"/>[pagina mancante] <pb n="3"/>terza.', text)

    def test_greek_that_nobody_typed_is_marked(self):
        self.assertIn('[testo greco]', volume(('', 'La voce {{Greco da controllare}} significa.')))


if __name__ == '__main__':
    unittest.main()
