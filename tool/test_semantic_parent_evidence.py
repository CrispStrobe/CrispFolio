import unittest
import numpy as np

from semantic_parent_evidence import (accept_dual_windows, accept_parents, lis, order_evidence,
                                      pair_features, reject_edges)
from benchmark_e5_parent_challenge import extension, safe
from benchmark_e5_parent_dual import intersection, measure
from prepare_e5_parent_challenge import matched, sections, paragraph_record
import xml.etree.ElementTree as ET


class ParentEvidenceTest(unittest.TestCase):
    def test_strict_order_and_permutation_null(self):
        self.assertEqual(lis([1,1,2,0,3]),3)
        cov,lift,p,n=order_evidence({(i,i) for i in range(5)},5,5)
        self.assertEqual((cov,n),(1,5));self.assertAlmostEqual(p,1/120)
        self.assertGreater(lift,0)
        rev=order_evidence({(i,4-i) for i in range(5)},5,5)
        self.assertEqual(rev[2],1)
        with self.assertRaises(ValueError):order_evidence({(0,0),(0,1)},5,5)

    def test_parent_rejection_not_rematching(self):
        good=dict(raw=.84,unitNull=.002,windowNull=.002,centeredWindowNull=.002,
                  unitCoverage=.4,windowCoverage=.4,centeredWindowCoverage=.5)
        bad=dict(good,unitNull=.9,windowNull=.7,centeredWindowNull=.5)
        features={('x','q'):good,('x','z'):bad}
        p=(0.,.1,.05,1.)
        self.assertEqual(accept_parents(features,p),{('x','q')})
        base={(0,0),(0,1),(1,1)}
        self.assertEqual(reject_edges(base,{('x','q')},['x','x'],['q','z']),{(0,0)})
        self.assertEqual(accept_parents({('x','z'):bad},p),set())

    def test_context_competition_and_names(self):
        f=dict(raw=.84,unitNull=.01,windowNull=.01,centeredWindowNull=.01,
               unitCoverage=.5,windowCoverage=.5,centeredWindowCoverage=.5)
        g=dict(f,raw=.80)
        self.assertEqual(accept_parents({(1,2):f,(1,1):g},(0,.1,.05,.02)),{(1,2)})

    def test_dual_window_veto_requires_both_views_and_prior(self):
        f=dict(windowNull=.05,centeredWindowNull=.04,
               windowCoverage=.1,centeredWindowCoverage=.2)
        features={(1,1):f,(1,2):dict(f,centeredWindowNull=.06),
                  (1,3):dict(f,windowCoverage=.09),(2,2):f}
        prior={(1,1),(1,2),(1,3)}
        self.assertEqual(accept_dual_windows(features,prior),{(1,1)})
        self.assertEqual(accept_dual_windows(features,set()),set())

    def test_intersection_matches_direct_reject_only(self):
        gold={(0,0),(0,1),(1,2)}; unknown={(2,2)}
        baseline={(0,0),(1,2),(3,3),(2,2)}
        union_filtered={(0,1),(0,0),(3,2)}
        direct=measure(union_filtered&baseline,baseline,gold,unknown)
        audit=measure(union_filtered,baseline,gold,unknown)
        self.assertEqual(intersection(audit,gold),direct)

    def test_synthetic_ordered_parent(self):
        rng=np.random.default_rng(42);x=rng.normal(size=(8,32));x/=np.linalg.norm(x,axis=1,keepdims=True)
        def side(z):return [(frozenset({i}),v[None,:]) for i,v in enumerate(z)]
        f=pair_features(side(x),side(x));g=pair_features(side(x),side(x[::-1]))
        self.assertLess(f['unitNull'],g['unitNull'])
        self.assertGreater(f['unitCoverage'],g['unitCoverage'])

    def test_claim_conflicts_and_no_bootstrap(self):
        evidence=dict(raw=.9,wins=3,votes=3,reciprocal=2,kind='extension',
                      unoccupied=True,supported=True,crossing=False)
        r=dict(ap=[1]*3,bp=[2]*3,candidates={(0,0):evidence,(1,0):evidence,(2,2):evidence})
        self.assertEqual(extension(r,{(1,1)},{(1,2)},(.8,2,2,False,True)),{(1,1),(2,2)})
        self.assertEqual(extension(r,set(),set(),(.8,2,2,False,True)),set())

    def test_exact_safety(self):
        rows=[dict(gold={(0,0)},unknown={(1,1)},methods={'union':{(0,0),(2,2)}})]
        self.assertTrue(safe(rows,[{(0,0)}],'union'))
        self.assertFalse(safe(rows,[{(0,0),(2,1)}],'union'))
        self.assertFalse(safe(rows,[{(0,0),(1,1)}],'union'))
        self.assertFalse(safe(rows,[set()],'union'))

    def test_natural_markers_not_artificial(self):
        p=ET.fromstring('<p xmlns="urn:t"><lb/><milestone unit="section" n="1"/>alpha beta<lb/>gamma<milestone unit="section" n="2"/>delta epsilon</p>')
        # TEI line breaks have no literal whitespace if source omits it;
        # preserve the repository reading_text convention, not new text.
        self.assertEqual([k for k,t in sections(p)],['1','2'])
        a=[(t,[k]) for k,t in sections(p)];b=[paragraph_record(p)]
        self.assertEqual(matched(a,b)[0],{(0,0),(1,0)})
        self.assertRaises(ValueError,matched,a,[('some text',['3'])])


if __name__=='__main__':unittest.main()
