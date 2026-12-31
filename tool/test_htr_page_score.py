import json
from hashlib import sha256
from pathlib import Path
import tempfile
import unittest

from htr_page_score import score_panel


def page(rows, size=100):
    lines = []
    for number, (y, order, text) in enumerate(rows):
        lines.append(f'<TextLine id="l{number}" custom="readingOrder {{index:{order};}}">'
                     f'<Coords points="10,{y} 80,{y} 80,{y + 5} 10,{y + 5}"/>'
                     f'<TextEquiv index="0"><Unicode>{text}</Unicode></TextEquiv>'
                     '<TextEquiv index="1"><Unicode>editorial expansion</Unicode></TextEquiv>'
                     '</TextLine>')
    return (f'<PcGts><Page imageWidth="{size}" imageHeight="{size}"><TextRegion>' + ''.join(lines)
            + '</TextRegion></Page></PcGts>').encode()


class FolioScores(unittest.TestCase):
    def test_orders_lines_and_counts_extra_lines_and_missing_folios(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            first = page([(30, 1, 'beta'), (10, 0, 'alpha')])
            for name in ('one', 'missing', 'exact'):
                (root / f'{name}.xml').write_bytes(first)
            panel = root / 'panel.json'
            panel.write_text(json.dumps({'pages': [
                {'id': name, 'reference': f'{name}.xml', 'sha256': sha256(first).hexdigest(),
                 'split': 'held-out', 'scope': 'whole-page'} for name in ('one', 'missing', 'exact')]}))
            predictions = root / 'predictions'
            (predictions / 'one').mkdir(parents=True)
            (predictions / 'exact').mkdir()
            (predictions / 'one/page.xml').write_bytes(page([(10, 1, 'alpha'), (30, 0, 'beta'), (50, 2, 'extra')]))
            (predictions / 'exact/page.xml').write_bytes(page([(10, 0, 'alpha'), (30, 1, 'beta')]))
            result = score_panel(panel, predictions)
            first, missing, exact = result['pages']
            self.assertEqual((2, 1, 1), (first['geometry_matched_lines'], first['unmatched_prediction_boxes'],
                                        first['reading_order_inversions']))
            self.assertGreater(first['nfc_cer'], 0)
            self.assertEqual((1, 1.0, 0.0), (missing['missing_pages'], missing['nfc_cer'], exact['nfc_cer']))
            self.assertEqual(30, result['summaries'][0]['nfc_reference_characters'])
            (root / 'one.xml').write_text('changed')
            with self.assertRaisesRegex(ValueError, 'reference PAGE checksum failed'):
                score_panel(panel, predictions)


if __name__ == '__main__':
    unittest.main()
