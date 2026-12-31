import unittest

from german_fathers_tei import chapters, convert, lines, verses


def run(top, left, text, font=0, width=500):
    return f'<text top="{top}" left="{left}" width="{width}" height="15" font="{font}">{text}</text>\n'


FONTS = ''.join(f'<fontspec id="{i}" size="{s}" family="T" color="#000000"/>\n' for i, s in enumerate((17, 75, 8, 12, 24)))


def pages(*runs):
    return FONTS + '<page number="1">\n' + ''.join(runs) + '</page>\n'


class GermanFathers(unittest.TestCase):
    def test_notes_and_running_heads_are_left_out(self):
        xml = pages(run(58, 200, 'Klemens'), run(96, 58, 'Er sagt'), run(94, 558, '5', 2, 4), run(96, 563, 'nichts.', 0, 10),
                    run(700, 58, '5', 2, 4), run(706, 63, 'Is. 29,13.', 3), run(849, 315, '7'))
        self.assertEqual([t for *_, t in lines(xml, 1, 1)], ['Er sagt nichts.'])

    def test_a_note_mark_at_the_edge_of_the_text_is_no_note(self):
        xml = pages(run(96, 58, 'Sie warten'), run(113, 58, '7', 2, 4), run(115, 64, 'auf ihn.'), run(700, 58, '7', 2, 4), run(706, 64, 'Eine Note in großer Schrift.'))
        self.assertEqual([t for *_, t in lines(xml, 1, 1)], ['Sie warten', 'auf ihn.'])

    def test_the_number_of_a_chapter_may_stand_inside_its_title(self):
        rows = [(True, 17, 145, False, 'Die Ordnung ein Beweis für die'), (True, 73, 71, False, '1'), (True, 17, 145, False, 'Friedensliebe Gottes.'), (False, 17, 0, False, 'Der Himmel')]
        self.assertEqual(chapters({}, rows), [(None, '1', 'Die Ordnung ein Beweis für die Friedensliebe Gottes.', 'Der Himmel')])

    def test_books_are_counted(self):
        rows = [(False, 24, 200, True, 'Erstes Gesicht.'), (True, 17, 50, True, '1. Kap. Anfang.'), (False, 17, 0, False, '. Mein'),
                (False, 24, 200, True, 'Zweites Gesicht.'), (True, 17, 50, True, '1. Kap. Mitte.'), (False, 17, 0, False, 'Als ich')]
        self.assertEqual([(b, c, h, t) for b, c, h, t in chapters({'books': r'\w+ Gesicht\.'}, rows)],
                         [(1, '1', 'Erstes Gesicht. Anfang.', 'Mein'), (2, '1', 'Zweites Gesicht. Mitte.', 'Als ich')])

    def test_verses(self):
        self.assertEqual(verses('Eins. 2. Zwei. 4. Vier, 7 Tage.', 'dot'), [('1', 'Eins.'), ('2', 'Zwei.'), ('4', 'Vier, 7 Tage.')])
        self.assertEqual(verses('1 Eins. 2 Und zwei.', 'bare'), [('1', 'Eins.'), ('2', 'Und zwei.')])
        self.assertEqual(verses('(1) Eins. (2)Zwei', 'round'), [('1', 'Eins.'), ('2', 'Zwei')])

    def test_tei(self):
        work = {'id': 'x', 'author': 'A', 'title': 'T', 'source': 'Z', 'pages': [1, 1], 'verses': 'dot'}
        tei, count = convert(work, pages(run(96, 110, '<b>1</b>', 1), run(120, 58, 'Eins. 2. Zwei &amp; drei.')))
        self.assertEqual(count, 2)
        self.assertIn('<div type="textpart" subtype="section" n="2">\n<p>Zwei &amp; drei.</p>', tei)
        self.assertIn('Franz Zeller', tei)


if __name__ == '__main__':
    unittest.main()
