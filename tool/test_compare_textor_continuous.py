import unittest
from compare_textor_continuous import align, compare_continuous, component
from compare_textor_mgh import NS

def tei(body):
    return ('<TEI xmlns="'+NS[1:-1]+'"><text><body>'+body+'</body></text></TEI>').encode()
class ContinuousTests(unittest.TestCase):
    def test_exact_split_boundary(self):
        z=align('a b c d e f g h const ancia i j k l m n o'.split(),
                'a b c d e f g h constancia i j k l m n o'.split())
        self.assertEqual(z.get('changed_ref',0),0)
        self.assertEqual(z.get('boundary_equiv_ref'),2)
        self.assertEqual(z.get('boundary_equiv_textor'),1)
    def test_missing_page_marker_is_not_missing_text(self):
        a=tei('<p><pb n="1"/>a b c d e f g <pb n="2"/>h i j k l m n <pb n="3"/>o p q r s t u</p>')
        b=tei('<p><pb n="1"/>a b c d e f g h i j k l m n <pb n="3"/>o p q r s t u</p>')
        z=compare_continuous(a,b)
        self.assertEqual(z.get('changed_ref',0),0)
        self.assertEqual(z['missing_marker_groups'][0]['reference_pages'],['1','2'])
        self.assertEqual(z['missing_marker_groups'][0]['equal_tokens'],14)
        bad=tei('<p><pb n="1"/>a b c d e f g <pb n="3"/>o p q r s t u</p>')
        z=compare_continuous(a,bad)
        self.assertEqual(z['missing_marker_groups'][0]['changed_ref'],7)
    def test_scope_and_order(self):
        a=tei('<div type="work" n="first"><p><pb n="1"/>a b c d e f</p></div><div type="work" n="second"><p><pb n="2"/>g h i j k l</p></div>')
        b=tei('<p><pb n="1"/>a b c d e f</p>')
        self.assertEqual(compare_continuous(a,b,['first'])['equal_tokens'],6)
        with self.assertRaises(ValueError):component(a,['second','first'])
        with self.assertRaises(ValueError):component(a,['ambiguous'])
        with self.assertRaises(ValueError):compare_continuous(a,tei('<p><pb n="2"/>g h i j k l <pb n="1"/>a b c d e f</p>'))
    def test_real_deletion_and_insertion_not_split(self):
        a='alpha beta gamma delta epsilon zeta eta theta iota kappa lambda mu nu xi omicron'.split()
        b='alpha beta gamma delta epsilon zeta theta iota kappa lambda mu nu xi omicron pi'.split()
        z=align(a,b)
        self.assertEqual(z.get('changed_ref'),1)
        self.assertEqual(z.get('changed_textor'),1)
