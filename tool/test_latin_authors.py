from pathlib import Path
from tempfile import TemporaryDirectory
import unittest

from latin_authors import blocks, source_matches


class SourceScreenTest(unittest.TestCase):
    def test_eight_word_match_normalizes_marks_and_letters(self):
        same = tuple('iulius uidet unum duo tria quattuor quinque sex septem'.split())
        shorter = same[:7]
        self.assertEqual(source_matches([same, shorter], [
            'Jūlius videt unum, duo tria\nquattuor quinque sex.'
        ]), {same})

    def test_never_join_distinct_training_files(self):
        sample = tuple('abcdefghi')
        self.assertEqual(source_matches([sample], ['a b c d', 'e f g h i']), set())

    def test_retain_annotations_only_in_the_scoring_block(self):
        with TemporaryDirectory() as tmp:
            path = Path(tmp) / 'test'
            row = '1\tMāter\tmater\tNOUN\t_\tCase=Nom\t0\troot\t_\t_'
            path.write_text(row + '\n\n' + row)
            self.assertEqual(blocks(path), [(row, ('mater',))] * 2)
