import json
import unittest

from latin_evidence import consensus, export, observations


def sample(*parts):
    return '<div><span class="word">' + ''.join(
        f'<span class="syll {tag}">{text}</span>' for tag, text in parts
    ) + '</span></div>'


class LatinEvidenceTest(unittest.TestCase):
    def test_compact_preserves_attribution_and_exclusions(self):
        data = dict(hints={'arma': 'armă'}, evidence={'arma.3': {}},
                    source='credit', excluded=['Vergil'])
        compact = json.loads(export(data, compact=True))
        self.assertEqual(compact, dict(hints=data['hints'], source='credit', excluded=['Vergil']))
        self.assertEqual(json.loads(export(data)), data)
        self.assertIn('evidence', data)

    def test_only_single_nuclei_with_evidence(self):
        line = sample(('long', 'Rē'), ('short', 'gi'), ('short', 'na'))
        self.assertEqual(list(observations(line)), [('regina', 1, 'ē'), ('regina', 3, 'ĭ')])
        line = sample(('long', 'ar'), ('elided', 'mā'), ('long', 'ae'), ('short', 'que'))
        self.assertEqual(list(observations(line)), [])

    def test_independent_unanimous_votes_per_offset(self):
        line = sample(('long', 'rē'), ('short', 'gi'), ('long', 'na'))
        rows = [('A', '1', line), ('A', '2', line)]
        self.assertFalse(consensus(rows + [('A', '3', line)])['hints'])
        rows.append(('B', '3', line))
        self.assertFalse(consensus([rows[0], rows[2], rows[2]])['hints'])
        self.assertEqual(consensus(rows)['hints'], {'regina': 'rēgĭna'})
        rows.append(('B', '4', sample(('short', 're'), ('long', 'gina'))))
        self.assertEqual(consensus(rows)['hints'], {'regina': 'regĭna'})
