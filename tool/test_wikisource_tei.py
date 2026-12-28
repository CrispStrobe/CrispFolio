import types
import unittest
import xml.etree.ElementTree as ET

import wikisource_tei
from wikisource_french import french
import wikisource_german

N = '{http://www.tei-c.org/ns/1.0}'


class Pages:
    """A page of Wikisource with this text."""

    def __init__(self, text):
        self.of = text

    def text(self, title):
        return self.of


def passages(text, ref='', **options):
    """What a work with this page says at which place."""
    work = {'id': 'wikisource.x', 'title': 'T', 'author': 'A', 'source': 'S', 'wikisource': 'W', 'pages': [[ref, 'X']], **options}
    tei, count = wikisource_tei.convert(work, Pages(text))
    top = ET.fromstring(tei.encode()).find(f'.//{N}body')[0]
    found = {}

    def walk(e, path):
        parts = e.findall(N + 'div')
        for c in parts:
            walk(c, (*path, c.get('n')))
        if not parts:
            found['.'.join(path)] = ' '.join(' '.join(' / ' if x is None else x for p in e.iter(N + 'p') for x in said(p)).split())

    walk(top, ())
    assert len(found) == count
    return found


def said(p):
    yield p.text or ''
    for c in p:
        if c.tag == N + 'lb':
            yield None
        yield from said(c)
        yield c.tail or ''


LONG = 'This is a sentence of the text that is long enough to count as one.'


class WikisourceTei(unittest.TestCase):
    def test_templates_links_and_notes(self):
        self.assertEqual(
            passages("{{sc|Best}} is [[w:Water|water]] of ''all'' the things that there are here in the world.<ref>A note.</ref>"
                     '<Ref name="b" />\n\n[[File:x.jpg|thumb|A [[ship]]]]\n\n' + LONG),
            {'p1': 'Best is water of all the things that there are here in the world.', 'p2': LONG},
        )

    def test_numbers_of_the_chapters(self):
        self.assertEqual(
            passages(f'== Book I ==\n1. {LONG}\n\nMore of it.\n\n2. {LONG}', ref='1', numbers='dot'),
            {'1.1': f'{LONG} More of it.', '1.2': LONG},
        )

    def test_chapters_that_the_original_numbers_otherwise(self):
        self.assertEqual(passages(f'I. {LONG}\n\nII. {LONG}', ref='1', numbers='roman', prefix='c'), {'1.c1': LONG, '1.c2': LONG})

    def test_numbers_of_the_lines(self):
        verses = '<br />\n'.join(f'Verse {w} of the play that we read' + (' {{pline|10}}' if w == 'ten' else '') for w in ('one', 'two', 'ten', 'more'))
        found = passages(verses, numbers='marks', step=10)
        self.assertEqual(list(found), ['1', '10'])
        self.assertTrue(found['10'].startswith('Verse ten'))
        self.assertIn(' / Verse two', found['1'])

    def test_a_preface_stands_before_the_printed_one(self):
        self.assertEqual(
            passages(f'{LONG}\n\n{{{{verse|chapter=1|verse=1}}}}{LONG}\n\n{{{{verse|chapter=1|verse=2}}}}{LONG}', numbers='marks'),
            {'pr': LONG, '1': LONG, '2': LONG},
        )

    def test_introductions_are_left_out(self):
        self.assertEqual(passages(f'===Introduction===\n{LONG}\n\n===The Speech===\nThe speech. {LONG}', skip='^Introduction'), {'p1': f'The speech. {LONG}'})

    def test_headings_say_the_number_and_a_misprint_counts_on(self):
        self.assertEqual(
            passages(f'== Section I ==\n{LONG}\n\n== Section II ==\n{LONG}\n\n== Section II ==\n{LONG}', level=r'^Section ([IVX]+)', numbers='whole'),
            {'1': LONG, '2': LONG, '3': LONG},
        )

    def test_long_verse_is_divided(self):
        found = passages('<br />\n'.join(f'The verse number {i} ends here.' for i in range(200)))
        self.assertGreater(len(found), 3)
        self.assertEqual(' / '.join(found.values()).count('ends here.'), 200)

    def test_speeches_have_their_speakers_and_stand_together(self):
        play = '{{c|THE PLAY.}}\n\n{{c|Chorus.}}\n\nWoe, woe is me for all the ships of the great king!\n\n{{c|Xerxes.}}\n\nThe ships are lost.\n\n{{c|Chorus.}}\n\n' + LONG
        self.assertEqual(list(passages(play, speakers=1)), ['p1', 'p2', 'p3'])
        # The heading, speaker and first speech reach exactly 15 words.
        # Check both sides of that boundary without changing published divisions.
        separate = passages(play, speakers=1, gather=15)
        self.assertNotIn('Xerxes.', separate['p1'])
        self.assertTrue(separate['p2'].startswith('Xerxes. / The ships are lost.'))
        together = passages(play, speakers=1, gather=16)
        self.assertEqual(list(together), ['p1', 'p2'])
        self.assertIn('Chorus. / Woe, woe is me for all the ships of the great king!', together['p1'])
        self.assertIn('Xerxes. / The ships are lost.', together['p1'])
        self.assertIn(f'Chorus. / {LONG}', together['p2'])


