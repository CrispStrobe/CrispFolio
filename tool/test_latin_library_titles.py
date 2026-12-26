"""The list of works has the authors and titles of `latin_library_titles.txt`."""

import os
import unittest

HERE = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def lines(path):
    with open(os.path.join(HERE, path), encoding='utf-8') as file:
        return file.read().splitlines()


class LatinLibraryTitles(unittest.TestCase):
    def test_the_list_of_works_has_them(self):
        rows = {}
        for line in lines('packages/folio_import/lib/src/works/latin_library.g.dart'):
            cells = line.split('\t')
            if len(cells) > 4:
                rows[cells[0]] = cells[3], cells[4]
        seen = set()
        for line in lines('tool/latin_library_titles.txt'):
            if not line or line.startswith('#'):
                continue
            id, author, title = (part.strip() for part in line.split('|'))
            self.assertNotIn(id, seen)
            seen.add(id)
            self.assertTrue(title, id)
            self.assertEqual(rows.get('latin-library.' + id), (author, title), id)


if __name__ == '__main__':
    unittest.main()
