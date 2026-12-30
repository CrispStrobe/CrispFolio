import json
from pathlib import Path
import tempfile
import unittest

import numpy as np

from semantic_lexical_corroboration import normalize_word,words,fit,word_evidence,matrix
from benchmark_dual_residual import (predict,score_case,policies,load_tables,witness_refs,FAMILIES)
from benchmark_strict_residual import edge_delta,safe
from prepare_lexical_corroboration import hash_json

ROOT=Path(__file__).resolve().parent.parent/'docs'/'benchmarks'


class LexicalTests(unittest.TestCase):
    def test_normalization_arabic_latin_greek(self):
        self.assertEqual(normalize_word('وَالْكِتَابُ','ar'),'كتاب')
        self.assertEqual(normalize_word('VĪVŌ','la'),'uiuo')
        self.assertEqual(words('ἄνθρωπος ἄνθρωπος, λόγος','grc'),{'ανθρωποσ','λογοσ'})

    def test_sure_annotations_only_and_bounds(self):
        rows=[('λόγος σοφία','word wisdom','0-0S 1-1P'),('λόγος','word','0-0S'),
              ('ἄνθρωπος','human','0-0S'),('δένδρον','tree','0-0S'),('θάλασσα','ocean','0-0S'),('μέτρον','measure','0-0S')]
        table,audit=fit(rows,'grc','eng',annotated=True,minimum=1,min_dice=.08)
        self.assertIn('word',table['λογοσ']);self.assertNotIn('σοφια',table)
        self.assertEqual(audit['rows'],6)
        with self.assertRaises(ValueError):fit([('λόγος','word','4-0S')],'grc','eng',annotated=True,minimum=1)

    def test_unique_words_no_repeat_inflation_or_double_matching(self):
        lex={'logos':{'word':.8,'speech':.7},'sophia':{'word':.9}}
        a={'logos','sophia'};b={'word','speech'}
        score,count=word_evidence(a,b,lex)
        self.assertEqual(count,2);self.assertAlmostEqual(score,.8)
        self.assertEqual(word_evidence(words('logos logos','eng'),words('word word','eng'),lex),(.8,1))
        self.assertEqual(word_evidence({'logos'},{'unknown'},lex),(0.,0))

    def test_fit_deterministic_source_order(self):
        rows=[('λόγος','word',None),('λόγος','word',None),('ἄνθρωπος','human',None),('δένδρον','tree',None),('θάλασσα','ocean',None),('μέτρον','measure',None)]
        self.assertEqual(fit(rows,'grc','eng'),fit(list(reversed(rows)),'grc','eng'))

    def test_table_hash_rejects_tampering(self):
        table={'word':{'ratio':.2}};tables={'ar-la':{'bible':table,'medieval':table},'grc-eng':{'annotated':table},'grc-la':{'annotated':table}}
        record={'tableSha256':hash_json(table)}
        audit={'ar-la':{'bible':record,'medieval':record},'grc-eng':record,'grc-la':record}
        with tempfile.TemporaryDirectory() as t:
            p=Path(t);(p/'training-audit.json').write_text(json.dumps(audit));(p/'tables.local.json').write_text(json.dumps(tables))
            self.assertEqual(load_tables(p)[0],tables)
            tables['grc-eng']['annotated']['word']['ratio']=.9
            (p/'tables.local.json').write_text(json.dumps(tables))
            with self.assertRaises(ValueError):load_tables(p)


