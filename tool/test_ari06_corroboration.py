import copy
import json
import os
from pathlib import Path
import unittest
import xml.etree.ElementTree as ET
import numpy as np
from alcorpus_cited_ranges import (SCHEMES, SCAN_WORKS, resolve, lookup, bibliography,
    build, audit_discovery, target_markers, NS)
from semantic_roster_corroboration import View, stable_additions
from benchmark_roster_corroboration import replay
from benchmark_cited_context import reciprocal, distances, run, GRID, counts

ROOT=Path(__file__).resolve().parents[1]
BENCH=ROOT/'docs'/'benchmarks'
REG=json.loads((ROOT/'tool'/'alcorpus_works.json').read_text())
SNAPSHOT=os.environ.get('ALCORPUS_CITATION_SNAPSHOT')


def view(a,b,base=(),new=()):
    return View(tuple(a),tuple(b),frozenset(base),frozenset(new))


class Stability(unittest.TestCase):
    def test_exact_unanimity_without_absent_endpoint_or_baseline_vote(self):
        x=('a','x'); y=('b','y');v={
            'complete':view('abc','xyz',[y],[x,y]),
            'omit-source':view('ab','xyz',[],[x]),
            'omit-target':view('abc','xy',[],[x]),
            'absent-source':view('bc','xyz',[],[])}
        result=stable_additions(v)
        self.assertEqual(result['complete'],{x,y})
        self.assertEqual(result['omit-source'],{x})
        self.assertEqual(result['absent-source'],set())
        v['omit-target']=view('abc','xy',[x],[x])
        self.assertEqual(stable_additions(v)['complete'],{y})

    def test_refuse_duplicate_roster_and_out_of_roster_decision(self):
        v=view('ab','xy',[],[('a','x')])
        with self.assertRaises(ValueError):stable_additions({'one':v,'two':v})
        with self.assertRaises(ValueError):view('ab','xy',[],[('c','x')])
        with self.assertRaises(ValueError):stable_additions({'one':v},minimum_other=0)
        self.assertEqual(stable_additions({'one':v})['one'],set())

    def test_replay_exact_receipt(self):
        r=replay(BENCH)
        self.assertEqual(r,json.loads((BENCH/'ari06-roster-stability-replay.json').read_text()))
        self.assertFalse(r['readerPromotion'])
        for p,g in zip(('full','partial','short','span'),(14,35,7,0)):
            x=r['panels']['development'][p]
            self.assertTrue(x['exactSafe']);self.assertEqual(x['summary']['gainedCorrect'],g)
        self.assertEqual(r['panels']['qualification']['span']['summary']['newWrong'],3)
        self.assertTrue(all(not x['positiveRecall'] for x in r['panels']['qualification'].values()))


