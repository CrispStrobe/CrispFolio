import unittest
import xml.etree.ElementTree as ET

import ganjoor_tei

N = '{http://www.tei-c.org/ns/1.0}'
WORK = {'path': 'p/w', 'persian_title': 'T', 'persian_author': 'A'}


def verse(order, position, text, index):
    return {'VOrder': order, 'Position': position, 'Text': text, 'CoupletIndex': index}


def poem(path, title='بخش ۱'):
    return {'FullUrl': path, 'Title': title}


def category(poems=(), below=()):
    return {'Poems': list(poems), 'ChildCats': [{'FullUrl': path, 'Title': title} for path, title in below]}


def converted(files, **options):
    """What stands at each place, and the headings with the number of passages before them."""
    tei, sources = ganjoor_tei.convert({**WORK, **options}, files.__getitem__, 'c')
    found, heads = {}, []

    def walk(e, path):
        for c in e:
            if c.tag == N + 'head':
                heads.append((c.text, len(found)))
            elif c.tag == N + 'p':
                found['.'.join(path)] = ''.join(c.itertext())
            else:
                walk(c, (*path, c.get('n')))

    walk(ET.fromstring(tei.encode()).find(f'.//{N}body')[0], ())
    return found, heads, sources


PROSE = {'SourceName': 'x', 'Verses': [verse(1, 'Paragraph', 'نثر', 0)]}


class GanjoorTei(unittest.TestCase):
    def test_a_paragraph_and_a_couplet_have_one_place_each(self):
        found, heads, sources = converted({
            '/p/w/_cat': category([poem('/p/w/sh1', 'حکایت شمارهٔ ۱'), poem('/p/w/sh2', 'بخش ۲ - ذکر')]),
            '/p/w/sh1': {'SourceName': 'x', 'PoemSummary': 'machine', 'Verses': [
                verse(2, 'Right', 'a ', 1), verse(1, 'Paragraph', 'نثر', 0), verse(3, 'Left', 'b', 1),
                verse(4, 'Paragraph', ' ', 2), verse(5, 'CenteredVerse1', '* * *', 3), verse(6, 'Right', 'c', 4)]},
            '/p/w/sh2': PROSE,
        })
        self.assertEqual(found, {'1.1': 'نثر', '1.2': 'a / b', '1.3': 'c', '2.1': 'نثر'})
        self.assertEqual(heads, [('ذکر', 3)], 'a number alone is no heading')
        self.assertEqual(sources, ['x'])

    def test_a_preface_comes_first_and_what_ends_a_book_last(self):
        found, heads, _ = converted({
            '/p/w/_cat': category([poem('/p/w/khateme', 'خاتمه'), poem('/p/w/dibache', 'دیباچه'), poem('/p/w/fehrest', 'فهرست')],
                                  [('/p/w/bab1', 'باب اول')]),
            '/p/w/bab1/_cat': category([poem('/p/w/bab1/sh1', 'باب اول')]),
            '/p/w/khateme': PROSE, '/p/w/dibache': PROSE, '/p/w/bab1/sh1': PROSE,
        })
        self.assertEqual(list(found), ['preface.1', '1.1.1', 'end.1'])
        self.assertEqual(heads, [('دیباچه', 0), ('باب اول', 1), ('خاتمه', 2)])

    def test_the_second_part_of_a_chapter_goes_on_counting(self):
        found, _, _ = converted({
            '/p/w/_cat': category([poem('/p/w/bab1'), poem('/p/w/bab1part2')]), '/p/w/bab1': PROSE, '/p/w/bab1part2': PROSE,
        })
        self.assertEqual(list(found), ['1.1', '1.2'])

    def test_names_of_folders_are_given_and_none_is_guessed(self):
        files = {'/p/w/_cat': category(below=[('/p/w/ghazals', 'غزلیات')]),
                 '/p/w/ghazals/_cat': category([poem('/p/w/ghazals/sh1')]), '/p/w/ghazals/sh1': PROSE}
        self.assertEqual(list(converted(files, names={'ghazals': 'ghazal'})[0]), ['ghazal.1.1'])
        with self.assertRaises(ValueError):
            converted(files)

    def test_remarks_are_notes(self):
        found = ganjoor_tei.units([verse(1, 'Paragraph', 'a', 0), {'VOrder': 2, 'Position': 'Comment', 'Text': 'n'}])
        self.assertEqual(found, [(['a'], ['n'])])

    def test_printed_forms_become_letters(self):
        self.assertEqual(ganjoor_tei.plain('ﻣ\ufe92\u202c\xa0ا\u200bب می\u200cرود'), 'مب اب می\u200cرود')


if __name__ == '__main__':
    unittest.main()
