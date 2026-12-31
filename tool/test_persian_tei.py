import json
import os
import tempfile
import unittest
import xml.etree.ElementTree as ET
import zipfile

import persian_tei

N = '{http://www.tei-c.org/ns/1.0}'
WORK = {'id': 'x', 'title': 'T', 'author': 'A', 'translators': ['B'], 'source': 'S', 'gutenberg': 1}


def places(tei):
    """What stands at each place, and the headings above it."""
    found, heads = {}, []

    def walk(e, path):
        for c in e:
            n = c.get('n')
            if c.tag == N + 'head':
                heads.append((''.join(c.itertext()), len(found)))
            elif c.tag == N + 'l':
                found['.'.join((*path, n))] = ' '.join(''.join(c.itertext()).split())
            elif c.tag == N + 'ab':
                found['.'.join(path)] = ' '.join(''.join(c.itertext()).split())
            else:
                walk(c, (*path, n))

    walk(ET.fromstring(tei.encode()).find(f'.//{N}body')[0], ())
    return found, heads


def verse(*lines):
    return ''.join(f'<div class="verse">{v}<!--verse--></div>\n' for v in lines)


class PersianTei(unittest.TestCase):
    def test_what_the_translator_has_beyond_a_couplet_belongs_to_the_one_before(self):
        self.assertEqual(persian_tei.persian_places([[1, 1], [3, 5]], 6), [1, 2, 2, 2, 3, 4])

    def test_a_couplet_without_a_translation_has_no_place(self):
        self.assertEqual(persian_tei.persian_places([[2, 1], [5, 3]], 4), [2, 3, 5, 6])

    def test_a_story_has_the_numbers_of_the_book(self):
        page = ('<h3>Proem.</h3>\n' + verse('From reed-flute hear;<a class="fnanchor" href="#Footnote_1_1">1</a>', 'What plaint<span class="linenum">1</span>',
                                            'a', 'b', 'c', 'd') + '<h3>I.<br></h3><p>The Prince.</p>' + verse('e', 'f') +
                '<h2>THE END</h2><div class="footnotes"><div class="footnote"><p><a class="label" href="#x" id="Footnote_1_1">1</a>\nA note.</p></div></div>')
        tei = persian_tei.convert({**WORK, 'form': 'story', 'places': {'1': [[1, 1], [3, 4]]}}, page)
        found, heads = places(tei)
        self.assertEqual(found, {'1.1': 'From reed-flute hear;A note. / What plaint', '1.2': 'a / b c / d', '1.3': 'e / f'})
        self.assertEqual(heads, [('Proem.', 0), ('I. The Prince.', 2)])
        self.assertIn('<note>A note.</note>', tei)

    def test_headings_that_the_persian_text_counts_as_halves_of_couplets(self):
        page = '<h2><a id="PROLOGUE"></a>PROLOGUE</h2>' + verse('a', 'b', 'c', 'd') + '<h4>2. Next</h4>' + verse('e', 'f') + 'THE END'
        found, heads = places(persian_tei.convert(
            {**WORK, 'form': 'chapters', 'places': {}, 'broken': [], 'captions': {'2': [5]}}, page))
        self.assertEqual(found, {'2.1': 'a / b', '2.2': 'c / d', '2.3': 'e', '2.4': 'f'})
        self.assertEqual(heads, [('PROLOGUE', 0), ('2. Next', 2)])

    def test_poems_have_the_number_of_the_ghazal(self):
        poem = '<h3 class="c011">{}</h3><div class="linegroup"><div class="group"><div class="line">{}</div><div class="line in6">b</div></div></div>'
        page = poem.format('I', 'a') + poem.format('II', 'c') + '<h2>NOTES</h2><h3 class="c012" id="II">II</h3><p>On it.</p><h2>End</h2>'
        found, heads = places(persian_tei.convert({**WORK, 'form': 'poems', 'ghazals': [81, None]}, page))
        self.assertEqual(found, {'ghazal.81': 'a / b', 'poem.2': 'c / bOn it.'})
        self.assertEqual(heads, [('I', 0), ('II', 1)])

    def test_tales_have_the_numbers_of_the_persian_text(self):
        tale = '<h4 id="x">{}</h4><p id="y">{}</p>'
        page = ('<h2 id="a">CHAPTER II</h2><p>Of Dervishes</p>' + tale.format('I', 'One.') + tale.format('III', '<i>Three</i>.') + '<p>* * *</p>' +
                tale.format('IV', 'Not there.') + tale.format('V', 'Five.</p><p>In it six.') +
                '<h2>THE CONCLUSION OF THE BOOK</h2><p>Done.</p><footer>x</footer>')
        tei = persian_tei.convert({**WORK, 'form': 'tales', 'conclusion': '9', 'within': {'In it': '5'},
                                   'places': {'2': [[1, 1], [2, 3], ['2b', 4], [4, 5]]}}, page)
        top = ET.fromstring(tei.encode()).find(f'.//{N}body')[0][0]
        self.assertEqual([(d.get('n'), [p.text for p in d]) for d in top.findall(N + 'div')],
                         [('1', ['One.']), ('2', ['Three.']), ('2b', ['Not there.']), ('4', ['Five.']), ('5', ['In it six.']), ('9', ['Done.'])])
        self.assertEqual(top.find(N + 'head').text, 'Chapter 2. Of Dervishes')

    def test_quatrains_stand_by_the_persian_numbers_and_the_others_after_them(self):
        one = ('<p class="center"><a id="WHIN{0}"></a>{0}.</p><div class="poem"><div class="stanza"><span class="i0">a{0}<br></span>'
               '<span class="i0">b<br></span><span class="i2">c<br></span><span class="i0">d<br></span></div></div>{1}')
        page = one.format(1, '') + one.format(2, '<p class="small"><a id="NOTE_WHIN2"></a>2. C. L. <i>Note</i>.</p>') + '<h2>Next</h2>'
        tei = persian_tei.convert({**WORK, 'form': 'quatrains', 'persian': {'7': 2}}, page)
        top = ET.fromstring(tei.encode()).find(f'.//{N}body')[0]
        self.assertEqual([(d.get('n'), d.find(N + 'head').text, [a.text for a in d.iter(N + 'ab')]) for d in top],
                         [('7', '2', ['a2 / b', 'c / d']), ('w1', '1', ['a1 / b', 'c / d'])])
        self.assertEqual(top.find(f'.//{N}note').text, 'C. L. Note.')

    def test_stanzas_keep_the_order_of_the_translator(self):
        one = ('<p class="center"><a id="FITZ5{0}"></a>{0}.</p><div class="poem"><div class="stanza"><span class="i0">a{0}<a id="q" class="fnanchor">[3]</a><br></span>'
               '<span class="i0">b<br></span><span class="i0">c<br></span><span class="i0">d<br></span></div></div><p>Remark</p>')
        page = '<a id="ANALYSIS_OF">' + one.format('I') + one.format('II') + one.format('III') + '<a id="APPENDIX">'
        tei = persian_tei.convert({**WORK, 'form': 'stanzas', 'persian': {'1': 9, '3': 2}}, page)
        top = ET.fromstring(tei.encode()).find(f'.//{N}body')[0]
        self.assertEqual([(d.get('n'), d.find(N + 'head').text, [a.text for a in d.iter(N + 'ab')]) for d in top],
                         [('9', '1', ['aI / b', 'c / d']), ('f2', '2', ['aII / b', 'c / d']), ('2', '3', ['aIII / b', 'c / d'])])


    def test_selections_have_the_numbers_of_the_verses_and_the_summaries_between_them(self):
        page = ('<h2>BOOK I</h2><h3>Story I.<br/>The Lion.</h3><p>He tells<sup>l</sup> of a lion.</p><p>And a hare.</p><h4>Trust.</h4>'
                '<p>a favor,<br/>b<br/><br/>c<sup>2</sup><br/>d,,<br/>e<br/>f<br/>g<br/>h</p><p>NOTES:</p>'
                '<ol><li>Koran l. I.</li><li>See the Raz, I. 400.</li></ol><h3>Story II.</h3><p>”Tis x” said ’ y’<br/>z</p>')
        details = {'words': {'favor': 'favour'}, 'books': {'1': {
            'places': [[7, 1], [9, 5], ['w1', 7], [3, 9]], 'corrections': [['d,,', 'd,'], ['V ”Tis x', 'V ‘Tis x']]}}}
        with tempfile.TemporaryDirectory() as folder:
            with open(os.path.join(folder, 'd.json'), 'w', encoding='utf-8') as f:
                json.dump(details, f)
            with zipfile.ZipFile(os.path.join(folder, 'b.epub'), 'w') as book:
                book.writestr('OEBPS/Text/Section0001.xhtml', page)
            work = {**WORK, 'form': 'selections', 'archive': 'b', 'details': os.path.join(folder, 'd.json')}
            with zipfile.ZipFile(os.path.join(folder, 'b.epub')) as book:
                tei = persian_tei.convert(work, book)
        top = ET.fromstring(tei.encode()).find(f'.//{N}body')[0][0]
        self.assertEqual([(e.tag[len(N):], e.get('n'), ' '.join(''.join(e.itertext()).split())) for e in top], [
            ('head', None, 'Story I. The Lion.'), ('div', 's1', 'He tellsKoran l. 1. of a lion. And a hare.'), ('head', None, 'Trust.'),
            ('l', '7', 'a favour, / b'), ('l', '8', 'cSee the Raz, l. 400. / d,'), ('l', '9', 'e / f'), ('l', 'w1', 'g / h'),
            ('head', None, 'Story II.'), ('l', '3', '’Tis x” said ‘y’ / z')])
        self.assertEqual([n.text for n in top.iter(N + 'note')], ['Koran l. 1.', 'See the Raz, l. 400.'])

    def test_a_divan_has_the_numbers_of_the_persian_poems_and_couplets(self):
        line = lambda n, *halves: f'<l n="{n}">' + ''.join(f'<seg n="1">{h} ### </seg>' for h in halves) + '</l>'
        page = ('<div type="textpart" subtype="letter" n="1" xml:id="Alif">'
                '<div type="textpart" subtype="poem" n="1">' + line(1, 'Ho ! Saki ,', "say : \" Fnd it !\"") + line(2, 'c', 'd') + line(3, 'e', 'f') + '</div>'
                '<div type="textpart" subtype="poem" n="2">' + line(1, 'g', 'h') + line(2, '', 'i') + line(3, 'j', 'k') + line(4, 'l') + '</div></div>'
                '<div type="textpart" subtype="letter" n="2" xml:id="Ba"><div type="textpart" subtype="poem" n="1">'
                + line(1, 'IV. (4)') + line(2, "(0 friend) 1 go, 'Abid 's", 'm') + line(3, 'n', 'o') + '</div>'
                '<div type="textpart" subtype="poem" n="2">' + line(1, 'g', 'h') + '</div></div></body>')
        details = {'words': {'Fnd': 'Find'}, 'corrections': [["'Abid 's", "'Abid's"]],
                   'poems': {'1.1': [7, '2 1 -'], '1.2': [5, '1 7.4 2'], '2.1': ['-', '- -']}}
        with tempfile.TemporaryDirectory() as folder:
            with open(os.path.join(folder, 'd.json'), 'w', encoding='utf-8') as f:
                json.dump(details, f)
            work = {**WORK, 'form': 'divan', 'perseus': 'p', 'details': os.path.join(folder, 'd.json')}
            tei = persian_tei.convert(work, page)
        poems = ET.fromstring(tei.encode()).find(f'.//{N}body')[0][0]
        self.assertEqual(poems.get('n'), 'ghazal')
        self.assertEqual([(p.get('n'), [(v.get('n'), v.text) for v in p]) for p in poems], [
            ('7', [('2', 'Ho! Saki, / say: “Find it!”'), ('1', 'c / d'), ('w1', 'e / f'), ('4', 'i / j')]),
            ('5', [('1', 'g / h'), ('2', 'k / l')]),
            ('w1', [('1', '(O friend) I go, ‘Abid’s / m'), ('2', 'n / o')])])

    def test_a_table_has_the_place_of_each_couplet_and_what_the_persian_text_lacks(self):
        rows = ('place\tpage\tfirst half\tsecond half\n0.1.1\t1\tIn the name\t"of God!\n0.1.-\t1\ta\tb\n0.1.-\t1\tc\td\n'
                 '1.2.3\t26\te\tf\n1.2.2\t26\tg\th\n1.1.9\t27\ti\tj\n1.2.4\t27\tk\tl\n')
        work = {**WORK, 'form': 'table', 'table': 't', 'scans': 's'}
        body = ET.fromstring(persian_tei.convert(work, rows).encode()).find(f'.//{N}body')[0]
        self.assertEqual([[(s.get('n'), [(v.get('n'), v.text) for v in s]) for s in c] for c in body], [
            [('1', [('1', 'In the name / “of God!'), ('w1', 'a / b'), ('w2', 'c / d')])],
            [('2', [('3', 'e / f'), ('2', 'g / h'), ('4', 'k / l')]), ('1', [('9', 'i / j')])]])
        self.assertIn('from a scan of', persian_tei.header(work))
        self.assertIn('from two scans of', persian_tei.header({**work, 'scans': 's, t'}))

    def test_a_retelling_has_the_verses_of_a_place_in_one_passage(self):
        page = 'place\tpage\tline\tnote\n7.2\t1\ta\t\n7.2\t1\tb\tA note.\nw1\t2\tc\t\n5.1.3-8\t2\td\t\n'
        work = {**WORK, 'form': 'retelling', 'table': 't.tsv', 'scans': 'a, b', 'compared': 'the texts of two printings'}
        tei = persian_tei.convert(work, page)
        self.assertEqual(places(tei)[0], {'7.2': 'a / bA note.', 'w1': 'c', '5.1.3-8': 'd'})
        self.assertIn('<ab>a /\nb<note>A note.</note></ab>', tei)
        self.assertIn('the texts of two printings that were compared', tei)
        with self.assertRaises(AssertionError):
            persian_tei.convert(work, page + '7.2\t3\te\t\n')

    def test_the_pieces_of_prose_have_the_numbers_of_one_or_several_paragraphs(self):
        page = 'place\tpage\tkind\ttext\n4.1.2-3\t1\ttitle\tOf & Fire\n4.1.2-3\t1\t\tFire{A note.}, then.\n4.1.2-3\t1\t\tNext.\n1.5\t2\t+\tMore.\n'
        work = {**WORK, 'form': 'prose', 'table': 't.tsv', 'scans': 'a, b'}
        tei = persian_tei.convert(work, page)
        self.assertIn('n="2-3">\n<head>Of &amp; Fire</head>\n<p>Fire<note>A note.</note>, then.</p>\n<p>Next.</p>\n</div>', tei)
        self.assertIn('<div type="textpart" n="1">\n<div type="textpart" n="5">\n<p>More.</p>', tei)
        self.assertIn('an abridgement in an order of its own', tei)
        with self.assertRaises(AssertionError):
            persian_tei.convert(work, page + '4.1.2-3\t3\t\tAgain.\n')


if __name__ == '__main__':
    unittest.main()