class CitedRanges(unittest.TestCase):
    def test_closed_missing_and_ambiguous_boundaries(self):
        a,b=resolve(['1','3','4','7','8'],['1','2','3','4','5','6','7','8'],'paragraph')
        self.assertEqual(len(a),4);self.assertEqual(b,[])
        self.assertEqual(a[0]['targetEndExclusiveOrdinal'],3)
        a,b=resolve(['1','2','3','4','5'],['1','2','2','3',None,'4','5'],'paragraph')
        self.assertEqual([x['labels'] for x in a],[['4','5']]);self.assertEqual(len(b),3)
        a,b=resolve(['1','3','2','4'],['1','2','3','4'],'page')
        self.assertEqual(a,[]);self.assertEqual(len(b),3)
        self.assertEqual(resolve(['1','3','4'],['1','2','4'],'page')[0],[])

    def test_page_line_target_has_page_local_line_ids(self):
        t=['86','86, 1','86, 2','87','87, 1','87, 2']
        r,u=resolve(['86, 2','87','87, 2'],t,'page-line')
        self.assertEqual(len(r),2);self.assertEqual(u,[])
        self.assertEqual(r[0]['targetStartOrdinal'],3)
        self.assertEqual(resolve(['86','87'],['86','86, 2','86, 1','87'],'page-line')[0],[])
        self.assertEqual(resolve(['86','87'],['86','86, 1','86, 1','87'],'page-line')[0],[])

    def test_bibliography_same_id_is_not_same_edition(self):
        a=ET.fromstring(f'<TEI xmlns="{NS[1:-1]}"><bibl xml:id="Théry" type="secondary">Edition A</bibl></TEI>')
        b=ET.fromstring(f'<TEI xmlns="{NS[1:-1]}"><bibl>Edition B</bibl></TEI>')
        with self.assertRaises(ValueError):bibliography(a,b,SCHEMES[0])
        b.find(NS+'bibl').text='Edition A';self.assertEqual(bibliography(a,b,SCHEMES[0])['edRef'],'#Théry')

    def test_receipt_reconstruction_and_negative_controls(self):
        r=json.loads((BENCH/'ari06-cited-ranges.json').read_text());self.assertFalse(r['readerPromotion'])
        self.assertEqual((r['revision'],r['licence'],r['tier']),(REG['revision'],REG['licence'],REG['tier']))
        self.assertEqual([len(w['ranges']) for w in r['works']],[58,30,5,68,17]);self.assertEqual(sum(len(w['withheldIntervals']) for w in r['works']),8)
        records={w['id']:w for w in REG['works']}
        for w in r['works']:
            self.assertEqual(resolve(w['citingMarkers'],w['targetMarkers'],w['targetMarkerKind']), (w['ranges'],w['withheldIntervals']))
            for x in w['ranges']:
                self.assertEqual(lookup(w,w['citingLanguage'],x['citingStartOrdinal']),x)
                for j in range(x['targetStartOrdinal'],x['targetEndExclusiveOrdinal']):
                    self.assertEqual(lookup(w,w['targetLanguage'],j),x)
            self.assertIsNone(lookup(w,w['citingLanguage'],len(w['citingMarkers'])))
            self.assertIsNone(lookup(w,w['targetLanguage'],len(w['targetMarkers'])))
        bad=copy.deepcopy(r['works'][0]);bad['ranges'][0]['targetEndExclusiveOrdinal']+=1
        with self.assertRaises(ValueError):lookup(bad,bad['citingLanguage'],1)
        a=r['discoveryAudit'];self.assertEqual(a['summary'],dict(witnesses=34,matched=5,missed=0,wrong=0,rejectedWrong=80))
        self.assertEqual(set(a['witnesses']),{w+'.'+l for w in SCAN_WORKS for l in ('ar','la')})
        self.assertEqual(len(a['crossWorkControls']),85)
        for id,meta in a['witnesses'].items():
            for k,v in meta.items():self.assertEqual(v,records[id][k])
        self.assertTrue(all(x['accepted']==x['expected'] for x in a['crossWorkControls']))

    @unittest.skipUnless(SNAPSHOT,'Local verified TEI sources not installed')
    def test_rebuild_actual_corpus(self):
        r=build(Path(SNAPSHOT),REG);r['discoveryAudit']=audit_discovery(Path(SNAPSHOT),REG)
        self.assertEqual(r,json.loads((BENCH/'ari06-cited-ranges.json').read_text()))


class CitedContext(unittest.TestCase):
    def test_tied_and_singleton_reciprocal_abstention(self):
        self.assertEqual(reciprocal(np.zeros((2,2)),1,.01),set())
        self.assertEqual(reciprocal(np.zeros((1,2)),1,.01),set())
        self.assertEqual(reciprocal(np.array([[0,1],[1,0]]),.5,.1),{(0,0),(1,1)})
        a=np.array([[10,30],[20,45],[100,500]])
        d,c,n=distances(a,a,0);self.assertTrue(np.allclose(d.diagonal(),0));self.assertTrue(np.allclose(c.diagonal(),0));self.assertEqual(list(n.diagonal()),[2,3,2])
        self.assertEqual(counts('سَلَام، كلمة!'),(2,8))

    def test_context_receipt_has_no_promotion(self):
        r=json.loads((BENCH/'ari06-cited-context.json').read_text());self.assertFalse(r['readerPromotion'])
        self.assertEqual(len(r['grid']),len(GRID));self.assertIsNone(r['selected'])
        self.assertFalse(any(x['gainedCorrect']>0 and x['newWrong']==x['lostCorrect']==0 for p,x in r['grid']))
        self.assertTrue(all(not p['qualified'] for p in r['panels'].values()))

    @unittest.skipUnless(SNAPSHOT,'Local verified TEI sources not installed')
    def test_context_full_rebuild(self):
        self.assertEqual(json.loads(json.dumps(run(Path(SNAPSHOT),REG))),json.loads((BENCH/'ari06-cited-context.json').read_text()))


if __name__=='__main__':unittest.main()
