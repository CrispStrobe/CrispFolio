import json
import os
import re
import sys
import tempfile
import unittest
from unittest import mock

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'fraktur_scans'))
import chap  # noqa: E402
import greek  # noqa: E402
import hanging  # noqa: E402
import hocr  # noqa: E402
import italic  # noqa: E402
import roman  # noqa: E402
import scan  # noqa: E402
import tall  # noqa: E402
import tei  # noqa: E402
import wikisource_words  # noqa: E402

SIZE = [2000, 3100]


def line(top, text, w=28.0, left=100, right=1900):
    return dict(top=top, bot=top + 50, left=left, right=right, w=w, conf=90, t=text)


class FrakturScans(unittest.TestCase):
    def test_what_stands_round_the_text_is_left_out(self):
        text = [line(300 + 70 * i, 'Und ſo weiter in dem Texte dieſes Buches,') for i in range(20)]
        for below in (
            # the first of two lines of notes has lost its mark
            [line(1800, 'Kol. 1, 12—13. — 2) Iſ. 9, 2. — 3) Iſ. 55, 15.'), line(1870, '4) Röm. 4, 20—21. — 5) Pſ. 85, 9.', 25.0)],
            # a single note
            [line(1800, '9 Pf. 35, 7.')],
            [line(2800, "Auguſtin's ausgew. Schriften V. Bd. 2⁵")],
        ):
            self.assertEqual(scan.split(text + below, SIZE, (28.0, 70, 25.0, 60))[1], text)
        for head in ('286 Chrysostomus . 286', 'Ueber den Gottesſtaat XVII. c. 18. 47⁵'):
            self.assertEqual(scan.split([line(290, head)] + text[1:], SIZE, (28.0, 70, 25.0, 60))[1], text[1:])
        # a stroke read as tiny letters, and the short last line of a paragraph
        L = text + [line(1690, '— —— —— — π—ł1i —— —', 6.9), line(1700, 'ott ſei.', 11.0)]
        self.assertEqual([l['t'] for l in scan.trim(L, SIZE)[20:]], ['ott ſei.'])

    def test_the_notes_are_set_closer_and_smaller(self):
        text = [line(300 + 70 * i, 'Und ſo weiter in dem Texte dieſes Buches,') for i in range(20)]
        notes = [line(1800 + 60 * i, t, 25.0) for i, t in enumerate(['1) So lieſt Oehler.', 'Andere leſen es nicht ſo.', '2) Der Menſch.'])]
        head, body, below = scan.split([line(100, 'Vom Gebete. 17')] + text + notes, SIZE, (28.0, 70, 25.0, 60))
        self.assertEqual((head['t'], len(body), len(below)), ('Vom Gebete. 17', 20, 3))

    def test_a_section_with_the_mark_of_a_note_is_text(self):
        text = [line(300 + 70 * i, '2) Und ſo weiter' if i == 12 else 'Und ſo weiter in dem Texte') for i in range(20)]
        self.assertEqual(scan.split(text, SIZE, (28.0, 70, 25.0, 60), True)[2], [])

    def test_long_s_and_umlauts(self):
        self.assertEqual(scan.norm('ſo ſchoͤn  iſt es'), 'so schön ist es')
        self.assertEqual(scan.norm('die Binde⸗ und Löſe⸗'), 'die Binde- und Löse¬')

    def test_a_capital_umlaut_read_twice(self):
        self.assertEqual(scan.norm('das UÜbrige und die ÜUberſetzung'), 'das Übrige und die Übersetzung')

    def test_a_note_of_the_translator_in_square_brackets(self):
        self.assertEqual(
            scan.mend('an die Hand der Mutter ld. i. der Kirche! zurückgeführt.'), 'an die Hand der Mutter [d. i. der Kirche] zurückgeführt.'
        )

    def test_sections_numbered_in_the_margin(self):
        T = tei.beside(['Vorher.', 'Er kam.“ ⟦2⟧ Dann ging er.', '4. So wie er uns erwählt hat.', '⟦3⟧ Er sagt es.'])
        self.assertEqual(T, [(1, ['Vorher.', 'Er kam.“']), (2, ['Dann ging er.', '4. So wie er uns erwählt hat.']), (3, ['Er sagt es.'])])

    def test_a_first_word_as_tall_as_two_lines(self):
        def words(top, *W):
            return [([100 + 120 * i, top, 200 + 120 * i, top + (90 if t == 'Aenir' else 30)], 80, t, (0, 0)) for i, t in enumerate(W)]

        lines = [words(300, 'Er', 'kam', 'zu', 'uns'), words(370, 'Aenir', 'jetzt', 'und', 'immer'), words(420, 'men.')]
        self.assertEqual([(u[0][2], l[0][2]) for u, l in tall.tall(lines)], [('Aenir', 'men.')])
        self.assertEqual(tall.beginning(['Herrſchaft,', 'jetzt', 'und'], ['jetzt', 'und', 'immer']), 'Herrſchaft,')
        self.assertEqual(tall.beginning(['Etwas', 'Anderes'], ['jetzt', 'und']), '')

    def test_words_that_may_be_greek(self):
        self.assertTrue(greek.doubtful('6önee', 20))
        self.assertFalse(greek.doubtful('Gnade', 95))

    def test_marks_of_notes_are_taken_out(self):
        self.assertEqual(scan.mend('Der Herr war eingedenk,) und hat 2) uns gesegnet.'), 'Der Herr war eingedenk, und hat uns gesegnet.')

    def test_brackets_are_no_marks_of_notes(self):
        for t in (
            'Der Tod (Offenb. 20, 5) ist besiegt.',
            'Er schuf Alles. (Gegen die Manichäer.) Und er sah es.',
            'Er kam (wie es heißt: „Ich komme.“) und blieb.',
        ):
            self.assertEqual(scan.mend(t), t)
        self.assertEqual(scan.mend('Er sprach (V. 4.) und ging.) Da kam er.'), 'Er sprach (V. 4.) und ging. Da kam er.')
        self.assertEqual(scan.mend('Er ist (somit! verpflichtet, ihm zu dienen.'), 'Er ist [somit] verpflichtet, ihm zu dienen.')
        self.assertEqual(scan.mend('Das ist (o Wunder! wie groß) geschehen.'), 'Das ist (o Wunder! wie groß) geschehen.')

    def test_a_question_mark_or_the_mark_of_a_note(self):
        self.assertEqual(
            scan.mend('Ist er es nichtꝰ Er sagt: „Ich bin es.?ꝰ Und: „Komm!“ꝰ Er kam.'),
            'Ist er es nicht? Er sagt: „Ich bin es.“ Und: „Komm!“ Er kam.',
        )

    def test_numbers(self):
        self.assertEqual(chap.roman('XLIV'), 44)
        self.assertEqual(max(chap.readings('I2').items(), key=lambda r: r[1])[0], 12)

    def test_a_misread_chapter_is_found_between_its_neighbours(self):
        rows = [
            (1, 'head', '1. Vom Anfang.'),
            (1, 'p', 'Eins.'),
            (2, 'head', 'Z. Vom Fortgang.'),
            (2, 'p', 'Zwei.'),
            (3, 'head', '3. Vom Ende.'),
            (3, 'p', 'Drei.'),
        ]
        self.assertEqual([(c[0], c[2]) for c in chap.chapters(rows, 3)], [(1, 'Vom Anfang.'), (2, 'Vom Fortgang.'), (3, 'Vom Ende.')])

    def test_sections_also_within_a_paragraph(self):
        S = tei.sections(['1. Eins ist der Anfang.', '2. Zwei folgt darauf. 3. Drei steht im Absatz.', 'Noch ein Absatz.', '4. Vier.'], '.')
        self.assertEqual([(n, len(T)) for n, T in S], [(1, 1), (2, 1), (3, 2), (4, 1)])

    def test_a_wrong_greatest_number_does_not_draw_the_others_up(self):
        T = [f'{n}. Und so weiter.' for n in (1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12)] + [
            '71. Und eine Auferstehung.',
            '72. Und ein ewiges Leben.',
            '13. Bewahret sie.',
        ]
        self.assertEqual([n for n, _ in tei.sections(T, '.')], list(range(1, 14)))
        # the canons of Basil's third letter go on from the second
        self.assertEqual(
            [n for n, _ in tei.sections(['Vorwort.'] + [f'{n}. Canon. Und so weiter.' for n in range(51, 60)], '.')], [None, *range(51, 60)]
        )

    def test_the_only_missing_number_may_be_misread(self):
        S = tei.sections(['1. Eins ist der Anfang.', 'Zwei folgt darauf. I2. Drei steht im Absatz.', '3. Drei.'], '.')
        self.assertEqual([n for n, _ in S], [1, 2, 3])
        self.assertTrue(tei.fits('442', 42) and tei.fits('9 6 4', 4) and tei.fits('1', 41) and tei.fits('I4', 14))
        self.assertFalse(tei.fits('3', 41) or tei.fits('4', 5))

    def test_two_misread_numbers_after_each_other(self):
        T = ['1. Er sprach zu ihnen.', '2. Und er ging.', 'Er kam an. 3. Dann sah er sie.', 'Er schwieg. 334. Sie fragten ihn.', '5. Da redete er.']
        self.assertEqual([n for n, _ in tei.sections(T, '.')], [1, 2, 3, 4, 5])

    def test_words_with_a_prefix_are_not_parted(self):
        words = {'aus': 900, 'der': 900, 'dauert': 90, 'daß': 900, 'die': 900}
        with mock.patch.multiple(scan, KNOWN=words, BAD={'ausdauert', 'daßdie', 'ausder'}):
            self.assertEqual([scan.part(w, False) for w in ('ausdauert', 'daßdie', 'ausder')], ['ausdauert', 'daß die', 'aus der'])

    def test_a_stain_after_the_hyphen_and_a_note_with_a_misread_mark(self):
        self.assertEqual([scan.norm(t) for t in ('das geheimniß⸗—', 'un-—', 'er kam—', 'er kam —')], ['das geheimniß¬', 'un¬', 'er kam—', 'er kam —'])
        self.assertEqual(tei.clean('von Ewigkeit zu Ewigkeit. men.'), 'von Ewigkeit zu Ewigkeit. Amen.')

    def test_speakers_and_plain_texts_have_no_headings(self):
        L = [line(300 + 70 * i, 'Und ſo weiter in dem Texte dieſes Buches') for i in range(12)]
        L[3] = line(510, 'dem Tode. Zweck des ganzen Buches.', 38.0, 500, 1500)
        L[2]['t'] = 'Hier endet nun der Text dieſes Buches.'
        L[4] = line(580, 'Gregor. Wundere dich nicht, o Petrus, darüber daß', 38.0, 200)
        L[3]['t'] = '7. Zweck des ganzen Buches.'

        def kinds(**k):
            with mock.patch.multiple(
                scan, place=lambda v, n: __file__, even=lambda v, n: (SIZE, [dict(l) for l in L], 1), norms=lambda v, a, b: (28.0, 70, 25.0, 60)
            ):
                return [(k, t[:7]) for _, k, t in scan.stream('v', 1, 1, **k)[0]]

        self.assertEqual(kinds(), [('p', 'Und so '), ('head', '7. Zwec'[:7]), ('p', 'Gregor.')])
        self.assertEqual([k for k, _ in kinds(plain=True)], ['p', 'p', 'p'])

    def test_a_verse_after_the_heading_is_text(self):
        C = tei.parted(
            [
                [1, 5, 'Vom Himmel. „Im Anfange schuf Gott', [('p', 'den Himmel.“ So spricht er.')]],
                [2, 6, 'Von den Stern-', [('p', 'deutern. Worin bestehen sie?')]],
                [3, 7, 'Die Sonne ist groß. Wegen', [('p', 'dieser Größe scheint sie.')]],
                [4, 8, 'Vom Meere.', [('p', 'Es ist weit.')]],
            ]
        )
        self.assertEqual([c[2] for c in C], ['Vom Himmel.', 'Von den Sterndeutern.', 'Die Sonne ist groß.', 'Vom Meere.'])
        self.assertEqual(tei.joined(['Er iſt erhöht.', 'LXXIII.', 'Joel 2, 28.', 'Ein Pſalm.']), ['Er iſt erhöht.', 'Ein Pſalm.'])
        self.assertEqual(tei.joined(['Dieſes.', 'Kap. II.', '1. Darum müſſen wir.']), ['Dieſes.', 'Kap. II. 1. Darum müſſen wir.'])
        self.assertEqual([tei.joined([t for _, t in c[3]])[0][:12] for c in C], ['„Im Anfange ', 'Worin besteh', 'Wegen dieser', 'Es ist weit.'])

    def test_the_last_line_of_a_heading_and_the_first_of_the_text(self):
        head = lambda top, t, left=100, right=1900, w=38.0: line(top, t, w, left, right)
        text = [line(1000 + 70 * i, 'Und ſo weiter in dem Texte dieſes Buches,') for i in range(12)]
        body = [
            line(100, 'Vom Symbolum. 17'),
            head(300, '8. Chriſtus wird im Glanze der Majeſtät zum Ge¬'),
            head(370, 'richte kommen und nicht nach Menſchenart'),
            head(440, 'richten.', 800, 1200, 30.0),
            # in spaced type too, but it begins a paragraph
            head(600, '„Von dannen er kommen wird zu richten die', 230),
            *text,
        ]
        with mock.patch.object(scan, 'norms', lambda *_: (28.0, 70, 25.0, 60)), mock.patch.object(scan, 'place', lambda *_: __file__):
            with mock.patch.object(scan, 'even', lambda *_: (SIZE, body, 1)):
                rows = scan.stream('v', 1, 1)[0]
        self.assertEqual(rows[0][1:], ('head', '8. Christus wird im Glanze der Majestät zum Gerichte kommen und nicht nach Menschenart richten.'))
        self.assertEqual((rows[1][1], rows[1][2][:11]), ('p', '„Von dannen'))

    def test_long_passages_are_divided(self):
        long = ' '.join(['So viel davon.'] * 150)
        books = [(None, [(1, 5, 'Eins', [(None, [long, long, 'Ende.'])]), (2, 6, 'Zwei', [(None, ['Kurz.'])])])]
        found = lambda w, B: re.findall(' n="(.*?)"', tei.tei(w, B))
        self.assertEqual(found({}, books), ['1', '1b', '2'])
        self.assertEqual(found({'starts': 1}, books), ['1', 'p1', 'p2', 'p3', '2'])
        self.assertEqual([len(t.split()) for t in tei.shorter([long + ' ' + long])], [402, 402, 96])

    def test_sections_of_letters_have_headings(self):
        page = [
            (1, 'head', '1. Bitte um Antwort.'),
            (1, 'p', 'Es sei. Matth. 7, 13.'),
            (1, 'p', '2) Eine Anmerkung.'),
            (2, 'head', '2. Gruß. Doch — nach dem Glau-'),
            (2, 'p', 'ben lebt er.'),
            (2, 'head', 'III. An Paula.'),
        ]
        w = {'letters': {'v': [[7, 'An Marcella', 1, 0, 2, 900, 2]]}}
        with mock.patch.object(tei, 'stream', lambda *a, **k: (page, [])):
            got = tei.tei(w, tei.build(w))
        self.assertEqual(re.findall('<head>(.*?)<', got), ['An Marcella', 'Bitte um Antwort.', 'Gruß.'])
        self.assertEqual(re.findall('<p>(.*?)<', got), ['Es sei. Matth. 7, 13.', 'Doch — nach dem Glauben lebt er.'])

    def test_cut_paragraphs_are_joined(self):
        self.assertEqual(
            tei.joined(['Er sah den Men-', 'schen und ging.', '421', 'Darauf kam er.']), ['Er sah den Menschen und ging.', 'Darauf kam er.']
        )

    def test_what_is_left_of_marks(self):
        self.assertEqual(tei.clean('· Einige) von ihnen (nicht alle) kamen. ö'), 'Einige von ihnen (nicht alle) kamen.')

    def test_a_verse_is_no_mark(self):
        self.assertEqual(
            tei.clean('Beweis, daß I. Mos. 1, 4 von der Scheidung zu verstehen sei.'), 'Beweis, daß I. Mos. 1, 4 von der Scheidung zu verstehen sei.'
        )
        self.assertEqual(tei.clean('Da er sah, 4 daß es gut war.'), 'Da er sah, daß es gut war.')
        self.assertEqual(
            tei.clean('Ich denke. daß er. d. b. der Vater, bei Matth. und. so auch 3. B. hier'),
            'Ich denke, daß er. d. h. der Vater, bei Matth. und so auch z. B. hier',
        )
        # the mark that closes a speech, read as a second stop
        self.assertEqual(tei.clean('Er sprach: „Es werde Brod.. Der aber'), 'Er sprach: „Es werde Brod.“ Der aber')
        self.assertEqual(tei.clean('Er sprach: „Es werde Licht.?“ Der aber'), 'Er sprach: „Es werde Licht.“ Der aber')
        self.assertEqual(tei.clean('Darum, m. Br., laßt uns,. da es Zeit ist, gehen.!'), 'Darum, m. Br., laßt uns, da es Zeit ist, gehen.')

    def test_sermons_in_two_volumes(self):
        w = {'before': [{'volume': 'a', 'starts': [[1, 5, 'Eins']], 'end': 9}], 'volume': 'b', 'starts': [[2, 3, 'Zwei']], 'end': 7}
        with mock.patch.object(tei, 'speeches', lambda v, w: [(n, a, t, v, w['end']) for n, a, t in w['starts']]):
            self.assertEqual(tei.build(w), [(None, [(1, 5, 'Eins', 'a', 9), (2, 3, 'Zwei', 'b', 7)])])
        self.assertEqual(tei.used(w), ['a', 'b'])

    def test_a_mark_without_its_bracket(self):
        self.assertEqual(tei.clean('nämlich 3 auf keine Weise, wie 8 und 10, * sagt er'), 'nämlich auf keine Weise, wie 8 und 10, sagt er')

    def test_a_book_in_two_volumes_is_one(self):
        out = tei.tei({}, [(3, [(1, 5, 'Eins', [(1, ['Erster Text.'])])]), (3, [(2, 7, 'Zwei', [(1, ['Zweiter Text.'])])])])
        self.assertEqual((out.count('subtype="book"'), out.count('subtype="chapter"')), (1, 2))

    def test_numbers_in_words(self):
        self.assertEqual([tei.ordinal(n) for n in (1, 7, 12, 21, 30)], ['erste', 'siebente', 'zwölfte', 'einundzwanzigste', 'dreißigste'])
        self.assertEqual(tei.spelled('Vierte Srage. Von der Furcht', 55, 'Frage'), '4. Von der Furcht')

    def test_a_summary_below_a_number_is_no_note(self):
        L = [line(100 + 70 * i, 'im Fortschritte der Gottesfurcht besteht') for i in range(12)]
        L += [line(1100, 'LXVII.', 43, 900, 1100), line(1230, 'V. 1. Zum Ende, ein Psalm Davids.', 45), line(1380, 'Inhalt.', 44, 900, 1100)]
        L += [line(1480 + 63 * i, 'In diesem Psalm deutet er die Ankunft', 26) for i in range(12)]
        self.assertEqual(scan.split(L, SIZE)[2], [])

    def test_psalms_and_verses(self):
        P = tei.psalms(
            [
                (1, 'head', 'V. 5. „Preiset ihn.“ Das'),
                (1, 'p', 'sagt er allen. XLVIII.'),
                (2, 'head', 'V. 1. Zum Ende, ein Psalm. In halt.'),
                (2, 'p', 'Er lobt Gott.'),
                (2, 'head', 'V. 1. „Lobet.“'),
                (3, 'head', 'V. 1. „Hilf.“ Denn'),
            ]
        )
        self.assertEqual([t for _, k, t in P if k == 'head'], ['XLVIII. Psalm', '. Psalm'])
        self.assertEqual(
            [t for _, k, t in P if k == 'p'][:3], ['5. „Preiset ihn.“ Das sagt er allen.', '1. Zum Ende, ein Psalm. Inhalt.', 'Er lobt Gott.']
        )

    def test_running_heads_limit_the_numbers(self):
        limits = tei.between({10: 5, 12: 6, 14: 99, 16: 8}, 20)
        self.assertEqual([limits(11), limits(14), limits(18)], [(5, 6), (6, 8), (8, 20)])

    def test_roman_type(self):
        text = '(ihre Briefe) „an Seufzen?).“ (den Vorgesetzten) Seufzer) (wer?) sagt‘, d,. allezeit,.. Weib®;'.split()
        right = '(ihre Briefe) „an Seufzen.“ (den Vorgesetzten) Seufzer (wer?) sagt“, d. allezeit... Weib;'.split()
        self.assertEqual([roman.marks(w, x) for w, x in zip(text, roman.bracketed(text))], right)
        # the other reading has a full stop at the same place
        words = [(10, 10, 90, 40, 'Gut,'), (100, 10, 190, 40, 'Gott'), (200, 10, 290, 40, 'gibt,'), (300, 10, 390, 40, 'Brot')]
        self.assertEqual(roman.commas(words, [(11, 9, 91, 41, 'Gut.'), (200, 10, 290, 40, 'gibt,')]), ['Gut.', 'Gott', 'gibt,', 'Brot'])

    def test_chapters_get_their_usual_numbers(self):
        part = [(None, ['Ein Satz.'])]
        t = tei.tei({'books': [{}]}, [(None, [(18, 1, 'Schriften', part), (18, 2, 'Vertreibung', part), (19, 3, 'Unglück', part)])])
        self.assertEqual(re.findall('n="(.*?)"', t), ['18', '18b', '19'])

    def test_square_brackets_read_as_letters(self):
        with mock.patch.multiple(scan, KNOWN={'und': 9, 'Vater': 9, 'leben': 9, 'eben': 9}, BAD={'lund', 'laß'}):
            self.assertEqual(scan.mend('der Sohn lund Vater! ist, leben! und laß ihn!'), 'der Sohn [und Vater] ist, leben! und laß ihn!')

    def test_square_brackets_that_open_late_or_stay_open(self):
        known = mock.patch.object(scan, 'KNOWN', {'auf', 'was', 'wirklich', 'amatores'})
        bad = mock.patch.object(scan, 'BAD', {'swas', 'swirklich', 'lamatores'})
        with known, bad:
            for read, right in [
                ('auch Das swas auf der Bühne geschieht! schändliche', 'auch Das [was auf der Bühne geschieht] schändliche'),
                ('alsbald swirklich! geschah', 'alsbald [wirklich] geschah'),
                ('Liebhaber lamatores], wo', 'Liebhaber [amatores], wo'),
                ('auch jener ([Leo!] beschwört', 'auch jener [Leo] beschwört'),
                ('die Schützer [der Stadt! waren', 'die Schützer [der Stadt] waren'),
                ('ihr Thoren, seid weise! und doch', 'ihr Thoren, seid weise! und doch'),
            ]:
                self.assertEqual(scan.mend(read), right)

    def test_a_section_that_begins_the_page_is_no_running_head(self):
        text = [line(300 + 70 * i, 'Und ſo weiter in dem Texte dieſes Buches,') for i in range(20)]
        for first, top, head in [
            ('46. Warum alſo, ſagſt du mir das', 230, None),
            ('48. Warum alſo, ſagſt du mir das', 202, None),
            ('46 Über den Gottesſtaat', 230, '46 Über den Gottesſtaat'),
        ]:
            got = scan.split([line(top, first)] + text, SIZE, (28.0, 70, 25.0, 60))[0]
            self.assertEqual(got and got['t'], head)

    def test_a_page_scanned_at_half_the_size_is_made_larger(self):
        size, L = hocr.larger([1220, 2000], [line(100, 'Und ſo weiter', 14.0, 50, 950)])
        self.assertEqual((size, L[0]['top'], L[0]['bot'], L[0]['right'], L[0]['w']), ([2440, 4000], 200, 300, 1900, 28.0))

    def test_images_of_pages_photographed_again_are_emptied(self):
        with tempfile.TemporaryDirectory() as work, mock.patch.object(hocr, 'WORK', work):
            os.mkdir(work + '/pages')
            with open(work + '/pages/v.json', 'w') as f:
                json.dump({f'{n:04}': [SIZE, [line(300, f'Seite {n}')]] for n in range(1, 5)}, f)
            works = {'volumes': {'v': {'twice': [[2, 3]]}}}
            load = json.load
            with mock.patch.object(hocr.json, 'load', lambda f: works if f.name.endswith('works.json') else load(f)):
                out = hocr.volume.__wrapped__(work + '/v')
        self.assertEqual([len(L) for _, L in out.values()], [1, 0, 0, 1])

    def test_a_heading_over_two_chapters(self):
        rows = [
            (1, 'head', '1. Vom Anfang.'),
            (1, 'p', 'Eins.'),
            (2, 'head', '2.—3. Gaben der Hirten.'),
            (2, 'p', '2. Zwei.'),
            (3, 'p', '3. Drei.'),
            (4, 'head', '4. Vom Ende.'),
            (4, 'p', 'Vier.'),
        ]
        C = chap.chapters(rows, 4)
        self.assertEqual([(c[0], c[2]) for c in C], [(1, 'Vom Anfang.'), (2, 'Gaben der Hirten.'), (3, ''), (4, 'Vom Ende.')])
        self.assertEqual([[t for _, t in c[3]] for c in C], [['Eins.'], ['Zwei.'], ['Drei.'], ['Vier.']])

    def test_a_text_that_begins_low_on_a_page_is_no_note(self):
        L = [line(100, 'Briefe. 17')] + [line(300 + 60 * i, 'Der Papst ermahnt den Biſchof zu', 25.0) for i in range(24)]
        L += [line(1900 + 70 * i, 'Wir haben Deinen Brief mit Freude') for i in range(12)]
        with mock.patch.multiple(
            scan, place=lambda v, n: __file__, even=lambda v, n: (SIZE, [dict(l) for l in L], 1), norms=lambda v, a, b: (28.0, 70, 25.0, 60)
        ):
            P, _ = scan.stream('v', 1, 1, begin={1: (1890, 9**9)})
        self.assertEqual(' '.join(t for _, _, t in P).count('Wir haben Deinen Brief'), 12)
        self.assertNotIn('Papst', str(P))

    def test_two_lines_of_a_letter_at_the_foot_of_a_page(self):
        L = [line(100, 'Briefe. 17'), line(1900, 'Wir haben Deinen Brief mit Freude'), line(1970, 'und mit Dank empfangen, wie es')]
        with mock.patch.multiple(
            scan, place=lambda v, n: __file__, even=lambda v, n: (SIZE, [dict(l) for l in L], 1), norms=lambda v, a, b: (28.0, 70, 25.0, 60)
        ):
            P, _ = scan.stream('v', 1, 1, begin={1: (1890, 9**9)})
        self.assertIn('Deinen Brief mit Freude und mit Dank', ' '.join(t for _, _, t in P))

    def test_pages_scanned_at_two_scales(self):
        def rows(k):
            return [line(round((300 + 70 * i) * k), 'Wir haben Deinen Brief mit Freude', 28.0 * k, 0, round(1000 * k)) for i in range(12)]

        pages = {f'{n:04}': [SIZE, rows(0.8 if n == 3 else 1)] for n in range(1, 6)}
        pages['0006'] = [SIZE, rows(1)[:3]]
        with tempfile.TemporaryDirectory() as work:
            for uneven in (True, False):
                hocr.scales.cache_clear()
                with open(work + '/works.json', 'w') as f:
                    json.dump({'volumes': {'v': {'uneven': uneven}}}, f)
                with mock.patch.multiple(hocr, LIST=work + '/works.json', volume=lambda d: pages, page=lambda f: pages[f[-12:-8]]):
                    self.assertEqual(hocr.scales('v'), {3: 1.25} if uneven else {})
                    size, L, k = hocr.even('v', 3)
                    self.assertEqual((k, L[1]['top'], L[1]['right']), (1.25, 370, 1000) if uneven else (1, 296, 800))
                    self.assertEqual(hocr.even('v', 1)[2], 1)
        hocr.scales.cache_clear()

    def test_the_abbreviation_of_holy(self):
        self.assertEqual(scan.mend('auch der bl. Geist und bl. Weihen'), 'auch der hl. Geist und hl. Weihen')

    def test_a_note_that_runs_on_from_the_page_before(self):
        text = [line(300 + 70 * i, 'Wir haben Deinen Brief mit Freude') for i in range(20)]
        rest = [
            line(1860 + 60 * i, t, 25.0)
            for i, t in enumerate(['wollte. Cornelius erklärt dieſes Verhalten', 'aber durch ſeine Furcht vor der Strafe.'])
        ]
        norms = (28.0, 70, 25.0, 60)
        self.assertEqual(scan.run_on(text + rest, SIZE, norms), 20)
        # after a gap of one line the text goes on
        self.assertIsNone(scan.run_on(text + [line(1800 + 70 * i, 'Sehr viele Jahre hindurch lebte ſie') for i in range(3)], SIZE, norms))

    def test_a_short_last_line_that_was_doubted(self):
        with mock.patch.object(scan, 'KNOWN', {'entgegen', 'dem', 'Herrn'}):
            self.assertTrue(scan.sensible('entgegen.“)'))
            self.assertFalse(scan.sensible('eutgcgcn.“)'))
        self.assertIn('Freude.“ Denn', scan.mend('mit Freude.“ Y) Denn er kam.'))
        self.assertEqual(scan.mend('das ewige Leben. ½⁵ Und was'), 'das ewige Leben. Und was')

    def test_texts_with_a_beginning_and_an_end_of_their_own(self):
        asked = []

        def stream(v, a, b, begin=None, near=0):
            asked.append((a, b, begin))
            return [(a, 'p', 'Ein Satz.')], []

        w = {'volume': 'v', 'end': 90, 'starts': [[1, 10, 'An Petrus', [11, 500], [13, 900]], [4, 20, 'An Paulus', [20, 700], [22, 9**9]]]}
        with mock.patch.object(tei, 'stream', stream):
            out = tei.speeches('v', w)
            books = tei.build({'volume': 'v', 'books': [{'n': 2, **w}, {'n': 5, **w}]})
        self.assertEqual([(n, a, t) for n, a, t, _ in out], [(1, 11, 'An Petrus'), (4, 20, 'An Paulus')])
        self.assertEqual(asked[:2], [(11, 13, {11: (500, 9**9), 13: (0, 900)}), (20, 22, {20: (700, 9**9), 22: (0, 9**9)})])
        self.assertEqual([n for n, _ in books], [2, 5])

    def test_a_mark_of_a_note_after_a_quotation_goes(self):
        for left, right in [('Haupt.“e Siehst', 'Haupt.“ Siehst'), ('Ordnung;“ ½ und', 'Ordnung;“ und'), ('Glorie.“Y) Er', 'Glorie.“ Er')]:
            self.assertEqual(scan.mend(left), right)
        self.assertEqual(scan.mend('„Amen,“ so sagt er'), '„Amen,“ so sagt er')

    def test_a_mark_of_a_note_read_as_the_end_of_a_quotation(self):
        self.assertEqual(tei.unopened('Im nächsten Jahre“ stirbt der Kaiser.'), ('Im nächsten Jahre stirbt der Kaiser.', 0))
        self.assertEqual(tei.unopened('Er sagt „vorher“ und nachher.'), ('Er sagt „vorher“ und nachher.', 0))
        # opened in the paragraph before
        self.assertEqual(tei.unopened('und den Sohn“ hat er gesagt.', 1), ('und den Sohn“ hat er gesagt.', 0))

    def test_number_of_a_chapter_within_a_paragraph(self):
        C = [[30, 80, '', [('p', 'Er ist zu verdammen. 31. Ferner dürfte man sich wundern.'), ('p', 'Weiter.')]], [32, 83, '', [('p', 'Doch wir.')]]]
        self.assertEqual(
            tei.hidden(C, 32),
            [
                [30, 80, '', [('p', 'Er ist zu verdammen.')]],
                [31, 80, '', [('p', 'Ferner dürfte man sich wundern.'), ('p', 'Weiter.')]],
                [32, 83, '', [('p', 'Doch wir.')]],
            ],
        )
        C = [[1, 5, '', [('p', 'Am Ende. 2. Mos. 4, 5 steht das. 3. Kap.')]], [2, 6, '', [('p', 'Gut.')]]]
        self.assertEqual(tei.hidden(C, 2), C)

    def test_a_mark_of_a_note_read_as_a_letter(self):
        self.assertEqual(scan.mend('lange bewahrt hat,s wenn er sagt:“ „Wer will.“'), 'lange bewahrt hat, wenn er sagt: „Wer will.“')
        self.assertEqual(scan.mend('Er sagte: „Wer will,“ „der komme.“'), 'Er sagte: „Wer will,“ „der komme.“')

    def test_running_heads_of_letters(self):
        for t in ('28. Brief d. P. an Flavianus v. J. 449. 201', '280 XXXVII. Damasus I. (366—384); echte Schreiben.'):
            self.assertTrue(scan.TITLE.match(t), t)
        self.assertFalse(scan.TITLE.match('Wir haben deinen Brief gelesen, geliebtester Bruder, und'))

    def test_named_chapters_of_a_letter(self):
        P = [
            (1, 'p', 'Leo dem Bischofe (seinen Gruß).'),
            (1, 'p', '1. Cap. Durch den Bericht. 2. Cap. Damit also. Hiezu 2. Tim. 3.'),
            (2, 'head', '3. Cap. Ueber die Priester.'),
            (2, 'p', 'Obwohl sie, um leichter zu täuschen.'),
        ]
        C = tei.counted(P, 3)
        self.assertEqual([(n, h) for n, _, h, _ in C], [(1, ''), (2, ''), (3, 'Ueber die Priester.')])
        self.assertEqual(C[1][3], [('p', 'Damit also. Hiezu 2. Tim. 3.')])
        # one that has only a heading is not lost
        self.assertEqual(tei.counted([(1, 'head', '1. Cap. Als ich kam.')], 1)[0][3], [('p', 'Als ich kam.')])

    def test_numbered_sections_of_a_letter(self):
        S = tei.numbered(
            ['Leo dem Bischofe.', '1. Seit Langem.', '2. (1. Cap.) Ein Diakon darf nicht. 3. Wer aber kommt.', 'Er bleibe.', '5. Endlich.']
        )
        self.assertEqual(
            S,
            [
                (None, ['Leo dem Bischofe.']),
                (1, ['Seit Langem.']),
                (2, ['Ein Diakon darf nicht.']),
                (3, ['Wer aber kommt.', 'Er bleibe.']),
                (5, ['Endlich.']),
            ],
        )
        self.assertEqual(tei.numbered(['Nur ein Satz.', '1. Und einer.']), [])

    def test_the_greeting_of_a_letter_with_chapters_stays(self):
        P = [(5, 'p', 'Leo (sendet) dem Septimus (seinen Gruß).'), (5, 'p', '1. Cap. Nachdem wir. 2. Cap. Wir befehlen.')]
        w = {'cap': True, 'letters': {'v': [[2, 'An Septimus', 5, 100, 5, 9**9, 2]]}}
        with mock.patch.object(tei, 'stream', lambda *a, **k: (P, [])):
            text = str(tei.letters(w))
        self.assertIn('Leo (sendet) dem Septimus', text)
        self.assertIn('Wir befehlen.', text)

    def test_an_order_of_service(self):
        rows = [
            line(200, 'Chryſoſtomus 131', 20.0, 800, 1200),
            line(300, '1. Bitten.', 33.0, 800, 1200),
            line(400, 'Der Prieſter wendet ſich zum Volke und', 33.0),
            line(470, 'ſpricht:', 33.0, 800, 1100),
            line(570, 'Der Herr ſei mit euch allen, und er erhalte uns in ſeinem', left=200),
            line(640, 'Frieden, jetzt und immer.', right=900),
            line(710, 'B. Amen. ö', left=200, right=500),
            line(810, 'Pſalm 122.', 33.0, 800, 1200),
            line(910, 'Zu dir erhebe ich meine Augen, der du im Himmel wohneſt,', left=200),
            line(980, '† o Herr und Gott.“', right=700),
        ]
        with mock.patch.object(scan, 'page', lambda f: (SIZE, rows)), mock.patch.object(scan, 'norms', lambda *a: (28.0, 70, 25.0, 60)):
            got = scan.rites('v', 5, 5, {5: (0, 9**9)}, 1)
        self.assertEqual(
            [(k, t) for _, k, t in got],
            [
                ('head', '1. Bitten.'),
                ('p', 'Der Priester wendet sich zum Volke und spricht:'),
                ('p', 'Der Herr sei mit euch allen, und er erhalte uns in seinem Frieden, jetzt und immer.'),
                ('p', 'R. Amen.'),
                ('p', 'Psalm 122.'),
                ('p', 'Zu dir erhebe ich meine Augen, der du im Himmel wohnest, † o Herr und Gott.'),
            ],
        )

    def test_short_answers_at_the_foot_are_no_notes(self):
        text = [line(300 + 70 * i, 'Und ſo weiter in dem Texte dieſes Buches,') for i in range(20)]
        answers = [line(1800, 'Das Volk.', 27.0, 800, 1200), line(1900, 'Amen.', 27.0, 200, 400)]
        self.assertEqual(scan.foot(text + answers, SIZE, (28.0, 70, 25.0, 60)), 22)
        notes = [line(1800 + 58 * i, t, 24.0) for i, t in enumerate(['1) Das Eileton iſt das Altartuch; in ihm', 'mit den hl. Reliquien.'])]
        self.assertEqual(scan.foot(text + notes, SIZE, (28.0, 70, 25.0, 60)), 20)

    def test_the_mark_of_a_note_read_as_a_closing_mark(self):
        self.assertEqual(scan.closed(['Amen.“', 'Er sagt: „Kommet!“ Und sie kamen.“']), ['Amen.', 'Er sagt: „Kommet!“ Und sie kamen.'])

    def test_brackets_and_crosses_at_the_beginning_stay(self):
        self.assertEqual(tei.clean('[Er spricht leise:] Denn dieß'), '[Er spricht leise:] Denn dieß')
        self.assertEqual(tei.clean('† Herrschaft, † Ewigkeit'), '† Herrschaft, † Ewigkeit')
        self.assertEqual(tei.clean('[ Denn dieß'), 'Denn dieß')

    def test_speeches_of_a_dialogue(self):
        self.assertEqual(
            tei.spoken(['A. Ist er Gott? B. Gewiß. A. Und Mensch, wie z. B. Paulus sagt.', 'B. Auch Das. B. Es bleibt so.'], 'AB'),
            ['A. Ist er Gott?', 'B. Gewiß.', 'A. Und Mensch, wie z. B. Paulus sagt.', 'B. Auch Das. B. Es bleibt so.'],
        )

    def test_corrected_lines(self):
        with tempfile.TemporaryDirectory() as work, mock.patch.object(hocr, 'WORK', work):
            os.mkdir(work + '/pages')
            with open(work + '/pages/v.json', 'w') as f:
                json.dump({'0001': [SIZE, [line(300, 'Das Volk. ö'), line(500, 'Das Volk.'), line(700, 'Amen.')]]}, f)
            right = {'v': {'0001': {'Das Volk.': 'Amen, amen.', 'Amen.': '2. Bitten.\nHerr!'}}}
            with mock.patch.object(hocr, 'corrections', lambda what: right):
                L = hocr.volume.__wrapped__(work + '/v')['0001'][1]
        # the very line before one that only begins like it, and a line above that was not read
        self.assertEqual([(l['top'], l['t']) for l in L], [(300, 'Das Volk.'), (500, 'Amen, amen.'), (590, '2. Bitten.'), (700, 'Herr!')])

    def test_books_of_letters(self):
        w = {
            'id': 'x',
            'books': [{'n': 1, 'letters': {'v': [[1, 'Taufe', 5, 0, 5, 99, 0]]}}, {'n': 2, 'letters': {'v': [[1, 'Weihe', 6, 0, 6, 99, 0]]}}],
        }
        self.assertEqual(tei.used(w), ['v'])
        with mock.patch.object(tei, 'stream', lambda v, a, z, **k: ([(a, 'head', 'Was sie ist'), (a, 'p', f'Seite {a}.')], [])):
            got = tei.build({**w, 'summed': True})
        self.assertEqual([(n, [c[2] for c in C]) for n, C in got], [(1, ['Taufe. Was sie ist']), (2, ['Weihe. Was sie ist'])])

    def test_only_proofread_pages_of_wikisource_count(self):
        page = '<pagequality level="%d" user="" />\'\'\'Das\'\'\' Thal, die Eßluſt'
        self.assertEqual(wikisource_words.words(page % 3), ['Das', 'Thal', 'die', 'Eßlust'])
        self.assertIsNone(wikisource_words.words(page % 1))

    def test_a_second_reading_mends_the_first(self):
        W = lambda *t, y=100: [(100 + 200 * i, y, 280 + 200 * i, y + 40, x) for i, x in enumerate(t)]
        sure = {'fremde', 'Lehre', 'vergehen'}.__contains__
        got = roman.letters(W('die', 'iremde', 'Lehre.'), W('die', 'fremde', 'Lehre.'), sure, sure)
        self.assertEqual([w[4] for w in got], ['die', 'fremde', 'Lehre.'])
        # a word divided between two lines
        two = [(900, 100, 1000, 140, 'ver-'), (100, 170, 280, 210, 'zehen')]
        got = roman.divided(
            two, roman.collections.defaultdict(list, {3: [(900, 100, 1000, 140, 'ver-')], 4: [(100, 170, 280, 210, 'gehen')]}), sure, sure
        )
        self.assertEqual([w[4] for w in got], ['ver-', 'gehen'])
        # stains: marks before a small letter that the other reading lacks
        got = roman.specks(W('der.', 'Geist:', 'ward', 'müde.'), W('der', 'Geist', 'ward', 'müde.'))
        self.assertEqual([w[4] for w in got], ['der', 'Geist', 'ward', 'müde.'])
        got = roman.commas(W('Er', 'ging,', 'Dann', 'kam,', 'wer', 'rief,', 'Paulus'), W('Er', 'ging.', 'Dann', 'kam,', 'wer', 'rief,', 'Paulus'))
        self.assertEqual(got, ['Er', 'ging.', 'Dann', 'kam,', 'wer', 'rief,', 'Paulus'])

    def test_a_name_in_spaced_letters(self):
        W = [(100 + 60 * i, 100, 150 + 60 * i, 140, x) for i, x in enumerate(('M', 'a', 'rkion', 'sagt'))]
        self.assertEqual([w[4] for w in roman.spaced(W, {'Markion', 'sagt'}.__contains__)], ['Markion', '', '', 'sagt'])

    def test_numbers_of_lines_in_verses(self):
        w = {'id': 'x', 'starts': [[1, 5, 'Lied', 0, 10]], 'end': 5, 'volume': 'v', 'lines': True}
        with mock.patch.object(tei, 'stream', lambda v, a, z, **k: ([(a, 'p', 'Lob sei dir, (5) der du kamst, (10) und Dank.')], [])):
            self.assertEqual(tei.speeches('v', w)[0][3], [(None, ['Lob sei dir, der du kamst, und Dank.'])])

    def test_the_margin_with_the_numbers_of_stanzas(self):
        row = lambda y, *W: (None, (W[0][0], y, 900, y + 40), [(None, (x, y, x + (150 if t[0].isalpha() else 40), y + 40), t) for x, t in W])
        L = [row(300 + 60 * i, (200, 'und'), (380, 'weiter')) for i in range(8)]
        L[3] = row(480, (130, '2.'), (200, 'Der'), (380, 'Herr'))
        with mock.patch.object(hanging, 'ink', lambda im, k, x0, y0, x1, y1: 99 * (y0 > 470 and y1 < 530 and x1 > 150)):
            self.assertEqual(hanging.margin(L, None, 1, 115), ([3], 200))

    def test_the_sign_of_a_paragraph(self):
        W = lambda *t: [(None, (900 + 60 * i, 300, 940 + 60 * i, 340), x) for i, x in enumerate(t)]
        for t, number in ((('$', '4.', '|'), '4'), (('§', '5.'), '5'), (('8', '3.'), '3'), (('Ss', '1:'), '1'), (('$:2,', ';'), '2'), (('§',), '')):
            self.assertEqual(italic.paragraph(W(*t)), number)
        self.assertIsNone(italic.paragraph(W('werden,')))
        self.assertIsNone(italic.paragraph([]))
        # the notes at the foot stand in smaller type
        L = [(None, (100, 0, 100 + n * 30, 40), W('x' * 30)) for n in (30, 30, 24, 24)]
        self.assertEqual(italic.foot(L, 30, [False] * 4), 2)

    def test_three_readings_vote_on_the_stops(self):
        W = lambda *t: [(100 + 200 * i, 100, 280 + 200 * i, 140, x) for i, x in enumerate(t)]
        for ours, first, third, right in (
            ('kam;', 'kam,', 'kam:', 'kam,'),
            ('kam.', 'kam,', 'kam,', 'kam,'),
            ('kam.', 'kam,', 'kam.', 'kam.'),
            ('kam.', 'kam.“', 'kam.‘', 'kam.“'),
            ('Ich', '„Ich', '‚Ich', '„Ich'),
            ('-Wort', 'Wort', 'Wort', 'Wort'),
        ):
            self.assertEqual(roman.votes(W('er', ours), W('er', first), W('er', third)), ['er', right])

    def test_names_whose_marks_no_model_reads(self):
        text = [line(300 + 70 * i, 'Da ſprach Schäpür, der Kö⸗' if i % 2 else 'nig, zu Schäpürs Leuten') for i in range(20)]
        with (
            mock.patch.object(scan, 'corrections', lambda f: {'v': {'Schäpür(s?)': r'Schâpûr\1'}} if f == 'names' else {}),
            mock.patch.object(scan, 'norms', lambda *_: (28.0, 70, 25.0, 60)),
            mock.patch.object(scan, 'place', lambda *_: __file__),
            mock.patch.object(scan, 'even', lambda *_: (SIZE, text, 1)),
        ):
            rows, _ = scan.stream('v', 1, 1)
        self.assertIn('Schâpûr, der König, zu Schâpûrs Leuten', ' '.join(t for _, _, t in rows))

    def test_the_works_name_their_volumes(self):
        d = tei.listed()
        for w in d['works']:
            book, translator = tei.source(w, d['volumes'])
            self.assertTrue(book and translator)
            self.assertIn('Read by machine', tei.header(w, d['volumes']))
        self.assertTrue(hocr.place('x', 7).endswith('ocr/x/0007.hocr.gz'))


if __name__ == '__main__':
    unittest.main()