class ScoringTests(unittest.TestCase):
    def test_full_pool_rank_and_family_gate(self):
        base={(0,0),(1,1)}
        candidate=dict(edge=(2,2),raw=.9,rank=2,lexical=((.08,3,.04),),checkpoint=(.82,.03))
        ev=(base,2,4,4,[candidate])
        p=dict(family='intersection',smallFloor=.8,rank=2,anchors=2,coverage=.35,lexicalFloor=.04,wordMatches=2,lexicalGap=.01,baseFloor=.75,baseGap=.01)
        self.assertEqual(predict(ev,p),base|{(2,2)})
        self.assertEqual(predict((base,2,4,4,[dict(candidate,rank=3)]),p),base)
        self.assertEqual(predict((base,2,4,4,[dict(candidate,checkpoint=None)]),p),base)
        self.assertEqual(predict((base,2,4,4,[dict(candidate,checkpoint=None)]),dict(p,family='lexical')),base|{(2,2)})
        self.assertEqual(predict((base,2,4,4,[candidate,dict(candidate,edge=(2,3))]),p),base)

    def test_scores_ignore_labels_and_order(self):
        rng=np.random.default_rng(42)
        s=rng.normal(size=(8,5));s/=np.linalg.norm(s,axis=1,keepdims=True)
        b=rng.normal(size=(8,7));b/=np.linalg.norm(b,axis=1,keepdims=True)
        a=[dict(ref=str(i),windows=[i]) for i in range(4)]
        z=[dict(ref=str(i),windows=[i+4]) for i in range(4)]
        strings=['λόγος','σοφία','ἄνθρωπος','δένδρον','word','wisdom','human','tree']
        lex={'grc-eng':{'annotated':{'λογοσ':{'word':.8},'σοφια':{'wisdom':.8},'ανθρωποσ':{'human':.8},'δενδρον':{'tree':.8}}}}
        ev=score_case(a,z,s,b,strings,'grc-eng',lex)
        self.assertEqual(ev,score_case([dict(x,ref='unknown') for x in a],z,s,b,strings,'grc-eng',lex))
        perm=[2,0,3,1];other=score_case(a,[z[i] for i in perm],s,b,strings,'grc-eng',lex)
        self.assertEqual(ev[0],{(i,perm[j]) for i,j in other[0]})
        p=dict(family='either',smallFloor=.0,rank=5,anchors=0,coverage=0.,lexicalFloor=0.,wordMatches=1,lexicalGap=0.,baseFloor=0.,baseGap=0.)
        self.assertEqual(predict(ev,p),{(i,perm[j]) for i,j in predict(other,p)})

    def test_no_error_swap_passes(self):
        self.assertFalse(safe(edge_delta({(1,1),(2,0)},{(1,1),(2,3)},{(1,1)})))

    def test_witness_binding_excludes_licence_document(self):
        p={'selectedRefs':['1'],'inputs':[{'sha256':'file','url':'data.json'},{'sha256':'licence','url':'LICENSE.md'}]}
        self.assertEqual(witness_refs([p]),{('file','1')})


