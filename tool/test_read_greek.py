import importlib.util
import os
import re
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


if __name__ == '__main__':
    unittest.main()
