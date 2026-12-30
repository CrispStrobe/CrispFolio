"""Evaluate frozen E5-small/base global paths and parent-conditioned guards.

Fit only on the old development roster. No qualification features are opened
until policies are fixed. Every comparison uses edge identities and unknowns.
"""
import argparse
from collections import Counter, defaultdict
from functools import lru_cache
from itertools import product
import json
from pathlib import Path
import sys
import numpy as np

from benchmark_e5_parent_challenge import full_cases, whole_pipeline, POLICY
from benchmark_e5_parent_natural import compare
from benchmark_parallel_robustness import read_inputs, BASE, normalized, balanced
from benchmark_paragraph_splits import pack
from benchmark_global_base import hybrid
from encode_global_base import read_base
from semantic_global import affinity, lattice, extend
from semantic_wide_blocks import features
from semantic_parent_evidence import pair_features, reject_edges
from semantic_parent_global import parent_policy, edge_evidence, veto, recover
from semantic_overlap import gate as overlap_gate

# Chosen on the verified Dart development cache before scoring any
# qualification roster with E5-base. Refuse silent changes to the fit.
FROZEN_POLICY=dict(parent='small',veto=[.05,.8,1,3],recover=[.8,0.,.72,1,0],
                   devVeto=10,devRecovery=22)


def read_both(directory):
    manifest, small, audit=read_inputs(directory,directory/'vectors.jsonl')
    if (directory/'base.bin').exists():
        data=read_base(directory)
        base=np.frombuffer(data,np.float32).reshape(len(small),768).astype(float)
        if not np.isfinite(base).all() or np.max(abs(np.linalg.norm(base,axis=1)-1))>.001:
            raise ValueError('Invalid base vectors')
        ba=json.loads((directory/'base-audit.json').read_bytes())
        from encode_parent_global_base import CE, GGML
        if (ba.get('encoderRevision')!=CE or ba.get('ggmlRevision')!=GGML or
            ba.get('count')!=len(base) or ba.get('truncated')!=0 or
            ba.get('dimensions')!=768 or ba.get('prompt')!='query: ' or
            not 0<ba.get('maxTokens',256)<256):
            raise ValueError('Missing pinned native token audit')
        ba['runtime']='CrispEmbed'
        base=normalized(base)
    else:
        m,base,ba=read_inputs(directory,directory/'base'/'vectors.jsonl',model=BASE)
        if m!=manifest:raise ValueError('Mismatched manifests')
        ba['runtime']='Dart'
    return manifest,(small,base),dict(small=audit,base=ba)


