import unittest
import json
from pathlib import Path
from hashlib import sha256
import numpy as np

from benchmark_mac_span_consensus import (
    MAC_DEV, MAC_QUAL, PINS, MAC_FURTHER, FURTHER_PINS, FALLBACK, GRID, SINGLE_FALLBACK, SINGLE_GRID, accepted, blob_id,
    extra_features, parse_intertext, qualify_cases, score, verify_union,
)
from benchmark_semantic_window_expansion import record


def offer(i=0,j=0,truth='correct',exact=True):
    return dict(span=(i,j,1,2), edges=[(i,'w',j,truth),(i,'w',j+1,truth)],
                coverage=.9,raw=.9,e5=.95,mini=.75,pathMargin=.2,flankGap=1,
                minMemberChars=12,partRaw=.8,partE5=.9,partMini=.6,gain=.1,
                reciprocalLead=.1,exactGroup=exact,minTokens=1,interior=9)


def case(*offers,d=0):
    return dict(w='w',g=0,d=d,name='projected',base={},offers=list(offers))


class MacSpanTests(unittest.TestCase):
    def test_disjoint_translators_and_fallback(self):
        self.assertFalse(set(MAC_DEV)&set(MAC_QUAL))
        self.assertEqual(set(MAC_DEV+MAC_QUAL),set(PINS))
        self.assertIn(FALLBACK,GRID)
        self.assertIn(SINGLE_FALLBACK,SINGLE_GRID)
        self.assertEqual(set(MAC_FURTHER),set(FURTHER_PINS))

    def test_intertext_ids_and_null(self):
        zh=b'<text><p><s id="3:7">a</s><s id="4:1">b</s></p></text>'
        en=b'<text><p><s id="1:9">c</s><s id="2:3">d</s><s id="2:4">e</s></p></text>'
        gold=b'<linkGrp fromDoc="z" toDoc="e"><link status="man" xtargets="1:9 2:3;3:7"/><link status="man" xtargets=";4:1"/><link status="man" xtargets="2:4;"/></linkGrp>'
        docs,groups=parse_intertext(zh,en,gold,('z','e'))
        self.assertEqual(groups,[((0,),(0,1)),((1,),()),((),(2,))])
        r=record(docs,groups,{})
        self.assertEqual(r['null'],[{1},{2}])
        with self.assertRaises((ValueError,RuntimeError,AssertionError)):
            parse_intertext(zh,en,gold.replace(b'status="man"',b'status="auto"',1),('z','e'))
        self.assertEqual(blob_id(b''),'e69de29bb2d1d6434b8b29ae775ad8c2e48c5391')

    def test_component_and_rival_support(self):
        mats=[]
        for _ in range(3):
            m={(1,1):np.array([[.4,.7,.1],[.2,.1,.2]]),
               (1,2):np.array([[.9,.7],[.3,.4]])}
            mats.append(m)
        f=extra_features(mats,(0,0,1,2),())
        self.assertAlmostEqual(f['partRaw'],.4)
        self.assertAlmostEqual(f['gain'],.2)
        self.assertAlmostEqual(f['reciprocalLead'],.2)
        masked=extra_features(mats,(0,0,1,2),(2,))
        self.assertAlmostEqual(masked['reciprocalLead'],.6)
        self.assertAlmostEqual(extra_features(mats,(0,0,1,1),())['reciprocalLead'],-.3)

    def test_complete_group_only_and_zero_error_gate(self):
        nice=offer()
        self.assertEqual(accepted([nice],FALLBACK),[nice])
        weak=dict(nice,partRaw=.1)
        self.assertFalse(accepted([weak],FALLBACK))
        t=score([case(nice),case(nice)],FALLBACK)
        self.assertEqual((t['correct'],t['distinctExactGroups'],t['exactGroups']),(4,1,2))
        self.assertTrue(t['safe'])
        self.assertFalse(score([case(offer(exact=False))],FALLBACK)['safe'])
        self.assertFalse(score([case(offer(truth='unknown',exact=False))],FALLBACK)['safe'])
        self.assertFalse(score([case(offer(truth='wrong',exact=False))],FALLBACK)['safe'])
        self.assertFalse(accepted([nice,offer(i=1,j=1)],FALLBACK))

    def test_existing_endpoint_reserved_and_incomplete_group(self):
        r=record([['x'],['y','z','q']],[((0,),(0,1,2))],{})
        c=case(offer())
        result=qualify_cases([c],{'w':r})[0]
        self.assertFalse(result['offers'][0]['exactGroup'])
        c['base']={(0,'w',2):'correct'}
        self.assertEqual(qualify_cases([c],{'w':r})[0]['offers'],[])


    def test_joint_actual_endpoint_collision(self):
        split=case(offer())
        single_offer=dict(offer(2,2),span=(2,2,1,1),edges=[(2,'w',2,'correct')],contextAgreement=True,minMemberChars=20)
        result=verify_union([split],[case(single_offer)],FALLBACK,SINGLE_FALLBACK)
        self.assertEqual((result['correct'],result['distinctExactGroups']),(3,2))
        self.assertTrue(result['safe'] and result['noCrossLaneCollisions'])
        conflicting=dict(single_offer,span=(0,2,1,1),edges=[(0,'w',2,'correct')])
        with self.assertRaises(ValueError):
            verify_union([split],[case(conflicting)],FALLBACK,SINGLE_FALLBACK)

    def test_frozen_receipts(self):
        directory=Path(__file__).resolve().parents[1]/'docs/benchmarks'
        def load(name):
            raw=(directory/f'mac-{name}.json').read_bytes()
            return json.loads(raw),sha256(raw).hexdigest()
        split,sh=load('span-development');single,si=load('single-development')
        self.assertEqual(split['grid']['rows'],len(GRID))
        self.assertEqual(single['grid']['rows'],len(SINGLE_GRID))
        self.assertEqual((split['report']['correct'],single['report']['correct']),(30,82))
        self.assertTrue(split['report']['safe'] and single['report']['safe'])
        q,_=load('joint-qualification')
        self.assertEqual((q['frozenSha256'],q['singleFrozenSha256']),(sh,si))
        self.assertEqual(q['selected'],split['selected'])
        self.assertEqual(q['singlePolicy'],single['selected'])
        self.assertEqual(q['prior']['baselineCorrect'],287)
        self.assertEqual(q['prior']['baselineWrong'],135)
        j=q['jointReport']
        self.assertEqual((j['correct'],j['distinctExactGroups'],j['exactGroups']),(142,33,116))
        self.assertTrue(j['safe'] and j['noCrossLaneCollisions'])
        self.assertEqual((j['newWrong'],j['newUnknown'],j['incomplete'],j['lostCorrect']),(0,0,0,0))
        self.assertEqual([x['correct'] for x in j['perWork'].values()],[21,28,93])
        self.assertEqual(j['perScenario']['far']['groups'],0)
        self.assertEqual(j['perScenario']['cross_absent']['groups'],0)
        ces,_=load('joint-ces-qualification-replay')
        self.assertEqual((ces['frozenSha256'],ces['singleFrozenSha256']),(sh,si))
        self.assertFalse(ces['jointReport']['safe'])
        self.assertEqual((ces['jointReport']['wrong'],ces['jointReport']['incomplete']),(2,14))
        self.assertTrue(ces['jointFallbackReport']['safe'])
        self.assertEqual(ces['jointFallbackReport']['correct'],17)
        further,_=load('joint-further-qualification')
        self.assertEqual((further['frozenSha256'],further['singleFrozenSha256']),(sh,si))
        self.assertEqual(further['furtherWorks'],list(MAC_FURTHER))
        self.assertEqual(further['furtherBlobPins'],{k:list(v) for k,v in FURTHER_PINS.items()})
        self.assertTrue(further['jointReport']['noCrossLaneCollisions'])
        self.assertFalse(further['jointReport']['safe'])
        self.assertEqual((further['jointReport']['correct'],further['jointReport']['wrong'],further['jointReport']['incomplete']),(88,0,2))
        sf,_=load('single-further-qualification')
        self.assertEqual(sf['frozenSha256'],si)
        self.assertTrue(sf['report']['safe'])
        self.assertEqual((sf['report']['correct'],sf['report']['distinctExactGroups']),(60,20))
        self.assertEqual([x['correct'] for x in sf['report']['perWork'].values()],[26,18,16])
        self.assertFalse(any(x['readerPromotion'] for x in (split,single,q,ces,further)))

if __name__=='__main__':unittest.main()
