import json
import tempfile
import unittest
from pathlib import Path
from xml.etree import ElementTree as ET

from pilot_review import SOURCE_READER, TEI_NS, build_continuous, build_review, main


def _line(ref, reading, **fields):
    return {'id': f'ocr-{ref}', 'sourceRef': ref, 'diplomatic': reading,
            'consensus': reading, 'reading': reading, 'joinsNext': False, 'changes': [], **fields}


def panel():
    expansion = {'kind': 'expansion', 'before': 'aīam', 'after': 'animam',
                 'status': 'uncertain', 'score': 0.81}
    return [{'id': 'pilot-21', 'book': 'I', 'witnesses': {'bamberg': {
        'scan': 21, 'printedFolio': 'XIr', 'url': 'https://example.test/scan/21',
    }}, 'lines': [
        {**_line('21.45', 'Vidit aīam suam cu¬'), 'changes': [expansion], 'joinsNext': True},
        {**_line('21.46', 'pidam de aīam aīam'), 'changes': [expansion]},
        _line('21.47', 'Et adiuuit.'),
    ]}]


class ReviewTest(unittest.TestCase):
    def test_editable_loci_and_unreviewed_proposals(self):
        source = panel()
        tei, ledger = build_review(source)
        xml = ET.fromstring(ET.tostring(tei))
        xmlns = {'t': TEI_NS}
        edition = xml.findall('t:text/t:body/t:ab', xmlns)
        self.assertEqual([line.get('n') for line in edition], ['21.45', '21.46', '21.47'])
        self.assertEqual(edition[0].get('source'), f'{SOURCE_READER}bamberg/21.45')
        self.assertEqual(edition[0].find('t:pb', xmlns).get('n'), 'XIr')
        self.assertIsNone(xml.find('t:facsimile/t:surface/t:graphic', xmlns))
        self.assertEqual(edition[0].find('t:pb', xmlns).tail, 'Vidit ')
        apparatus = edition[0].find('t:app', xmlns)
        self.assertEqual(apparatus.findtext('t:lem', namespaces=xmlns), 'aīam')
        self.assertEqual(apparatus.findtext('t:rdg', namespaces=xmlns), 'animam')
        self.assertIsNone(apparatus.find('t:rdg', xmlns).get('wit'))
        self.assertEqual(apparatus.find('t:rdg', xmlns).get('cert'), 'low')
        self.assertEqual(apparatus.tail, ' suam cu¬')
        self.assertIn('[21.46]', edition[0].find('t:note[@type="pilot-join"]', xmlns).text)
        self.assertIsNone(edition[1].find('t:app', xmlns))
        self.assertIn('aīam → animam', edition[1].find('t:note[@type="pilot-expansion"]', xmlns).text)
        ledger_line = ledger['pages'][0]['lines'][0]
        self.assertEqual(ledger_line['sourceUrl'], f'{SOURCE_READER}bamberg/21.45')
        self.assertEqual(ledger_line['changes'][0]['score'], 0.81)
        self.assertEqual(ledger_line['changes'][1]['targetRef'], '21.46')
        self.assertNotIn('presentation', source[0]['lines'][0]['changes'][0])

    def test_source_reference_stays_with_munich_even_with_bamberg_page_id(self):
        source = panel()
        source[0]['witnesses']['munich'] = {'scan': 23, 'url': 'https://example.test/munich/23'}
        for i, line in enumerate(source[0]['lines'], start=45):
            line['sourceRef'] = f'23.{i}'
        tei, ledger = build_review(source, source_witness='munich')
        self.assertEqual(tei.find('.//ab').get('source'), f'{SOURCE_READER}munich/23.45')
        self.assertEqual(ledger['pages'][0]['id'], 'pilot-21')
        self.assertEqual(ledger['sourceWitness'], 'munich')

    def test_continuous_joins_keep_both_original_links(self):
        pages = panel()
        for code, line in zip('bdb', pages[0]['lines'], strict=True):
            line['v2Before'] = code
        doc = build_continuous(pages, source_witness='bamberg')
        first, second = doc.findall('text/body/ab')
        self.assertEqual(''.join(first.itertext()), 'Vidit aīam suam cupidam de aīam aīam')
        self.assertEqual(second.get('n'), '21.47')
        segments = first.findall('seg')
        self.assertEqual([seg.get('corresp') for seg in segments],
                         [f'{SOURCE_READER}bamberg/21.45', f'{SOURCE_READER}bamberg/21.46'])
        self.assertIsNone(doc.find('.//app'))

    def test_refuses_duplicate_source_references(self):
        source = panel()
        source[0]['lines'].append(_line('21.45', 'Duplicate'))
        with self.assertRaisesRegex(ValueError, 'Duplicate Bamberg line reference'):
            build_review(source)

    def test_overlapping_proposals_do_not_claim_word_anchors(self):
        source = panel()
        line = source[0]['lines'][0]
        line['changes'].append({'kind': 'spelling', 'before': 'aīam suam', 'after': 'animam suam'})
        tei, ledger = build_review(source)
        self.assertIsNone(tei.find('.//app'))
        self.assertTrue(all(c['presentation'] == 'note' for c in ledger['pages'][0]['lines'][0]['changes']))

    def test_cli_writes_both_outputs(self):
        with tempfile.TemporaryDirectory() as temp:
            source = Path(temp, 'panel.json')
            source.write_text(json.dumps({'pages': panel()}), encoding='utf-8')
            out = Path(temp, 'out')
            main([str(source), str(out), '--id', 'test-pilot'])
            self.assertEqual(json.loads((out / 'review.json').read_text())['editionId'], 'test-pilot')
            self.assertTrue((out / 'test-pilot.xml').is_file())


if __name__ == '__main__':
    unittest.main()
