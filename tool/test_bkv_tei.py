"""How the pages of the Bibliothek der Kirchenväter become TEI."""
import unittest
import xml.etree.ElementTree as ET

import bkv_tei

LONG = ' '.join(['Wort'] * 90) + '.'


def page(*blocks, notes='<div class="footnotes"><ol><li id="fn:1"><p>Hebr. 7</p></li></ol></div>'):
    return '<main><div class="">\n' + '\n'.join(blocks) + notes + '</div></main><footer><p>Impressum</p></footer>'


def places(tree, pages, **options):
    found = bkv_tei.passages({'title': 'T', **options}, tree, lambda n: pages[n])
    return {key: ' / '.join([*(f'<{h}>' for h in heads), *texts]) for key, heads, texts in found}


class BkvTei(unittest.TestCase):
    def test_numbers_of_titles(self):
        for title, n in {'12.': '12', 'IV. Kapitel.': '4', 'Cap. XV': '15', 'Erstes Buch: Vom Sittlichguten': '1', 'Der dritte Tag': '3', '[Vierte] Rede gegen die Arianer': '4', 'Ps 23.': '23',
                         'Vorwort: Zweck': 'pr', 'Christus und die Kirche': None, 'Des hl. Athanasius Brief': None}.items():
            self.assertEqual(bkv_tei.number(title), n, title)

    def test_sections_are_the_numbers_in_the_text(self):
        first = page('<h2>1. Von der Flucht.</h2>', '<p><a href="https://bkv.unifr.ch/works/2/versions/2/scans/c1.jpg">S. 426</a> Wiederholt gesagt.<sup id="fnref1:1"><a href="#fn:1">1</a></sup></p>', '<p>2. Wer ist selig?</p>', '<p>Und wer nicht?</p>')
        second = page('<h2>2. Von den Städten.</h2>', '<p>3. Die Schrift <em>lehrt</em> es.</p>')
        self.assertEqual(
            places([(0, 'Werk', None), (1, '1. Von der Flucht.', 2), (1, '2. Von den Städten.', 3)], {2: first, 3: second}),
            {'1.1': '<Von der Flucht.> / Wiederholt gesagt.', '1.2': 'Wer ist selig? / Und wer nicht?', '2.3': '<Von den Städten.> / Die Schrift \x02lehrt\x03 es.'},
        )

    def test_books_chapters_and_their_summaries(self):
        tree = [(0, 'Werk', None), (1, 'Einleitung des Übersetzers', 2), (1, 'Erstes Buch', None), (2, 'I. Kapitel. Vom Anfang', 3), (3, '1.', 4), (3, '2.', 5), (1, 'Zweites Buch', None), (2, 'I. Kapitel', 6)]
        pages = {2: page(f'<p>{LONG}</p>'), 3: page('<h3>I. Kapitel. Vom Anfang</h3>', '<p>Was darin steht [1—2].</p>'), 4: page('<h4>1.</h4>', '<p>Im Anfang.</p>'), 5: page('<p>2. Und dann.</p>'), 6: page('<p>Ein neues Buch.</p>')}
        self.assertEqual(places(tree, pages), {'1.1.1': '<Erstes Buch> / <I. Kapitel. Vom Anfang> / <Was darin steht [1—2].> / Im Anfang.', '1.1.2': 'Und dann.', '2.1': '<Zweites Buch> / Ein neues Buch.'})
        self.assertEqual(list(places(tree, pages, level=1)), ['1', '2', '1b'])

    def test_a_letter_without_numbers(self):
        self.assertEqual(places([(0, 'Brief', 1)], {1: page('<p>Lieber Bruder!</p>', '<p>Lebe wohl.</p>')}), {'p1': 'Lieber Bruder!', 'p2': 'Lebe wohl.'})

    def test_the_file(self):
        work = {'id': 'bkv.x', 'title': 'T & T', 'author': 'A', 'source': 'S', 'key': 'cpg-1', 'slug': 's', 'translators': ['Franz Beispiel'], 'file': 'x'}
        tei, count = bkv_tei.convert(work, {('cpg-1', 's'): [(0, 'W', None), (1, '1.', 2)]}, lambda key, slug, n: page('<p>Vorher.</p>', '<p>1. Eins &amp; zwei.</p>', '<p>2. Drei.</p>'))
        root = ET.fromstring(tei.encode())
        self.assertEqual(count, 3)
        n = '{http://www.tei-c.org/ns/1.0}'
        self.assertEqual([d.get('n') for d in root.iter(n + 'div')][1:], ['1', 'pr', '1', '2'])
        self.assertIn('https://bkv.unifr.ch/works/cpg-1/versions/s', tei)
        self.assertNotIn('Hebr', tei)

    def test_letters_of_one_work(self):
        work = {'id': 'bkv.x', 'title': 'Epistolae', 'author': 'A', 'source': 'S', 'parts': [['66', 'k', 'a'], ['77', 'k', 'b']], 'file': 'x'}
        tree = [(0, 'Brief', None), (1, '1.', 2)]
        tei, count = bkv_tei.convert(work, {('k', 'a'): tree, ('k', 'b'): tree}, lambda key, slug, n: page(f'<p>Brief {slug}.</p>'))
        n = '{http://www.tei-c.org/ns/1.0}'
        self.assertEqual([d.get('n') for d in ET.fromstring(tei.encode()).iter(n + 'div')][1:], ['66', '1', '77', '1'])
        self.assertNotIn('role="translator"', tei)


if __name__ == '__main__':
    unittest.main()