class French(unittest.TestCase):
    def setUp(self):
        wikisource_tei.LOCAL = french
        self.addCleanup(setattr, wikisource_tei, 'LOCAL', None)

    def test_places_in_the_margin_and_the_speaker(self):
        text = (f'{{{{t3|LYSIS.}}}}\n\n{{{{personnage|SOCRATE.}}}}\n{{{{p|203|a}}}}J’allais de l’Académie au Lycée. {{{{estienne|203|b}}}}{LONG}\n\n'
                f'{{{{personnage|LYSIS.}}}}\n{{{{estienne|204|a}}}}Fort bien, dit-il. {LONG}')
        found = passages(text, numbers='places', speakers=1)
        self.assertEqual(list(found)[-2:], ['203b', '204a'])
        self.assertTrue(found['204a'].startswith('Lysis. / Fort bien') or found['204a'].startswith('LYSIS. / Fort bien'), found['204a'])

    def test_a_verse_is_a_passage(self):
        verse = '{{{{verset|chapitre=2|verset={}}}}}Il n’y a point de doute sur ce livre.\n\n'
        self.assertEqual(list(passages(verse.format(1) + verse.format(2), numbers='marks')), ['1', '2'])

    def test_what_a_chapter_is_about_stands_below_its_heading(self):
        text = f'{{{{t3|CHAPITRE PREMIER.}}}}\n\nCyrus part de Sardes.\n\n{LONG}\n\n{{{{t3|CHAPITRE II.}}}}\n\nMarche de Cyrus.\n\n{LONG}'
        rule = '(?i)^chapitre (premier|[ivxlc]+)'
        self.assertEqual(passages(text, level=rule, summary=rule), {'1.p1': LONG, '2.p1': LONG})

    def test_accents_begin_a_numbered_verse_and_a_short_line_can_be_text(self):
        self.assertEqual(list(passages('1. Ô Marouts, venez à nos offrandes.\n\n2. Écoutez la prière du chantre.', numbers='dot', verses=1)), ['1', '2'])
        short = f'{{{{c|CHAPITRE XL.}}}}\n\nLe retour au non-être.\n\n{LONG}'
        self.assertNotIn('Le retour', ' '.join(passages(short).values()))
        self.assertIn('Le retour', passages(short, verses=1)['p1'])

    def test_the_book_says_when_it_ends(self):
        self.assertEqual(passages(f'{LONG}\n\n<div class="center">___________</div>\n\n{{{{centré|FIN D’ANTIGONE.}}}}'), {'p1': LONG})