def partial_cases(manifest):
    """Fixed prefix/suffix crops; preserve reference identity on shared units."""
    for name,p in manifest['panels'].items():
        if 'sure' not in p:continue
        for flip in (False,True):
            a,b=p['sides'][int(flip)],p['sides'][int(not flip)]
            sure={tuple(e[::-1] if flip else e) for e in p['sure']}
            unknown={tuple(e[::-1] if flip else e) for e in p['unknown']}
            for suffix in (False,True):
                # Keep two thirds of source and target, but on opposing
                # sides. The reference may be sparse, even if parent is same.
                if suffix:
                    i=list(range(len(a)//3,len(a)));j=list(range(0,(2*len(b)+2)//3))
                else:
                    i=list(range(0,(2*len(a)+2)//3));j=list(range(len(b)//3,len(b)))
                if min(len(i),len(j))<2:continue
                ai={v:k for k,v in enumerate(i)};bi={v:k for k,v in enumerate(j)}
                def remap(es):return {(ai[k],bi[l]) for k,l in es if k in ai and l in bi}
                yield name,flip,'partial-'+('suffix' if suffix else 'prefix'),[a[k] for k in i],[b[l] for l in j],[name]*len(i),[name]*len(j),remap(sure),remap(unknown)


def observations(directory, partial=False):
    manifest, vectors, audit=read_both(directory)
    policy=json.loads(POLICY.read_bytes())['policy']
    def side(units,v,prefix):return [(frozenset({(prefix,i)}),v[list(ids)]) for i,ids in enumerate(units)]
    @lru_cache(maxsize=256)
    def local(aa,bb):
        fs=[];paths=[];views=[];raw=[]
        for v in vectors:
            a,b=side(aa,v,0),side(bb,v,1); f=features(a,b)
            x,y=[len(ids) for ids in aa],[len(ids) for ids in bb]
            fs.append(pair_features(a,b))
            paths.append(lattice(affinity(f,x,y),x,y))
            views.append(f)
            u,ui=pack(a);w,wi=pack(b);raw.append(balanced(u@w.T,ui,wi))
        return fs,paths,views,raw
    out=[]
    for name,flip,case,a,b,ap,bp,gold,unknown in (partial_cases(manifest) if partial else full_cases(manifest)):
        key=name+('/reverse/' if flip else '/forward/')+case
        a,b=tuple(map(tuple,a)),tuple(map(tuple,b))
        aa,bb=side(a,vectors[0],0),side(b,vectors[0],1)
        methods,_=whole_pipeline(aa,bb,ap,bp,policy)
        _,paths,_,_=local(a,b)
        s,sp,sm=paths[0];t,tp,tm=paths[1]
        x,y=list(map(len,a)),list(map(len,b));skip=methods['skip']
        methods.update(globalSmall=s,globalBase=t,guardedSmall=extend(skip,s,sp,sm),
                       hybrid=hybrid(skip,x,y,s,sp,sm,t,tp))
        small_pair=tuple([vectors[0][list(ids)] for ids in side_] for side_ in (a,b))
        base_pair=tuple([vectors[1][list(ids)] for ids in side_] for side_ in (a,b))
        methods['overlap']=overlap_gate(methods['hybrid'],small_pair,base_pair,s,sp,t,tp)
        sf,bf,details={},{},{}
        for p,q in product(dict.fromkeys(ap),dict.fromkeys(bp)):
            ii=[i for i,k in enumerate(ap) if k==p];jj=[j for j,k in enumerate(bp) if k==q]
            fs,lp,lv,lr=local(tuple(a[i] for i in ii),tuple(b[j] for j in jj))
            sf[p,q],bf[p,q]=fs
            details[p,q]=(ii,jj,lp,lv,lr)
        possible=parent_policy(sf,bf,'either')
        old=methods['hybrid']|skip
        evidence={};claims={}
        for p,q in possible:
            ii,jj,lp,lv,lr=details[p,q]
            ai={i:k for k,i in enumerate(ii)};bi={j:k for k,j in enumerate(jj)}
            fixed={(ai[i],bi[j]) for i,j in old if i in ai and j in bi}
            # Fixed prior edges only; proposals cannot supply more anchors.
            for k,l in fixed | (lp[0][0]&lp[1][0]):
                e=ii[k],jj[l]
                f=edge_evidence((k,l),lp,lv,lr,fixed)
                if (k,l) in fixed:evidence[e]=f
                else:claims[e]=f
        out.append(dict(id=key,pair=manifest['panels'][name]['pair'],ap=ap,bp=bp,gold=gold,unknown=unknown,
                        methods=methods,small=sf,base=bf,evidence=evidence,claims=claims))
        if len(out)%20==0:print(directory.name,len(out),'cases',file=sys.stderr,flush=True)
    local.cache_clear()
    return manifest,audit,out


def gates(row, rule):
    accepted=parent_policy(row['small'],row['base'],rule)
    return {name:reject_edges(row['methods'][name],accepted,row['ap'],row['bp']) for name in ('skip','hybrid')},accepted


def prediction(row,rule,vpolicy=None,rpolicy=None):
    base,accepted=gates(row,rule)
    result=veto(base['hybrid'],row['evidence'],vpolicy)
    claims={e:f for e,f in row['claims'].items() if (row['ap'][e[0]],row['bp'][e[1]]) in accepted}
    return recover(result,claims,rpolicy)


def delta(row, edges, baseline):
    v=compare(edges,row['methods'][baseline],row['gold'],row['unknown'])
    v['removedUnknown']=sorted((row['methods'][baseline]-edges)&row['unknown'])
    return v


def safe(row, edges, baseline):
    return not any(delta(row,edges,baseline)[k] for k in ('newWrong','newUnknown','lostCorrect'))


def choose(rows):
    # Compare model corroboration only on development, with exact retention
    # against BOTH skip and hybrid separately.
    candidates=[]
    for rule in ('small','base','either','both'):
        total=0;ok=True
        for row in rows:
            outputs,_=gates(row,rule)
            for name,e in outputs.items():
                ok &= safe(row,e,name)
                total+=len(delta(row,e,name)['removedWrong'])
        if ok:candidates.append((total,rule=='small',rule))
    if not candidates:raise ValueError('No safe development parent rule')
    rule=max(candidates)[2]
    options=[None]+list(product((.01,.02,.05,.1),(.8,.9,.95),(0,1,3),(0,1,3)))
    best=None;removed_best=0
    for policy in options:
        outputs=[prediction(r,rule,policy) for r in rows]
        if not all(safe(r,e,'hybrid') for r,e in zip(rows,outputs)):continue
        removed=sum(len(gates(r,rule)[0]['hybrid']-e-r['gold']-r['unknown']) for r,e in zip(rows,outputs))
        if removed>removed_best:best=policy;removed_best=removed
    extra=None;gain=0
    before=[prediction(r,rule,best) for r in rows]
    for p in product((.8,.9,.95,.98),(0.,1.,2.),(.72,.76,.8),(1,2),(0,1)):
        outputs=[prediction(r,rule,best,p) for r in rows]
        if any((e-b-r['gold']) for r,e,b in zip(rows,outputs,before)):continue
        if not all(safe(r,e,'hybrid') for r,e in zip(rows,outputs)):continue
        count=sum(len(e-b) for e,b in zip(outputs,before))
        if count>gain:extra=p;gain=count
    return dict(parent=rule,veto=best,recover=extra,devVeto=removed_best,devRecovery=gain)


def evaluate(rows, policies):
    cases={};totals=defaultdict(lambda:defaultdict(lambda:defaultdict(Counter)))
    for r in rows:
        methods=r['methods'];outputs={name:methods[name] for name in ('skip','globalSmall','globalBase','guardedSmall','hybrid','overlap')}
        for rule in ('small','base','either','both'):
            base,_=gates(r,rule)
            outputs.update({rule+'-'+k:v for k,v in base.items()})
            accepted=parent_policy(r['small'],r['base'],rule)
            for k in ('globalSmall','globalBase','guardedSmall','overlap'):
                outputs[rule+'-'+k]=reject_edges(methods[k],accepted,r['ap'],r['bp'])
        outputs['selected-veto']=prediction(r,policies['parent'],policies['veto'])
        outputs['selected-recover']=prediction(r,policies['parent'],policies['veto'],policies['recover'])
        audits={}
        for name,e in outputs.items():
            if name in ('globalSmall','globalBase','guardedSmall','hybrid','overlap','selected-veto','selected-recover'):
                baselines=('skip','hybrid')
            elif '-' in name:
                own=name.split('-',1)[1]
                baselines=tuple(dict.fromkeys((own,'skip')))
            else:baselines=('skip',)
            audits[name]={}
            for b in baselines:
                d=delta(r,e,b);audits[name][b]=d
                totals[r['pair']][name][b].update({k:len(v) if isinstance(v,list) else v for k,v in d.items()})
                totals[r['pair']][name][b].update(cases=1,unsafeCases=int(any(d[k] for k in ('newWrong','newUnknown','lostCorrect'))))
        parents=[]
        for e,f in sorted(r['small'].items()):
            parents.append(dict(source=e[0],target=e[1],small=f,base=r['base'][e],accepted={k:e in parent_policy(r['small'],r['base'],k) for k in ('small','base','either','both')}))
        cases[r['id']]=dict(pair=r['pair'],units=[len(r['ap']),len(r['bp'])],methods=audits,parents=parents)
    return dict(summary=totals,cases=cases)


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('dev',type=Path);p.add_argument('qualification',type=Path,nargs='*');p.add_argument('--development-receipt',type=Path);p.add_argument('--partial',action='store_true');args=p.parse_args()
    if args.development_receipt:
        result=json.loads(args.development_receipt.read_bytes())
        _,_,a=read_both(args.dev)
        if result['schema']!='parent-global-v1' or result['development']['audit']!=a:
            raise ValueError('Different development input')
        policies=result['policy']
    else:
        d,a,r=observations(args.dev);policies=choose(r)
        result=dict(schema='parent-global-v1',policy=policies,development=dict(audit=a,**evaluate(r,policies)),qualification={})
    if json.loads(json.dumps(policies))!=FROZEN_POLICY:
        raise ValueError('Development selection differs from frozen policy')
    print('Frozen',policies,file=sys.stderr,flush=True)
    for path in args.qualification:
        m,a,r=observations(path,partial=args.partial)
        result['qualification'][path.name+('-partial' if args.partial else '')]=dict(audit=a,inputs=m['inputs'],panels={k:{x:v[x] for x in ('pair','evidence','roster')} for k,v in m['panels'].items()},**evaluate(r,policies))
    print(json.dumps(result,sort_keys=True,separators=(',',':')))


if __name__=='__main__':main()