class ReceiptTests(unittest.TestCase):
    def test_frozen_families_exact_edge_safety_and_sources(self):
        from hashlib import sha256
        dev_raw=(ROOT/'dual-residual-development.json').read_bytes()
        qual_raw=(ROOT/'dual-residual-qualification.json').read_bytes()
        dev,qual=map(json.loads,(dev_raw,qual_raw))
        audit=json.loads((ROOT/'dual-residual-lexical-training-audit.json').read_bytes())
        self.assertEqual(qual['developmentReceiptSha256'],sha256(dev_raw).hexdigest())
        self.assertEqual(dev['selected'],qual['selected'])
        self.assertEqual(dev['lexicalAuditSha256'],hash_json(audit))
        self.assertEqual(qual['lexicalAuditSha256'],hash_json(audit))
        self.assertEqual(set(dev['selected']),set(FAMILIES))
        self.assertFalse(witness_refs(dev['panels'])&witness_refs(qual['panels']))
        self.assertEqual(audit['grc-eng']['counts']['rows'],40)
        self.assertEqual(audit['grc-la']['counts']['rows'],40)
        self.assertEqual(audit['ar-la']['bible']['counts']['rows'],3494)
        self.assertEqual(audit['ar-la']['medieval']['counts']['rows'],350)
        for rec in (dev,qual):
            self.assertFalse(rec['readerPromotion'])
            self.assertTrue(all(x['small']['truncated']==x['base']['truncated']==0 for x in rec['audits']))
            self.assertTrue(all(x['small']['encodingSha256']==x['base']['encodingSha256'] for x in rec['audits']))
            self.assertTrue(all(x['small']['encodingSha256'] in audit['queryExclusion']['inputSha256'] for x in rec['audits']))
            for panel in rec['panels']:
                self.assertNotIn('rows',panel);self.assertNotIn('cases',panel)
            checkpoint=rec['standaloneCheckpoint'];baseline=rec['baseline']
            self.assertEqual(checkpoint['correct']-baseline['correct'],checkpoint['addedCorrect']-checkpoint['lostCorrect'])
            self.assertEqual(checkpoint['wrong']-baseline['wrong'],checkpoint['newWrong']-checkpoint['removedWrong'])
            for f,r in rec['results'].items():
                self.assertEqual(rec['gridSize'][f],len(policies(f)))
                if rec['selected'][f] is not None:self.assertIn(rec['selected'][f],policies(f))
                self.assertEqual(r['safe'],all(safe(c['edgeChanges']) for c in r['cases']))
                for k in ('lostCorrect','newWrong','addedCorrect'):
                    self.assertEqual(r[k],sum(len(c['edgeChanges'][k]) for c in r['cases']))
                self.assertEqual(r['wrong']-baseline['wrong'],r['newWrong'])
                self.assertEqual(r['correct']-baseline['correct'],r['addedCorrect']-r['lostCorrect'])
                self.assertEqual(rec['qualified'][f],rec['split']=='qualification' and rec['selected'][f] is not None and r['safe'] and r['addedCorrect']>0)
        self.assertEqual(sum(a['small']['vectors'] for a in qual['audits']),167)
        self.assertEqual(sum(a['small']['vectors'] for a in dev['audits']),328)


    def test_confirmed_agreement_digest_and_exact_gate(self):
        from hashlib import sha256
        dev_raw=(ROOT/'dual-residual-development.json').read_bytes()
        third_raw=(ROOT/'dual-residual-qualification.json').read_bytes()
        dev,third=map(json.loads,(dev_raw,third_raw))
        rec=json.loads((ROOT/'dual-residual-agreement-confirmation.json').read_bytes())
        self.assertEqual(rec['developmentReceiptSha256'],sha256(dev_raw).hexdigest())
        self.assertEqual(rec['thirdReceiptSha256'],sha256(third_raw).hexdigest())
        self.assertEqual(rec['selected'],{k:dev['selected'][k] for k in ('lexical','checkpoint')})
        self.assertEqual(rec['postObservationReplay'],dict(addedCorrect=2,newWrong=0,lostCorrect=0))
        self.assertEqual(rec['lexicalOverlapAudit']['trainingOverlap'],0)
        self.assertEqual(rec['lexicalOverlapAudit']['priorQueryOverlap'],0)
        self.assertEqual(rec['lexicalOverlapAudit']['trainingAuditSha256'],dev['lexicalAuditSha256'])
        self.assertFalse(witness_refs(rec['panels'])&witness_refs(dev['panels']+third['panels']))
        a,b=rec['audits']['small'],rec['audits']['base']
        self.assertEqual(a['vectors'],112);self.assertEqual(b['vectors'],112)
        self.assertEqual(a['truncated'],0);self.assertEqual(b['truncated'],0)
        self.assertEqual(a['encodingSha256'],b['encodingSha256'])
        self.assertEqual(a['encodingSha256'],rec['lexicalOverlapAudit']['encoderInputSha256'])
        r=rec['result'];self.assertEqual(r['safe'],all(safe(c['edgeChanges']) for c in r['cases']))
        self.assertEqual(r['lostCorrect'],0)
        for k in ('lostCorrect','newWrong','addedCorrect'):
            self.assertEqual(r[k],sum(len(c['edgeChanges'][k]) for c in r['cases']))
        self.assertEqual(rec['qualified'],r['safe'] and r['addedCorrect']>0)
        self.assertFalse(rec['readerPromotion'])


if __name__=='__main__':unittest.main()
