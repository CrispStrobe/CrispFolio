"""CPU-only checks of bounded expansion, exact gates, and edition references."""
import unittest
import numpy as np
import json
from pathlib import Path
from hashlib import sha256

from benchmark_semantic_window_expansion import development_receipt_digest, record, full_pool, fixed_plans, additions, should_veto, classify, totals, select, order_flags
from benchmark_verse_window_expansion import excerpt
from benchmark_window_expansion_refinement import filtered
from benchmark_displaced_verse_windows import shifted_plans


class WindowExpansionTest(unittest.TestCase):
    def test_withheld_and_far_do_not_reintroduce_removed_unit(self):
        docs=[['a']*40,['b']*40];groups=[((i,),(i,)) for i in range(40)]
        r={'a':record(docs,groups,{}),'b':record(docs,groups,{})}
        p,e=fixed_plans(r);self.assertEqual(len(e),len(p)//5)
        for w,g,d,n,L in p+e:
            full=full_pool(r,w,g,d,n,L)
            self.assertTrue(set(L)<=set(full));self.assertEqual(len(full),len(set(full)))
            if n=='far':self.assertEqual(L,full)
            if n=='withheld':self.assertEqual(len(full),39)
            if n=='cross_absent':self.assertTrue(all(v!=w for v,_,_ in full))

    def test_exact_veto_and_addition_collision(self):
        p=('both',2,.76,.76,.25,.075,.075)
        f=dict(edge=(1,'x',2),truth='correct',outside=True,raw=.90,combined=.90,mini=.70,ed=.01,md=.01,e5Order=True,miniOrder=True,shared=3)
        self.assertEqual(additions([f],p),[f]);self.assertEqual(additions([f,dict(f,edge=(1,'x',3))],p),[])
        self.assertEqual(additions([dict(f,miniOrder=False)],p),[])
        self.assertEqual(additions([dict(f,ed=.08)],p),[])
        bp=(*p,'joint',4,0);self.assertEqual(additions([dict(f,joint=True,bracket=[(4,0)])],bp),[dict(f,joint=True,bracket=[(4,0)])]);self.assertEqual(additions([dict(f,joint=True,bracket=[(4,1)])],bp),[]);self.assertEqual(additions([dict(f,joint=False,bracket=[(4,0)])],bp),[])
        self.assertTrue(should_veto(dict(f,e5Order=False,miniOrder=False,mini=.2),('neither',.3,.1)))
        self.assertFalse(should_veto(dict(f,miniOrder=False,mini=.2),('neither',.3,.1)))

    def test_outside_filter_never_reopens_a_collision(self):
        p=('both',2,.76,.76,.25,.075,.075)
        f=dict(edge=(1,'x',2),truth='correct',outside=True,raw=.90,combined=.90,mini=.70,ed=.01,md=.01,e5Order=True,miniOrder=True,shared=3)
        c=dict(veto=[],adds=[f,dict(f,edge=(1,'x',3),outside=False)])
        self.assertEqual(filtered([c],None,p)[0]['adds'],[])

    def test_displacement_is_geometric_and_heldout_retained(self):
        docs=[['a']*48,['b']*48];g=[((i,),(i,)) for i in range(48)];r={'a':record(docs,g,{}),'b':record(docs,g,{})}
        p,extra=shifted_plans(r);by={(w,g,d,n):L for w,g,d,n,L in p}
        for w,g,d,n,L in p:
            if n=='shifted_one':self.assertNotEqual(L,by[w,g,d,'projected'])
            if n=='withheld':self.assertEqual(len(full_pool(r,w,g,d,n,L)),47)
        self.assertTrue(all(n=='cross_absent' for _,_,_,n,_ in extra))

    def test_unknown_verses_not_mislabeled_as_null(self):
        a={('Mark',1,1):'aa',('Mark',1,2):'ab'};b={('Mark',1,1):'ba',('Mark',1,3):'bc'}
        r=excerpt(a,b,'Mark',1,1,{})
        self.assertEqual(r['null'],[set(),set()]);self.assertEqual(r['unknown'],[{1},{1}])
        self.assertEqual(classify({'a':r},'a',0,1,'a',0),'unknown');self.assertEqual(classify({'a':r},'a',0,0,'a',0),'correct')
        self.assertEqual(classify({'a':r},'a',0,0,'a',1),'unknown')

    def test_order_and_invalid_minilm(self):
        x=np.eye(5);mask=np.ones_like(x,dtype=bool);labels=[('a',0,j) for j in range(5)]
        self.assertEqual(order_flags(x,x,x,mask,labels)[1],(True,True,5))
        self.assertEqual(order_flags(x,x,np.full_like(x,-2),~mask,labels)[1],(True,False,0))

    def test_zero_regression_gate_is_not_net_error_gate(self):
        f=dict(edge=(1,'x',2),truth='wrong',outside=True,raw=.9,combined=.9,mini=.7,ed=.01,md=.01,e5Order=True,miniOrder=True,shared=3,joint=True,bracket=[(4,0)])
        v=dict(edge=(0,'x',1),truth='wrong',mini=.1,md=.2,e5Order=False,miniOrder=False)
        c=dict(w='x',g=0,d=0,name='mixed',fullGold=1,poolGold=0,expandedGold=1,base={v['edge']:'wrong'},veto=[v],adds=[f])
        r=totals([c],('neither',.3,.1),('both',2,.76,.76,.25,.075,.075))
        self.assertEqual((r['removedWrong'],r['newWrong']),(1,1));self.assertFalse(r['safe'])
        self.assertIsNone(select([c])[1])

    def test_development_digest_preserves_content_and_order(self):
        a=b'{"b": [1,2], "a": 4}'
        pretty=(json.dumps(json.loads(a),indent=2)+'\n').encode()
        self.assertEqual(development_receipt_digest(a),sha256(pretty).hexdigest())
        self.assertNotEqual(development_receipt_digest(a),development_receipt_digest(b'{"a":4,"b":[1,2]}'))
        self.assertNotEqual(development_receipt_digest(a),development_receipt_digest(b'{"b":[1,3],"a":4}'))
        for invalid in (b'{"b":1,"b":2}',b'{"b":NaN}'):
            with self.assertRaises(ValueError):development_receipt_digest(invalid)

    def test_receipt_freezes_and_failures_are_preserved(self):
        p=Path(__file__).resolve().parents[1]/'docs'/'benchmarks'
        def read(name):
            b=(p/('window-expansion-'+name+'.json')).read_bytes();return json.loads(b),development_receipt_digest(b) if name=='development' else sha256(b).hexdigest()
        self.assertLess((p/'window-expansion-development.json').stat().st_size,512*1024,'Compacted freeze must stay below data-file policy')
        first,_=read('first');d,ds=read('development');q,qs=read('ces-qualification');v,_=read('verse-qualification');f,fs=read('refined-development');rq,_=read('refined-verse');last,_=read('displaced-verse')
        self.assertIsNone(first['selected']['addition']);self.assertEqual(len(first['grid']['addition']),432)
        self.assertEqual(len(d['grid']['addition']),1024);self.assertEqual(d['report']['totals']['addCorrect'],137);self.assertTrue(d['report']['totals']['safe'])
        self.assertEqual(q['frozenSha256'],ds);self.assertEqual(v['frozenSha256'],ds);self.assertEqual((q['report']['totals']['addWrong'],q['report']['totals']['lostCorrect']),(7,6));self.assertFalse(q['report']['totals']['safe'])
        self.assertEqual((q['conservativeReport']['totals']['addCorrect'],q['conservativeReport']['totals']['addWrong']),(24,0))
        self.assertEqual(f['parentSha256'],ds);self.assertEqual(f['cesSha256'],qs);self.assertEqual(rq['frozenSha256'],fs);self.assertEqual(last['refinedSha256'],fs)
        self.assertEqual((f['report']['totals']['addCorrect'],f['report']['totals']['removedWrong']),(172,80));self.assertTrue(f['report']['totals']['safe']);self.assertFalse(rq['report']['totals']['safe'])
        t=last['report']['totals'];self.assertEqual((t['addCorrect'],t['uniqueCorrect'],t['addWrong'],t['addUnknown'],t['lostCorrect']),(2,1,0,0,0));self.assertTrue(t['safe']);self.assertIsNone(last['vetoPolicy']);self.assertFalse(last['readerPromotion'])


if __name__=='__main__':unittest.main()
