"""Small offline checks; no source corpora, optional model imports or inference."""
import hashlib
import json
from pathlib import Path
import tempfile
import unittest
from unittest.mock import patch

import numpy as np

from benchmark_alibi_leaf_corroboration import accept, lex_support, parent_order, parent_ranges
from benchmark_alibi_leaf_rescue import rescue_edges
from benchmark_medieval_narrative_corroboration import load_narrative
from benchmark_ces_candide_cross_language import cases


class LeafCorroborationTest(unittest.TestCase):
    def test_order_gate_is_not_raw_similarity_gate(self):
        x=np.eye(4)
        self.assertTrue(parent_order(x)[0])
        self.assertFalse(parent_order(x[:,::-1])[0])
        self.assertEqual(parent_ranges([('a',1,0),('a',1,1),('a',2,0),('b',1,0)]),[(0,2),(2,3),(3,4)])

    def test_independent_veto_checks_parent_score_deficit_and_lexical(self):
        p=('e5',.25,.1,False)
        f=dict(e5Parent=True,miniParent=False,miniScore=.40,miniDeficit=.09,lexical=False)
        self.assertTrue(accept(f,p))
        self.assertFalse(accept(dict(f,e5Parent=False),p))
        self.assertFalse(accept(dict(f,miniScore=.24),p))
        self.assertFalse(accept(dict(f,miniDeficit=.11),p))
        self.assertFalse(accept(f,('both',.25,.1,False)))
        self.assertFalse(accept(f,('e5',.25,.1,True)))
        self.assertTrue(accept(dict(f,lexical=True),('e5',.25,.1,True)))

    def test_lexical_evidence_direction(self):
        table={('chat','cat')}
        self.assertTrue(lex_support('Le chat','the cat',table,0))
        self.assertTrue(lex_support('the cat','Le chat',table,1))
        self.assertFalse(lex_support('Le chat','the fish',table,0))
        self.assertTrue(lex_support('Rome','Rome',set(),0))

    def test_rescue_abstains_on_endpoint_collisions(self):
        p=(3,.7,.02,.84,.025,'both')
        f=(1,2,2,.8,.01,.9,.01,True,True)
        self.assertEqual(rescue_edges([f],p),{(1,2)})
        self.assertEqual(rescue_edges([f,(1,3,*f[2:])],p),set())
        self.assertEqual(rescue_edges([f],None),set())
        self.assertEqual(rescue_edges([(1,2,2,.8,.01,.9,.04,True,True)],p),set())

    def test_narrative_missing_version_is_not_null(self):
        data=dict(mode='edited_for_manual_alignment',alignement_id={'001':[{'la_a':'alpha','es_a':'uno'}], '002':[{'la_a':'beta'}]})
        raw=json.dumps(data).encode(); pin=hashlib.sha256(raw).hexdigest()
        with tempfile.TemporaryDirectory() as d:
            folder=Path(d)/'data'/'medieval_prose';folder.mkdir(parents=True);(folder/'test.json').write_bytes(raw)
            with patch.dict('benchmark_medieval_narrative_corroboration.WORKS',{'test':('test.json','la_a','es_a',pin)}):
                _,_,counts,_=load_narrative(Path(d),'test')
        self.assertEqual(counts['pairedGroups'],1)
        self.assertEqual(counts['leftOnlyUnknown'],1)

    def test_ces_native_null_is_never_compatible(self):
        # Two panels, each with a genuine one-sided source group and one paired
        # group. The raw identical vectors intentionally propose a baseline
        # link from the null; the gold check must count it wrong.
        blocks={0:[[(0,0,0,'null'),(1,1,1,'paired')],[(0,0,1,'target')]],
                1:[[(2,2,2,'other'),(3,3,3,'next')],[(1,1,3,'next target')]]}
        records={'el':(blocks,[{0,1,2,3},{1,3}],{}, {})}
        views={'el':{g:[[ [t[3] for t in s], [t[3] for t in s]] for s in sides] for g,sides in blocks.items()}}
        vec={'null':np.array([1.,0.]),'paired':np.array([0.,1.]),'target':np.array([1.,0.]),'other':np.array([1.,0.]),'next':np.array([0.,1.]),'next target':np.array([0.,1.])}
        first=next(cases(records,views,vec,set()))
        self.assertEqual(first['naturalNull'],{0})
        self.assertFalse(first['ok'][0,0])
        self.assertEqual(first['gold'],1)

    def test_receipt_freezes_and_replay_counts(self):
        p=Path(__file__).resolve().parents[1]/'docs'/'benchmarks'
        d=(p/'alibi-leaf-guard-development.json').read_bytes();r=json.loads((p/'alibi-leaf-guard-replay.json').read_bytes())
        self.assertEqual(r['frozenSha256'],hashlib.sha256(d).hexdigest())
        a=r['results']['neural']['original']['totals'];self.assertEqual((a['newCorrect'],a['newWrong'],a['offeredWrong']),(228,0,6))
        self.assertTrue(a['safe'])
        dd=(p/'alibi-leaf-rescue-development.json').read_bytes();rr=json.loads((p/'alibi-leaf-rescue-replay.json').read_bytes())
        self.assertEqual(rr['frozenSha256'],hashlib.sha256(dd).hexdigest());self.assertEqual(rr['guardSha256'],hashlib.sha256(d).hexdigest())
        a=rr['original']['totals'];self.assertEqual((a['newCorrect'],a['newWrong'],a['uniqueCorrect']),(16,0,4))
        self.assertTrue(a['safe'])
        c=json.loads((p/'ces-candide-cross-language-corroboration.json').read_bytes())
        self.assertEqual(c['guardSha256'],hashlib.sha256(d).hexdigest())
        self.assertEqual(c['rescueSha256'],hashlib.sha256(dd).hexdigest())
        self.assertEqual(sum(v['selectedNullGroups'] for v in c['coverage'].values()),17)
        self.assertEqual(sum(v['totalNullGroups'] for v in c['coverage'].values()),17)
        t=c['report']['totals'];self.assertEqual((t['newCorrect'],t['newWrong'],t['guardNaturalNull'],t['rescueNaturalNull']),(119,0,0,0))
        self.assertTrue(t['safe'])
        m=json.loads((p/'medieval-narrative-corroboration.json').read_bytes())
        self.assertEqual(m['frozenSha256'],hashlib.sha256(d).hexdigest())
        t=m['report']['totals'];self.assertEqual((t['newCorrect'],t['newWrong'],t['newUnknown'],t['uniqueCorrect']),(104,0,0,22))
        self.assertTrue(t['safe'])
        self.assertFalse(m['readerPromotion'])


if __name__=='__main__':unittest.main()