class German(unittest.TestCase):
    def setUp(self):
        wikisource_tei.LOCAL = wikisource_german.german
        self.addCleanup(setattr, wikisource_tei, 'LOCAL', None)

    def text(self, main, **scans):
        wiki = types.SimpleNamespace(main={'M': main}, scans={f'Seite:{k}.jpg': v for k, v in scans.items()}, missing=[])
        return wikisource_german.text(wiki, 'M'), wiki.missing

    def test_pages_of_the_print_go_on_unless_a_number_follows(self):
        pages = '{{SeitePR|1|a.jpg}}\n{{SeitePR|2|b.jpg|2}}\n{{PoemPR|3|c.jpg}}\n{{SeitePR|4|d.jpg}}'
        head = '<noinclude><pagequality level="4" />Kopf</noinclude>'
        text, missing = self.text(
            pages,
            a=head + '1. Der Weg ist<noinclude>Fuß</noinclude>',
            b=head + '<section begin=1 />Anderes<section end=1 /><section begin=2 />lang.',
            c='2. Und schmal.',
        )
        self.assertEqual(text.strip(), '1. Der Weg ist lang.\n\n2. Und schmal.')
        self.assertEqual(missing, ['d.jpg'])

    def test_verses_go_on_over_the_page_without_their_page_numbers(self):
        text, _ = self.text(
            '{{PoemPR|1|a.jpg}}{{PoemPR|2|b.jpg}}',
            a='<section begin=text /><poem>{{Zeile|1}}Auf halbem Weg</poem><section end=text />',
            b='''<poem>{{Zeile|2}}<span style="color:#1E90FF;"> [''' + "'''9'''" + '''] </span>Fand ich mich</poem>''',
        )
        self.assertEqual(passages(text, numbers='marks'), {'1': 'Auf halbem Weg', '2': 'Fand ich mich'})

    def test_a_line_in_the_middle_is_a_heading_even_within_a_poem(self):
        verse = '{{Zeile|%d}}Zur Fahrt durch bessre Fluren aufgezogen'
        song = '<div align="center"><div style="font-size:110%%">\'\'\'%s Gesang.\'\'\'</div><div>Eingang.</div></div>\n'
        text, _ = self.text('<poem>' + song % 'Erster' + verse % 1 + '\n' + song % 'Einundzwanzigster' + verse % 1 + '</poem>')
        self.assertEqual(list(passages(text, numbers='marks', level=r'(\w+) Gesang\.')), ['1.1', '2.1'])
        self.assertEqual([wikisource_german.ORDINALS[w] for w in ('erster', 'eilfter', 'einundzwanzigster', 'dreiunddreißigster')], [1, 11, 21, 33])

    def test_what_the_volunteers_say_is_left_out(self):
        text, _ = self.text(
            'Es gelten die [[Editionsrichtlinien]].\n\n{{SeitePR|1|a.jpg}}\n[[Kategorie:Drama]]\n== Anmerkungen ==\nX', a='O ich Arme!'
        )
        self.assertEqual(text.strip(), 'O ich Arme!')

    def test_a_number_begins_a_paragraph_and_never_a_sentence(self):
        self.assertEqual(list(passages(f'1. Siehe Herodot I, 1. 2. Buch. {LONG}\n\n2. „So sprach er.“', numbers='beginning')), ['1', '2'])
        self.assertEqual(list(passages(f'Kein Mönch gehe allein. {LONG}\n\nKein Mönch trinke Wein. {LONG}', numbers='paragraphs')), ['1', '2'])

    def test_a_word_that_goes_on_overleaf_is_whole(self):
        for said in ('{{hws|se|select|hyph=}}', '{{hws|se|lect|title=select}}', '{{hws|s=se|e=lect|title=select}}', '{{hws|s=se|e=lect}}'):
            self.assertEqual(passages(f'Four hundred {said} {{{{hwe|lect|select}}}} men.', numbers='whole'), passages('Four hundred select men.', numbers='whole'))

    def test_letters_set_apart_keep_the_last_one(self):
        self.assertEqual(passages('{{initial|S|ing}}, up to the river {{sp|Kôphe|n,}} by two.', numbers='whole'), passages('Sing, up to the river Kôphen, by two.', numbers='whole'))

    def test_a_fragment_takes_its_text_from_the_page_it_refers_to(self):
        pages = {'Frag. XX.': '{{c|Of the Indus.}}\n\nSee Arrian.', 'Indica': 'Another matter. The Indus is a great river, he says. The Nile is not.'}
        replace = [['See Arrian.*?(?=The Indus is)', ''], ['(he says[.]).*', r'\1']]
        work = {
            'id': 'x',
            'author': 'Megasthenes',
            'title': 'Fragmenta',
            'source': '',
            'wikisource': '',
            'numbers': 'whole',
            'pages': [['18', 'Frag. XX.', 'Indica']],
            'per': {'18': {'replace': replace}},
        }
        tei, count = wikisource_tei.convert(work, types.SimpleNamespace(text=pages.get))
        self.assertEqual(count, 1)
        self.assertRegex(tei, 'n="18">\\s*<head>Of the Indus.</head>\\s*<p>The Indus is a great river, he says.</p>')
        replace.append(['no such words', ''])
        with self.assertRaises(AssertionError):
            wikisource_tei.convert(work, types.SimpleNamespace(text=pages.get))

    def test_mistakes_of_the_transcription_are_mended(self):
        local, wikisource_tei.LOCAL = wikisource_tei.LOCAL, None
        self.addCleanup(setattr, wikisource_tei, 'LOCAL', local)
        self.assertEqual(wikisource_tei.corrected({'id': 'x'}, '<p>The king¬ dom . He said . . . what?</p><p>To the end .</p>'), '<p>The kingdom. He said . . . what?</p><p>To the end.</p>')
        wikisource_tei.CORRECTIONS['x'] = [['peopie', 'people']]
        self.assertEqual(wikisource_tei.corrected({'id': 'x'}, 'peopie, peopies'), 'people, peopies')
        with self.assertRaises(AssertionError):
            wikisource_tei.corrected({'id': 'x'}, 'people')
        del wikisource_tei.CORRECTIONS['x']

    def test_chapters_begin_with_given_words(self):
        wiki = types.SimpleNamespace(text=lambda title: 'Alle Menschen lieben. Ferner lieben sie.\n\nUnd ferner lieben sie wieder.')
        work = {
            'id': 'x',
            'author': 'Dante',
            'title': 'Monarchia',
            'language': 'de',
            'source': '',
            'wikisource': '',
            'numbers': 'marks',
            'pages': [['1', 'M']],
            'begins': {'1': ['Alle', 'Ferner', 'Und ferner']},
        }
        tei, count = wikisource_tei.convert(work, wiki)
        self.assertEqual(count, 3)
        self.assertIn('n="3">\n<p>Und ferner', tei)


if __name__ == '__main__':
    unittest.main()
