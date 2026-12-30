"""Generator invariants that need no downloaded corpus."""
import json
import unittest

import latin_names
import train_latin_analogy
from train_latin_quantity import train


class PipelineTest(unittest.TestCase):
    def test_quantity_conflicts_are_local(self):
        evidence = ['cōnātus'] * 3 + ['conātus']
        self.assertEqual(dict(train('\n'.join(evidence))), {'conatus': 'conātus'})
        self.assertEqual(dict(train('rēx\nrēx')), {})

    def test_name_source_and_paradigm(self):
        data = json.loads(latin_names.SOURCE.read_text())
        self.assertEqual(latin_names.generate(data), latin_names.OUTPUT.read_text())
        block = next(b for b in data['forms'] if b.get('paradigm') == 'second-ius')
        block['members'][0][1] = 'Vergil'
        with self.assertRaises(ValueError):
            latin_names.generate(data)

    def test_analogy_uses_dictionary_labels_and_distinct_lemmas(self):
        root = train_latin_analogy.ROOT
        index = (root / 'latin_verbs.g.dart').read_text()
        rules = list(train_latin_analogy.train(index))
        self.assertTrue(all(n >= 30 for _, _, _, n in rules))
        self.assertTrue(any(ending == 'auerunt' and lemma == 'o' for ending, lemma, _, _ in rules))
        self.assertEqual((root / 'latin_analogy.g.dart').read_text(),
                         '\n'.join(train_latin_analogy.render(rules)) + '\n')
