import unittest
import xml.etree.ElementTree as ET
from prepare_transread_span_gold import gold_links, sentences


def align(*pairs):
    root = ET.Element('cesAlign')
    for a, b in pairs:
        ET.SubElement(root, 'link', xtargets=' '.join(a) + ';' + ' '.join(b))
    return root


class TransReadGoldTest(unittest.TestCase):
    def test_explicit_null_and_many_unit_uncertainty(self):
        docs = [dict.fromkeys(['1', '2', '3', '4']), dict.fromkeys(['a', 'b', 'c', 'd'])]
        _, status, sure, possible = gold_links(align((['1'], ['a']), (['2'], []),
            (['3', '4'], ['b', 'c']), ([], ['d'])), docs, 4)
        self.assertEqual(status[0]['2'], 'absent')
        self.assertEqual(status[1]['d'], 'absent')
        self.assertEqual(sure, [['1', 'a']])
        self.assertEqual(possible, [['3', 'b'], ['3', 'c'], ['4', 'b'], ['4', 'c']])

    def test_clipped_counterpart_not_absent(self):
        docs = [dict.fromkeys(['1', '2', '3']), dict.fromkeys(['a', 'b', 'c'])]
        _, status, sure, possible = gold_links(align((['1'], ['a', 'c']), (['2'], []), (['3'], ['b'])), docs, 2)
        self.assertEqual(status[0]['1'], 'partial')
        self.assertEqual(status[0]['2'], 'absent')
        self.assertEqual(status[1]['b'], 'unknown')
        self.assertEqual(sure, [])
        self.assertEqual(possible, [['1', 'a']])

    def test_incomplete_or_duplicate_review_fails(self):
        docs = [dict.fromkeys(['1', '2']), dict.fromkeys(['a'])]
        for root in (align((['1'], ['a'])), align((['1'], ['a']), (['2'], ['a'])),
                     align((['1'], ['a']), (['missing'], [])), align(([], []))):
            with self.subTest(root=ET.tostring(root)), self.assertRaises(ValueError):
                gold_links(root, docs, 2)

    def test_preserve_exact_token_sequence_and_punctuation(self):
        valid = ET.fromstring('<text><p><s id="1"><w>A</w><w>β</w><w>!</w></s></p></text>')
        self.assertEqual(sentences(valid), {'1': 'A β !'})
        with self.assertRaises(ValueError):
            sentences(ET.fromstring('<text><s id="1"><w> </w></s><s id="1"><w>x</w></s></text>'))
