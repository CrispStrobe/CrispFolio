"""Non-model regression tests; large model and public text remain local."""
import unittest
from collections import Counter
import hashlib
import json
from pathlib import Path
import numpy as np

from benchmark_complementary_coverage import (exclusive_counts, features,
    normalized, propose, regions, evaluate, safe)


POLICY = dict(regionFloor=.65, regionGap=0, pooledGap=0,
              lexicalMinimum=1, requireAnchorLexical=False)


def unit(v, rs, terms, region_terms):
    return dict(vector=np.array(v), regions=np.asarray(rs),
                terms=set(terms), regionTerms=[set(s) for s in region_terms])


class ComplementaryCoverage(unittest.TestCase):
    def roster(self):
        basis=np.eye(4)
        a=[unit(v,[v],[t],[[t]]) for v,t in zip(basis,'abcd')]
        b=[unit(normalized([.8,.6,.4,0]),basis[:3],'xyz',['x','y','z']),
           unit(basis[3],basis[3:],'w',['w'])]
        return a,b,list(zip('abcd','xyzw'))

    def test_partition_coverage_and_no_overlap(self):
        words=['w'+str(i) for i in range(37)]
        out=regions(' '.join(words))
        self.assertEqual(' '.join(out).split(),words)
        self.assertTrue(all(1<=len(x.split())<=16 for x in out))
        self.assertEqual(regions('one word'),['one word'])
        with self.assertRaises(ValueError):
            regions(' ')

    def test_wide_block_and_independent_lexical_recovery(self):
        a,b,pairs=self.roster()
        base,groups=features(a,b,pairs)
        self.assertEqual(base,{(0,0),(3,1)})
        self.assertEqual(propose(base,groups,POLICY),{(0,0),(1,0),(2,0),(3,1)})
        base,groups=features(a,b,[])
        self.assertEqual(propose(base,groups,POLICY),base)

    def test_shared_or_wrong_region_terms_not_counted(self):
        # The same parent stem cannot be credited to two siblings. Distinct
        # lexical associations outside the selected region count for neither.
        self.assertEqual(exclusive_counts([{'a'},{'b'}],[{'x'},{'y'}],
                         [0,1],[('a','x'),('b','x'),('b','y')]),[0,1])
        self.assertEqual(exclusive_counts([{'a'},{'b'}],[{'x'},{'y'}],
                         [0,1],[('a','y'),('b','x')]),[0,0])
        self.assertEqual(exclusive_counts([{'a'},{'b'}],[{'x','u'},{'y'}],
                         [0,1],[('a','x'),('a','u'),('b','y')]),[1,1])

    def test_permutation_and_tied_regions(self):
        a,b,pairs=self.roster()
        base,groups=features(a,b,pairs)
        out=propose(base,groups,POLICY)
        ix,iy=[2,3,1,0],[1,0]
        base2,groups2=features([a[i] for i in ix],[b[j] for j in iy],pairs)
        self.assertEqual({(ix[i],iy[j]) for i,j in propose(base2,groups2,POLICY)},out)
        # Duplicate the anchor window: no unique regional evidence.
        b[0]['regions']=np.vstack([b[0]['regions'],b[0]['regions'][0]])
        b[0]['regionTerms'].append({'x'})
        p,g=features(a,b,pairs)
        self.assertEqual(propose(p,g,POLICY),p)

    def test_conflict_rejects_whole_blocks_and_preserves_base(self):
        base={(0,0),(2,2)}
        good=dict(regionFloor=.99,regionGap=.1,pooledGap=.1,
                  lexicalMinimum=2,anchorLexical=2)
        groups=[dict(good,edges=frozenset({(0,0),(1,0)})),
                dict(good,edges=frozenset({(2,2),(1,2)}))]
        self.assertEqual(propose(base,groups,POLICY),base)
        self.assertEqual(propose(base,groups[:1],POLICY),base|{(1,0)})

    def test_exact_false_positive_audit(self):
        a=[('a',frozenset({1}),'a'),('b',frozenset({2}),'b')]
        b=[('x',frozenset({1}),'x'),('y',frozenset({2}),'y')]
        good=dict(regionFloor=.99,regionGap=.1,pooledGap=.1,
                  lexicalMinimum=1,anchorLexical=1,edges=frozenset({(0,0),(1,0)}))
        r=evaluate([('case',a,b,{(0,0),(1,1)},{(0,0)},[good])],POLICY)
        self.assertFalse(safe(r['totals']))
        self.assertEqual(r['cases']['case']['addedWrong'],[['b','x']])

    def test_frozen_receipts_exact_edge_gate(self):
        root=Path(__file__).resolve().parents[1]
        docs=root/'docs/benchmarks'
        devraw=(docs/'complementary-coverage-development.json').read_bytes()
        dev=json.loads(devraw)
        transfer=json.loads((docs/'complementary-coverage-transfer.json').read_bytes())
        self.assertEqual(dev['identity']['scorerSha256'],hashlib.sha256(
            (root/'tool/benchmark_complementary_coverage.py').read_bytes()).hexdigest())
        self.assertTrue(transfer['absoluteGate'])
        self.assertFalse(transfer['readerPromotion'])
        self.assertEqual(transfer['genuineNaturalGain'],0)
        self.assertEqual(dev['selected'],POLICY)
        numeric=('gold','baselineCorrect','baselineWrong','correct','wrong',
                 'gainedCorrect','newWrong','lostCorrect')
        for stage,receipt in transfer['stages'].items():
            self.assertEqual(receipt['identity'],dev['identity'],stage)
            self.assertEqual(receipt['selected'],dev['selected'],stage)
            self.assertEqual(receipt['frozenSha256'],hashlib.sha256(devraw).hexdigest(),stage)
            for view in ('result','sameModelDiagnostic'):
                totals=Counter()
                for case,row in receipt[view]['cases'].items():
                    totals.update({k:row[k] for k in numeric})
                    self.assertEqual(row['gainedCorrect'],len(row['addedCorrect']),case)
                    self.assertEqual(row['newWrong'],len(row['addedWrong']),case)
                    self.assertEqual(row['correct'],row['baselineCorrect']+row['gainedCorrect']-row['lostCorrect'])
                    self.assertEqual(row['wrong'],row['baselineWrong']+row['newWrong'])
                self.assertEqual(dict(totals),receipt[view]['totals'],stage)
            self.assertTrue(safe(receipt['result']['totals']),stage)
        self.assertEqual(transfer['stages']['holdout']['result']['totals']['gainedCorrect'],3)
        self.assertEqual(len(transfer['priorCitedRuleComparison']['holdout']['overlappingCorrect']),3)
        self.assertEqual(transfer['priorCitedRuleComparison']['holdout']['additionalCorrect'],[])
        self.assertEqual(transfer['stages']['aphorisms']['audit']['adapterSha256'],hashlib.sha256(
            (root/'tool/benchmark_complementary_aphorisms.py').read_bytes()).hexdigest())
        for stage in ('holdout','natural','confirmation'):
            self.assertGreater(transfer['stages'][stage]['sameModelDiagnostic']['totals']['newWrong'],0)


if __name__=='__main__':
    unittest.main()
