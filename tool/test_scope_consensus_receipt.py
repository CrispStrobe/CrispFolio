"""Small offline regression check: exact archived edges, no model downloads."""
from collections import Counter
import gzip
import json
from pathlib import Path
import unittest

ROOT=Path(__file__).resolve().parents[1]/'docs'/'benchmarks'

def load(name):
    with gzip.open(ROOT/name,'rt') as f:return json.load(f)


class ScopeConsensusReceiptTest(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.stages=load('scope-consensus.json.gz')['stages']

    def test_exact_replay_and_zero_regressions(self):
        old=load('parent-global-scope.json.gz')['qualification']
        replay={'holdout':('holdout-dart',160),'confirmation':('confirmation-dart',108),
                'residual':('residual',108),'residual-partial':('residual-partial',24)}
        totals=Counter()
        for stage,(original,n) in replay.items():
            cases=self.stages[stage]['cases'];previous=old[original]['cases']
            self.assertEqual(len(cases),n)
            self.assertEqual(cases.keys(),previous.keys())
            for key,case in cases.items():
                self.assertEqual(case['methods']['scopeHybrid']['skip'],
                    previous[key]['methods']['either-scope-hybrid']['skip'],key)
                d=case['methods']['scopeHybridConsensus']['skip']
                totals.update({k:len(v) if isinstance(v,list) else v for k,v in d.items()})
        self.assertEqual([totals[k] for k in ('addedCorrect','removedWrong','newWrong','newUnknown','lostCorrect')],
                         [439,956,0,0,0])

    def test_fresh_guard_and_declared_scope(self):
        for stage,n,added,removed in [('fresh-dart',110,36,143),('partial-dart',20,2,0),
                                     ('fresh-native',110,35,143),('partial-native',20,0,0)]:
            data=self.stages[stage];self.assertEqual(len(data['cases']),n)
            for model in data['audit'].values():
                self.assertEqual(model['truncated'],0)
                self.assertEqual(model.get('count',model['vectors']),271)
            totals=data['summary']['ar-la']['scopeHybridConsensus']['skip']
            self.assertEqual((totals['addedCorrect'],totals['removedWrong']),(added,removed))
        for stage,data in self.stages.items():
            for key,case in data['cases'].items():
                if not case['eligible']:
                    self.assertFalse(case['parents'],key)
                    self.assertFalse(case['localClaims'],key)
                    for k,v in case['methods']['scopeHybrid']['hybrid'].items():
                        if isinstance(v,list):self.assertFalse(v,key)
                for baseline in ('skip','hybrid','scopeHybrid'):
                    d=case['methods']['scopeHybridConsensus'][baseline]
                    for k in ('newWrong','newUnknown','lostCorrect'):
                        self.assertFalse(d[k],(stage,key,baseline,k))


if __name__=='__main__':unittest.main()
