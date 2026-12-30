import unittest
import xml.etree.ElementTree as ET

from semantic_scope_consensus import add_consensus, scope_global_consensus
from prepare_consensus_scope_transfer import split_punctuation, numbered_records, atoms, marker_paragraph


class ScopeConsensusTest(unittest.TestCase):
    def setUp(self):
        self.ap=['a']*6+['c']
        self.bp=['b']*6+['d']
        self.pair={('a','b')}
        self.old={(0,0),(5,5)}
        self.anchors={('a','b'):self.old}

    def run_rule(self, local, global_claims=None, *, scope=None, both=None,
                 anchors=None, strict=True):
        return add_consensus(self.old,local,local if global_claims is None else global_claims,
            self.anchors if anchors is None else anchors,self.ap,self.bp,
            self.pair if scope is None else scope,self.pair if both is None else both,strict)

    def test_additive_global_composition(self):
        hybrid={(0,0),(1,1),(6,6)}; recovered={(2,2),(0,6)}
        self.assertEqual(scope_global_consensus(hybrid,recovered,set(),self.ap,self.bp),hybrid|recovered)
        self.assertEqual(scope_global_consensus(hybrid,recovered,self.pair,self.ap,self.bp,
            self.pair|{("a","d")}),hybrid|{(2,2)})

    def test_requires_explicit_scope_and_dual_parent_support(self):
        candidate={(2,2)}
        self.assertEqual(self.run_rule(candidate),self.old|candidate)
        self.assertEqual(self.run_rule(candidate,scope=set()),self.old)
        self.assertEqual(self.run_rule(candidate,both=set()),self.old)
        self.assertEqual(add_consensus(self.old,candidate,candidate,self.anchors,self.ap,self.bp),self.old)

    def test_global_confirmation_and_local_ablation(self):
        self.assertEqual(self.run_rule({(2,2)},set()),self.old)
        self.assertEqual(self.run_rule({(2,2)},set(),strict=False),self.old|{(2,2)})

    def test_conflicts_abstain_without_removing_prior(self):
        self.assertEqual(self.run_rule({(2,2),(2,3),(4,4)}),self.old|{(4,4)})
        self.assertEqual(self.run_rule({(2,2),(3,2),(4,4)}),self.old|{(4,4)})
        self.assertEqual(self.run_rule({(0,0),(1,1)}),self.old|{(1,1)})
        self.assertEqual(self.run_rule({(6,6)}),self.old)

    def test_no_bootstrapping_and_crossing(self):
        self.assertEqual(self.run_rule({(1,1),(2,2)},anchors={('a','b'):{(0,0),(1,1)}}),self.old)
        self.assertEqual(self.run_rule({(1,4)},anchors={('a','b'):{(0,0),(5,5),(2,2)}}),self.old|{(1,4)})
        old={(1,1),(4,4)}
        self.assertEqual(add_consensus(old,{(2,0)},{(2,0)},{('a','b'):old},
            self.ap,self.bp,self.pair,self.pair),old)


class TransferPreparationTest(unittest.TestCase):
    def test_lossless_source_punctuation(self):
        text='one two three four five. one two three four five six، short.'
        result=split_punctuation(text)
        self.assertEqual(len(result),2)
        self.assertEqual(' '.join(result),text)
        self.assertEqual(split_punctuation('one two.'),['one two.'])

    def test_numbered_sequence_must_be_contiguous(self):
        ps=list(ET.fromstring('<r><p n="1">first</p><p n="2">second</p></r>'))
        self.assertEqual(numbered_records(ps,1,2),([('first',['1']),('second',['2'])],[0,1]))
        with self.assertRaises(ValueError):numbered_records(ps[::-1],1,2)
        with self.assertRaises(ValueError):numbered_records([ps[0],ET.Element('p'),ps[1]],1,2)

    def test_cross_paragraph_span_and_explicit_closure(self):
        p=list(ET.fromstring('<r xmlns="urn:tei"><p>open <milestone unit="par" n="1"/>one</p>'
            '<p>continues <milestone unit="par" n="2"/>two <milestone unit="par" n="3"/>open</p></r>'))
        self.assertEqual(atoms(p,'par'),[('1','one continues'),('2','two')])
        with self.assertRaises(ValueError):marker_paragraph(p[0],'par')
        q=ET.fromstring('<p xmlns="urn:tei"><milestone unit="par" n="1"/>one</p>')
        self.assertEqual(marker_paragraph(q,'par'),('one',['1']))


if __name__=='__main__':unittest.main()
