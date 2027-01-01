"""Offline tests of local/global monotone span paths and atomic admission."""
import unittest
from unittest.mock import patch
from pathlib import Path
from hashlib import sha256
import json
import numpy as np
from benchmark_ces_path_consensus import SHAPES, GAP, dp, bridge_margin, path_pair, admit, evaluate, audit_overlap, whole_records, HUMAN_WORKS, HUMAN_QUAL_WORKS, LEX_WORKS, GRID, REFINE_GRID


def rewards(n,m,value=-.5):
    return {(a,b):np.full((max(0,n-a+1),max(0,m-b+1)),value) for a,b in SHAPES}


def naive(r,local):
    n,m=r[1,1].shape;z=np.full((n+1,m+1),-np.inf);z[0,0]=0
    for i in range(n+1):
        for j in range(m+1):
            v=[z[i,j],0. if local else -np.inf]
            if i:v.append(z[i-1,j]-GAP)
            if j:v.append(z[i,j-1]-GAP)
            for a,b in SHAPES:
                if i>=a and j>=b:v.append(z[i-a,j-b]+r[a,b][i-a,j-b])
            z[i,j]=max(v)
    return z.max() if local else z[-1,-1]


class PathConsensusTest(unittest.TestCase):
    def test_prefix_recurrence_against_naive(self):
        rng=np.random.default_rng(42)
        for n,m in ((1,1),(3,5),(5,3),(8,8)):
            for _ in range(8):
                r={s:rng.uniform(-.3,.3,size=x.shape) for s,x in rewards(n,m).items()}
                for local in (True,False):self.assertAlmostEqual(dp(r,local),naive(r,local),places=10);self.assertAlmostEqual(dp(r,local,trace=True)[0],naive(r,local),places=10)

    def test_local_split_and_counterfactual(self):
        r=rewards(5,6);r[1,1][1,1]=.4;r[1,2][2,2]=.4;r[1,1][3,4]=.4
        score,path=dp(r,trace=True);self.assertAlmostEqual(score,1.2);self.assertEqual(path,[(1,1,1,1),(2,2,1,2),(3,4,1,1)])
        self.assertGreater(bridge_margin(r,path[1],path[0],path[2]),.4)
        r[1,1][2,2]=.4+GAP # gap consumes second target, equally good alternative
        self.assertAlmostEqual(bridge_margin(r,path[1],path[0],path[2]),0.)

    def test_withheld_unit_masks_split_as_well_as_single(self):
        x=rewards(6,7,-.5)
        for k in (0,1):x[1,1][k,k]=.99
        x[1,2][2,2]=.99
        for k in (3,4,5):x[1,1][k,k+1]=.99
        _,before=path_pair([x,x,x]);self.assertTrue(any(f['span']==(2,2,1,2) for f in before))
        _,after=path_pair([x,x,x],(3,));self.assertFalse(any(f['span'][1]<=3<f['span'][1]+f['span'][3] for f in after))

    def test_absolute_provenance_detects_overlapping_decoy(self):
        docs=[list(map(str,range(200))),list(map(str,range(200)))];groups=[((i,),(i,)) for i in range(200)]
        # Old starts are 14 and 43; local index 40 and 11 are the same
        # absolute sentence 54. An unrelated local 12 is genuinely wrong.
        w=HUMAN_WORKS[0];a=f'{w}:position-1-of-5';b=f'{w}:position-3-of-5'
        failed={'report':{'totals':{'newWrong':2,'newUnknown':1},'changedEdges':[(a,0,0,'cross_absent',40,b,11,'wrong'),(a,0,0,'cross_absent',40,b,12,'wrong')]}}
        with patch('benchmark_ces_path_consensus.read_work',return_value=(docs,groups,{})):
            audit=audit_overlap(None,failed)
        self.assertEqual((audit['originalCompatible'],audit['originalIncompatible'],audit['unknownUnchanged']),(1,1,1))
        self.assertEqual(audit['excerptOverlap'][w]['overlap'],[99,99])

    def test_whole_cut_controls_and_training_separation(self):
        docs=[list(map(str,range(48))),list(map(str,range(48)))];groups=[((i,),(i,)) for i in range(48)]
        with patch('benchmark_ces_path_consensus.read_work',return_value=(docs,groups,{})):
            records,p,extra,pins=whole_records(None,HUMAN_WORKS)
        self.assertEqual(set(records),set(HUMAN_WORKS));self.assertTrue(extra)
        self.assertTrue(all(v!=w for w,g,d,n,L in extra for v,h,k in L))
        self.assertFalse(set(HUMAN_WORKS)&set(HUMAN_QUAL_WORKS));self.assertFalse(set(LEX_WORKS)&set(HUMAN_WORKS+HUMAN_QUAL_WORKS))

    def test_frozen_whole_receipts_and_independent_lanes(self):
        root=Path(__file__).resolve().parents[1]/'docs'/'benchmarks'
        def read(name):
            raw=(root/f'ces-path-consensus-{name}.json').read_bytes();self.assertLess(len(raw),512*1024);return json.loads(raw),sha256(raw).hexdigest()
        first,fs=read('first');overlap,os=read('overlap-lexical');dev,ds=read('whole-development');qual,qs=read('whole-qualification');cf,cs=read('conservative-freeze');cq,_=read('conservative-qualification');hd,_=read('historical-development');hq,_=read('historical-qualification')
        self.assertIsNone(first['selected']);self.assertIsNone(overlap['selected']);self.assertEqual((len(first['grid']),len(overlap['grid']),len(dev['grid'])),(len(GRID),len(REFINE_GRID),len(GRID)+len(REFINE_GRID)))
        self.assertEqual((dev['firstPathSha256'],dev['overlapLexicalSha256']),(fs,os));self.assertEqual((dev['overlapAudit']['wrongLabels'],dev['overlapAudit']['originalCompatible'],dev['overlapAudit']['originalIncompatible'],dev['overlapAudit']['unknownUnchanged']),(177,177,0,4))
        self.assertEqual(qual['frozenSha256'],ds);self.assertEqual(qual['selected'],dev['selected']);self.assertEqual(cq['report'],qual['report']);self.assertEqual(cq['frozenSha256'],ds);self.assertEqual(cq['conservativeFrozenSha256'],cs);self.assertEqual(cf['parentSha256'],ds);self.assertEqual(cf['selected'],cq['conservativePolicy']);self.assertIn(cf['developmentRow'],dev['grid'])
        self.assertFalse(set(dev['sourcePins'])&set(qual['sourcePins']));self.assertFalse(set(dev['lexicalTraining']['sourcePins'])&(set(dev['sourcePins'])|set(qual['sourcePins'])))
        self.assertEqual((dev['report']['totals']['addCorrect'],dev['report']['totals']['newWrong'],qual['report']['totals']['addCorrect'],qual['report']['totals']['newWrong']),(319,0,428,2));self.assertFalse(qual['report']['totals']['safe'])
        self.assertEqual((hd['report']['totals']['addCorrect'],hd['report']['totals']['newWrong'],hq['report']['totals']['addCorrect'],hq['report']['totals']['newWrong']),(426,5,618,7));self.assertFalse(hq['report']['totals']['safe'])
        r=cq['conservativeReport'];self.assertEqual((r['totals']['addCorrect'],r['totals']['uniqueCorrect'],r['totals']['newWrong'],r['totals']['newUnknown'],r['totals']['lostCorrect'],r['totals']['addMultiSpans']),(131,41,0,0,0,0));self.assertTrue(r['totals']['safe'])
        self.assertEqual([x['addCorrect'] for x in r['perWork'].values()],[21,51,59]);self.assertEqual([r['perScenario'][n]['addCorrect'] for n in ('far','cross_absent')],[0,0])
        for receipt,report in ((dev,dev['report']),(qual,qual['report']),(cq,r)):
            self.assertFalse(receipt['readerPromotion']);t=report['totals'];prior=receipt['priorTotals']
            for k in ('Correct','Wrong','Unknown'):
                self.assertEqual(t['baseline'+k],prior['baseline'+k]+prior['add'+k]);self.assertEqual(t['add'+k],sum(e[-1]==k.lower() for e in report['changedEdges']));self.assertEqual(t['add'+k],sum(x['add'+k] for x in report['perWork'].values()))
            self.assertEqual(len(report['changedEdges']),len({tuple(e) for e in report['changedEdges']}))
            self.assertEqual(t['addSpans'],len(report['changedSpans']));self.assertEqual(t['addMultiSpans'],sum(tuple(s[6:8])!=(1,1) for s in report['changedSpans']))

    def test_atomic_split_and_wrong_gate(self):
        p=(.15,.60,.80,.30,.02,8,4,4,True)
        f=dict(span=(6,8,1,2),edges=[(6,'work',8,'correct'),(6,'work',9,'wrong')],raw=.9,e5=.9,mini=.8,pathMargin=.1,flankGap=1,minTokens=9,interior=8,coverage=.5)
        self.assertEqual(admit([f],p),[f]);self.assertEqual(admit([f],(*p[:-1],False)),[])
        conflict=dict(f,span=(7,9,1,1),edges=[(7,'work',9,'correct')]);self.assertEqual(admit([f,conflict],p),[])
        c=dict(w='work',g=0,d=0,name='shift',base={(1,'work',2):'wrong',(2,'work',3):'correct'},offers=[f],fullGold=20,poolGold=0,expandedGold=20)
        t=evaluate([c],p);self.assertEqual((t['baselineWrong'],t['baselineCorrect'],t['addCorrect'],t['newWrong'],t['addMultiSpans'],t['lostCorrect']),(1,1,1,1,1,0));self.assertFalse(t['safe'])
        c['offers']=[dict(f,edges=[(6,'work',8,'correct'),(6,'work',9,'unknown')])];self.assertFalse(evaluate([c],p)['safe'])


if __name__=='__main__':unittest.main()
