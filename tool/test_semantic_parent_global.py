import unittest
from collections import Counter
import numpy as np
from semantic_parent_global import parent_policy, edge_evidence, veto, recover, scope_reject
from benchmark_parent_scope import complete_ordered, project
from benchmark_parent_runtime import changes


class ParentGlobalTest(unittest.TestCase):
    def test_opaque_keys_and_model_rules(self):
        yes=dict(raw=.8,unitNull=.01,windowNull=.01,centeredWindowNull=.1,
                 unitCoverage=.4,windowCoverage=.2,centeredWindowCoverage=.2)
        no=dict(yes,unitNull=1.,windowNull=1.,centeredWindowNull=1.)
        s={('x','a'):yes,('x','b'):no}
        b={('x','a'):no,('x','b'):yes}
        self.assertEqual(parent_policy(s,b,'small'),{('x','a')})
        self.assertEqual(parent_policy(s,b,'base'),{('x','b')})
        self.assertEqual(parent_policy(s,b,'both'),set())
        self.assertEqual(parent_policy(s,b,'either'),set(s))

    def test_scope_abstains_by_default_and_for_partial_pairs(self):
        edges={(0,0),(0,1),(1,1)}
        ap=['p','q'];bp=['r','s']
        self.assertEqual(scope_reject(edges,set(),ap,bp),edges)
        self.assertEqual(scope_reject(edges,{('p','r')},ap,bp,{('p','r'),('p','s')}),{(0,0),(1,1)})
        for tag in ('drop-source-0','swap-target-first','partial-prefix','partial-suffix'):
            self.assertFalse(complete_ordered('panel/forward/'+tag))
        for tag in ('intact','mixed','absent-q','all-absent'):
            self.assertTrue(complete_ordered('panel/forward/'+tag))

    def test_scope_receipt_preserves_exact_partial_baseline(self):
        record=dict(correct=4,wrong=3,unknown=1,gold=10,multiGold=1,multiCorrect=0,
                    addedCorrect=[(1,1)],newWrong=[(0,0)],newUnknown=[],lostCorrect=[],
                    removedWrong=[(2,2)],removedUnknown=[])
        stage=dict(cases={'p/forward/partial-prefix':dict(pair='x-y',
                    methods={'overlap':{'skip':record}})})
        out=project(stage)['summary']['x-y']['either-scope-overlap']
        self.assertEqual(out['overlap']['wrong'],3)
        self.assertEqual(out['overlap']['newWrong'],0)
        self.assertEqual(out['skip']['newWrong'],1)
        self.assertEqual(out['overlap']['eligibleCases'],0)

    def test_runtime_changes_include_unknown_and_removals(self):
        record=dict(addedCorrect=[(0,0)],newWrong=[(1,1)],newUnknown=[(2,2)],
                    lostCorrect=[(3,3)],removedWrong=[(4,4)],removedUnknown=[(5,5)])
        self.assertEqual(changes(record),({(0,0),(1,1),(2,2)},{(3,3),(4,4),(5,5)}))

    def test_veto_requires_dual_disagreement_and_same_rival(self):
        f=dict(inSmall=False,inBase=False,pSmall=.001,pBase=.01,rival=.95,
               maxVotes=0,maxWins=0)
        edges={(0,0),(1,1),(2,2),(3,3),(4,4)}
        fs={(0,0):f,(1,1):dict(f,inBase=True),(2,2):dict(f,rival=.4),
            (3,3):dict(f,maxVotes=2)}
        self.assertEqual(veto(edges,fs,(.02,.9,1,1)),edges-{(0,0)})
        self.assertEqual(veto(edges,fs,None),edges)

    def test_local_recovery_disjoint_claims_and_fixed_anchors(self):
        f=dict(inSmall=True,inBase=True,pSmall=.99,pBase=.99,marginSmall=3.,
               marginBase=3.,raw=.9,minWins=2,minVotes=1,stable=4,
               bracket=True,crossing=False)
        old={(0,0),(5,5)}
        fs={(1,1):f,(1,2):f,(3,3):f,(4,4):dict(f,bracket=False)}
        self.assertEqual(recover(old,fs,(.95,2,.8,2,1)),old|{(3,3)})
        self.assertEqual(recover(old,fs,None),old)

    def test_rival_and_bracket_from_local_paths(self):
        s={(0,0),(1,1),(3,3),(4,4),(2,1)}
        b=set(s);p=np.zeros((5,5))
        for e in s:p[e]=.99
        path=(s,p,{e:3. for e in s})
        views=[[(p,Counter({e:1 for e in s}))] for _ in range(2)]
        anchors={(0,0),(1,1),(3,3),(4,4)}
        f=edge_evidence((2,2),(path,path),views,[p,p],anchors)
        self.assertAlmostEqual(f['rival'],.99)
        self.assertEqual(f['stable'],4)
        self.assertTrue(f['bracket'])
        self.assertFalse(f['inSmall'])


if __name__=='__main__':unittest.main()
