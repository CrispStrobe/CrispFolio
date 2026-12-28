import importlib.util
import os
import re
import tempfile
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location('read_greek', os.path.join(HERE, 'read_greek.py'))
read_greek = importlib.util.module_from_spec(spec)
spec.loader.exec_module(read_greek)


def line(left, at, right):
    return [left, 1000 + at * 100, right, 1000 + at * 100 + 80]


class Grid(unittest.TestCase):
    def test_pieces_of_a_line_are_one_row(self):
        lines = [line(100, i, 1100) for i in range(6)]
        lines[3:4] = [line(100, 3, 600), [620, 1310, 1100, 1390]]
        rows = read_greek.grid(lines)
        self.assertEqual([round(r[1]) for r in rows], [1040, 1140, 1240, 1340, 1440, 1540])
        self.assertTrue(all(r[0] == 100 and r[2] == 1100 for r in rows))

    def test_a_row_that_was_missed_is_read_if_something_stands_there(self):
        lines = [line(100, i, 1100) for i in range(8) if i != 4]
        self.assertEqual(len(read_greek.grid(lines, lambda *_: False)), 7)
        rows = read_greek.grid(lines, lambda *_: True)
        self.assertEqual([round(r[1]) for r in rows], [1040 + 100 * i for i in range(8)])

    def test_two_columns_stay_apart(self):
        rows = read_greek.grid([line(100, i, 1100) for i in range(5)] + [line(1200, i, 2200) for i in range(5)])
        self.assertEqual([r[0] for r in rows], [100] * 5 + [1200] * 5)


class Replace(unittest.TestCase):
    page = ('<x><OBJECT width="9" height="9"><LINE><WORD coords="100,90,200,10">rov</WORD>'
            '<WORD coords="600,90,700,10">Domini</WORD></LINE></OBJECT>')

    def replaced(self, words):
        pages = {1: [[[90, 0, 300, 100], words]]}
        return read_greek.replace(self.page + self.page[3:] + '</x>', pages)

    def test_the_words_of_the_row_take_the_place_of_what_stood_there(self):
        made = self.replaced([['τοῦ', 100, 150], ['<Κυρίου', 160, 290]])
        first, second = made.split('</OBJECT>')[:2]
        self.assertIn('rov', first)
        self.assertEqual(re.findall('>([^<>\\s]+)</WORD>', second), ['Domini', 'τοῦ', '&lt;Κυρίου'])
        self.assertTrue(made.endswith('</OBJECT></x>'))

    def test_what_is_latin_stays_as_the_archive_read_it(self):
        self.assertIn('rov', self.replaced([['rum', 100, 150]]).split('</OBJECT>')[1])

    def test_latin_letters_in_a_greek_word_are_greek_ones(self):
        for word, right in [('Bαβυλὼν', 'Βαβυλὼν'), ('E\u0314τέρου', 'Ἑτέρου'), ('κοιvὸν', 'κοινὸν'), ('κειlμενον', 'κειlμενον'),
                            ('I.', 'I.'), ('Abαβ', 'Abαβ'), ('λόγος', 'λόγος')]:
            self.assertEqual(read_greek.in_greek(word), right)

    def test_a_broken_word_goes_on_without_an_accent_of_its_own(self):
        rows = [[[90, 0, 300, 100], [['νεώ-', 100, 150]]],
                [[90, 100, 300, 200], [['\u0301τεροι', 100, 150], ['\u0301', 160, 170], ['ὧδε', 180, 290]]]]
        self.assertEqual([[w[0] for w in words] for _, words in read_greek.cleaned(rows)], [['νεώ-'], ['τεροι', 'ὧδε']])

    def test_a_broken_word_has_its_accent_once(self):
        def after(first, second):
            rows = [[[90, i * 100, 300, i * 100 + 100], [[w, 100, 150]]] for i, w in enumerate((first, second))]
            return read_greek.cleaned(rows)[1][1][0][0]
        self.assertEqual(after('λέ-', 'έγομεν'), 'γομεν')
        self.assertEqual(after('Πνεύ-', 'ήματι'), 'ματι')
        self.assertEqual(after('ἀπο-', 'έχειν'), 'έχειν')
        self.assertEqual(after('λέ-', 'οντος'), 'οντος')
        self.assertEqual(after('ἄνθρω-', 'πός'), 'πός')
        self.assertEqual(after('λέγω', 'ἕως'), 'ἕως')

    def test_a_line_that_was_read_twice_stands_once(self):
        def row(top, text, left=90):
            return [[left, top, left + 900, top + 100], [[w, left, left + 9] for w in text.split()]]
        rows = [row(0, 'δεῖν ἔγνῳ ὁ'), row(30, 'δεῖν ἔγνω ὁ αὐτο'), row(130, 'δεῖν ἔγνω ὁ αὐτο'),
                row(130, 'δεῖν ἔγνω ὁ αὐτο', 1100), row(150, 'καὶ τὰ λοιπά')]
        self.assertEqual(read_greek.cleaned(rows), rows[1:])


class Kept(unittest.TestCase):
    row = [[[90, 0, 300, 100], [['τοῦ', 100, 150]]]]

    def test_a_run_goes_on_after_the_last_whole_page(self):
        with tempfile.TemporaryDirectory() as t:
            rows = read_greek.Rows(t, 142)
            rows.add(7, self.row)
            with open(rows.path, 'a') as f:
                f.write('[8,[[[90,')
            again = read_greek.Rows(t, 142)
            self.assertEqual(again.pages, {7: self.row})
            again.add(8, [])
            again.finish()
            done = read_greek.Rows(t, 142)
            self.assertTrue(done.finished)
            self.assertEqual(done.pages, {7: self.row, 8: []})
            self.assertEqual(os.listdir(t), ['142.rows.jsonl.gz'])

    def test_only_what_is_more_and_wanted_comes_from_an_earlier_run(self):
        with tempfile.TemporaryDirectory() as earlier, tempfile.TemporaryDirectory() as out:
            for volume in 15, 142, 143:
                rows = read_greek.Rows(earlier, volume)
                rows.add(1, self.row)
            here = read_greek.Rows(out, 142)
            here.add(1, [])
            here.add(2, [])
            read_greek.bring(earlier, out, [15, 142])
            self.assertEqual(sorted(os.listdir(out)), ['142.rows.jsonl', '15.rows.jsonl'])
            self.assertEqual(len(read_greek.Rows(out, 142).pages), 2)

    def test_letters_that_differ(self):
        self.assertEqual(read_greek.differing('λόγος', 'λόγον'), 1)
        self.assertEqual(read_greek.differing('', 'λόγον'), 5)


if __name__ == '__main__':
    unittest.main()
