import unittest
from arabic_controlled import panel, score


class Controlled(unittest.TestCase):
    def test_scoring(self):
        rows = panel()
        self.assertEqual(len(rows), 24)
        predictions = [(r['sentence'], 'test', dict(text=r['surface'], selected=0, pos='X',
                        analyses=[dict(pos=r['stem'], diac=r['reading'])])) for r in rows]
        totals = score(rows, predictions)['totals']['test']
        self.assertEqual(len(totals), 4)
        for group in totals.values():
            self.assertEqual(group['joint'], 6)
            self.assertEqual(group['token_pos'], 0)
        with self.assertRaises(ValueError):
            score(rows, predictions[:-1])
        with self.assertRaises(ValueError):
            score(rows, predictions + predictions[:1])
