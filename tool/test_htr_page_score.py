import json
from hashlib import sha256
from pathlib import Path
import tempfile
from types import SimpleNamespace
import unittest

from htr_page_score import page_lines, score_panel, two_column_order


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
    def test_text_only_reference_scores_all_text_without_geometry_claims(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            text = b'alpha\nbeta\n'
            (root / 'gold.txt').write_bytes(text)
            (root / 'folio').mkdir()
            (root / 'folio/page.xml').write_bytes(page([(10, 0, 'alpha'), (30, 1, 'beta')]))
            panel = root / 'panel.json'
            panel.write_text(json.dumps({'pages': [
                {'id': 'folio', 'reference': 'gold.txt', 'sha256': sha256(text).hexdigest(),
                 'split': 'unverified', 'scope': 'whole-page'}]}))
            row, = score_panel(panel, root)['pages']
            self.assertEqual((2, 0, 0.0), (row['reference_lines'], row['geometry_reference_pages'],
                                           row['nfc_cer']))
            self.assertEqual(0, row['unmatched_prediction_boxes'])

    def test_column_order_keeps_a_crop_that_spans_the_gutter(self):
        left = [SimpleNamespace(bbox=(10, y, 65 if y == 40 else 30, 5)) for y in (10, 20, 30, 40)]
        right = [SimpleNamespace(bbox=(60, y, 30, 5)) for y in (10, 20, 30, 40)]
        mixed = left[:3] + right + left[3:]
        self.assertEqual(left + right, two_column_order(mixed, (100, 100), 'ltr'))
        self.assertEqual(left, two_column_order(left, (100, 100), 'ltr'))

    def test_reads_an_alto_reference_at_its_original_image_size(self):
        lines, size = page_lines(b'<alto><Layout><Page WIDTH="100" HEIGHT="200">'
                                 b'<PrintSpace><TextBlock><TextLine HPOS="1" VPOS="2" WIDTH="10" HEIGHT="5">'
                                 b'<String CONTENT="alpha"/></TextLine></TextBlock></PrintSpace>'
                                 b'</Page></Layout></alto>')
        self.assertEqual(((100, 200), 'alpha', (1, 2, 10, 5)), (size, lines[0].text, lines[0].bbox))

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
            with self.assertRaisesRegex(ValueError, 'reference checksum failed'):
                score_panel(panel, predictions)


if __name__ == '__main__':
    unittest.main()
