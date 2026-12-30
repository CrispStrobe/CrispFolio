import json
import os
from pathlib import Path
import unittest
from latin_fragments import fragments
from latin_verbs import generate_person, pronoun_person, verified

ROOT = Path(__file__).resolve().parents[1]


class CandidateTest(unittest.TestCase):
    @unittest.skipUnless(os.getenv('FOLIO_DICTLINE'), 'Requires pinned WORDS dictionary')
    def test_generated_fields(self):
        lines = verified(os.environ['FOLIO_DICTLINE'],
                         '8f6c0fc84d12859abc863eac84ddd49b7e039503855ca34c1d44a6e78abf7569')
        target = ROOT / 'packages/folio_core/lib/src/latin_person.g.dart'
        self.assertEqual(generate_person(lines), target.read_text())

    def test_benchmark_denominators(self):
        reports = json.loads((ROOT / 'docs/benchmarks/latin-candidate-gaps.json').read_text())
        previous = json.loads((ROOT / 'docs/benchmarks/latin-pipeline-r214.json').read_text())
        scores = {w['sha256']: w['scores']['strict/all'] for w in previous['corpora']}
        for row in reports:
            self.assertEqual(sum(row['before'].values()), sum(row['after'].values()))
            if row['group'] == 'development':
                score = scores.pop(row['sha256'])
                self.assertEqual(row['before']['strict'], score['first'] + score['lower'])
        self.assertFalse(scores)

    def test_dictionary_paradigms(self):
        for code, kind, stem, person in [
                ('51', 'PERS', 'x', 1), ('52', 'PERS', 'x', 2),
                ('53', 'PERS', 'n', 1), ('53', 'PERS', 'v', 2),
                ('41', 'PERS', 'i', 3), ('54', 'REFLEX', 'zzz', 3),
                ('42', 'DEMONS', 'i', None), ('10', 'INDEF', 'x', None)]:
            self.assertEqual(pronoun_person((stem,), code, kind), person)
        with self.assertRaises(KeyError):
            pronoun_person(('unreviewed',), '53', 'PERS')

    def test_preserves_blocks_and_strips_only_links(self):
        row = '1\tMāter\tmater\tNOUN\t_\tCase=Nom\t_\t_\t_\t_'
        linked = row + '\tlink'
        self.assertEqual(list(fragments('# meta\n\n' + linked + '\n\n' + linked)),
                         [(('mater',), row)] * 2)
        with self.assertRaises(ValueError):
            list(fragments(row))
