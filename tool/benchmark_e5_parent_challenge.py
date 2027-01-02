"""Develop a reject-only parent gate, then test frozen local E5 recovery.

The development manifest was previously scored; the qualification manifest
has disjoint positive reference rows/sections. Gold is never passed into
feature generation. Only the development stage chooses a policy.
"""
import argparse
from collections import Counter, defaultdict
from itertools import product
import json
from pathlib import Path

import numpy as np

from benchmark_e5_parent_natural import cases, compare, parent_validated, pipeline, RECEIPTS
from benchmark_parallel_robustness import balanced, read_inputs
from benchmark_paragraph_splits import pack
from semantic_parent_evidence import parent_features, accept_parents, reject_edges
from semantic_skip_path import predict_skip
from semantic_wide_blocks import features

POLICY = RECEIPTS/'window-splits-qualification.json'
FROZEN_PARENT = (0., .1, .05, 1.)
FROZEN_LOCAL = (.8, 2, 1, True, False)


def full_cases(manifest):
    yield from cases(manifest)
    panels=manifest['panels']
    for name,p in panels.items():
        if 'sure' not in p:continue
        others=[(k,v) for k,v in panels.items() if k!=name and v['pair']==p['pair']]
        if len(others)<2:continue
        for flip in (False,True):
            a=p['sides'][int(flip)]
            b=[u for k,v in others for u in v['sides'][int(not flip)]]
            bp=[k for k,v in others for _ in v['sides'][int(not flip)]]
            yield name,flip,'all-absent',a,b,[name]*len(a),bp,set(),set()


def whole_pipeline(a,b,ap,bp,policy):
    prior,_=parent_validated(a,b,ap,bp,policy)
    views=features(a,b)
    sizes=([len(v) for _,v in a],[len(v) for _,v in b])
    skip=predict_skip(prior['relative'],prior['revisedInterval'],views,*sizes)
    union=prior['localParent']|skip|prior['raw']
    return dict(raw=prior['raw'],mass=prior['mass'],interval=prior['revisedInterval'],
                parent=prior['localParent'],skip=skip,union=union),views


def local_candidates(a,b,ap,bp,base,views,pf,policy):
    """Re-evaluate accepted-sized parent pools without importing local rankings.

    Return candidate identities and label-free evidence; selection uses only
    full-pool views, fixed parent IDs and original global links.
    """
    x,ax=pack(a);y,by=pack(b)
    raw=balanced(x@y.T,ax,by)
    candidate={}
    for (p,q),f in pf.items():
        # Very permissive fixed computational prefilter. Stronger selection
        # happens in the subsequent gate, not by using document identities.
        if min(f['unitNull'],f['windowNull'],f['centeredWindowNull'])>.5:continue
        ii=[i for i,k in enumerate(ap) if k==p];jj=[j for j,k in enumerate(bp) if k==q]
        if min(len(ii),len(jj))<3:continue
        if len(ii)==len(a) and len(jj)==len(b):continue
        aa=[a[i] for i in ii];bb=[b[j] for j in jj]
        local,local_views=pipeline(aa,bb,policy)
        local_skip=predict_skip(local['relative'],local['revisedInterval'],local_views,
                                [len(v) for _,v in aa],[len(v) for _,v in bb])
        for k,l in local_skip|local['raw']:
            i,j=ii[k],jj[l];e=(i,j)
            if e in base:continue
            row_wins=sum(np.count_nonzero(m[i]>=m[i,j])==1 for m,_ in views)
            col_wins=sum(np.count_nonzero(m[:,j]>=m[i,j])==1 for m,_ in views)
            votes=sum(v[e]>0 for _,v in views)
            same={(u,v) for u,v in base if ap[u]==p and bp[v]==q}
            # Nearest original endpoint anchors, no chaining of additions.
            used_i=any(u==i for u,v in same);used_j=any(v==j for u,v in same)
            before=max(((u,v) for u,v in same if u<i),default=None)
            after=min(((u,v) for u,v in same if u>i),default=None)
            bracket=bool(before and after and before[1]<=j<=after[1])
            adjacent=any((abs(i-u)==1 and j==v) or (i==u and abs(j-v)==1) for u,v in same)
            crossing=any((i-u)*(j-v)<0 for u,v in same)
            candidate[e]=dict(raw=float(raw[e]),wins=max(row_wins,col_wins),
                              reciprocal=min(row_wins,col_wins),votes=votes,
                              kind='raw' if (k,l) in local['raw'] else 'extension',
                              unoccupied=not (used_i or used_j),supported=(bracket or adjacent),
                              crossing=crossing)
    return candidate


def edge_features(a,b,edges,views):
    x,ax=pack(a);y,by=pack(b)
    raw=balanced(x@y.T,ax,by)
    return {(i,j):dict(raw=float(raw[i,j]),
                       wins=max(sum(np.count_nonzero(m[i]>=m[i,j])==1 for m,_ in views),
                                sum(np.count_nonzero(m[:,j]>=m[i,j])==1 for m,_ in views)),
                       votes=sum(v[i,j]>0 for _,v in views)) for i,j in edges}


def observations(directory, select_ids=None):
    manifest,vectors,audit=read_inputs(directory,directory/'vectors.jsonl')
    policy=json.loads(POLICY.read_bytes())['policy']
    out=[]
    for name,flip,case,a,b,ap,bp,gold,unknown in full_cases(manifest):
        key=name+('/reverse/' if flip else '/forward/')+case
        if select_ids is not None and key not in select_ids:continue
        def side(units,pre):return [(frozenset({(pre,i)}),vectors[ids]) for i,ids in enumerate(units)]
        a,b=side(a,0),side(b,1)
        methods,views=whole_pipeline(a,b,ap,bp,policy)
        pf=parent_features(a,b,ap,bp)
        candidates=local_candidates(a,b,ap,bp,methods['union'],views,pf,policy)
        out.append(dict(id=key,
                        pair=manifest['panels'][name]['pair'],ap=ap,bp=bp,gold=gold,unknown=unknown,
                        methods=methods,features=pf,candidates=candidates,
                        edgeFeatures=edge_features(a,b,methods['union'],views)))
    return manifest,audit,out


def gate_case(row,policy):
    accepted=accept_parents(row['features'],policy)
    return reject_edges(row['methods']['union'],accepted,row['ap'],row['bp']),accepted


def extension(row,base,accepted,policy):
    floor,wins,votes,allow_raw,bracket=policy
    claims=set()
    for (i,j),f in row['candidates'].items():
        if (row['ap'][i],row['bp'][j]) not in accepted:continue
        if f['raw']<floor or f['wins']<wins or f['votes']<votes or f['crossing']:continue
        if f['kind']=='raw' and (not allow_raw or not f['unoccupied'] or f['reciprocal']<1):continue
        if bracket and not f['supported']:continue
        claims.add((i,j))
    # Never choose between competing claims or create a Cartesian group.
    counts_a=Counter(i for i,j in claims);counts_b=Counter(j for i,j in claims)
    return base|{e for e in claims if counts_a[e[0]]==counts_b[e[1]]==1}


def safe(rows,outputs,baseline):
    """Exact identity, not aggregate count, prevents compensated errors."""
    return all(not ((p-r['gold']-r['unknown'])-r['methods'][baseline] or
                    (p&r['unknown'])-r['methods'][baseline] or
                    (r['methods'][baseline]&r['gold'])-p)
               for r,p in zip(rows,outputs,strict=True))


def choose_parent(rows):
    # Dev-only grid. Prefer fewer lost known-correct decisions (must be zero),
    # most removed wrong, then more permissive threshold on ties.
    grid=list(product((0.,.78,.80,.82),(.10,.15,.20,.25,.30,.35),(.20,.10,.05,.025,.01),
                      (1.,.04,.02,.01)))
    best=None;eligible=0
    for p in grid:
        outputs=[gate_case(r,p)[0] for r in rows]
        if not safe(rows,outputs,'union'):continue
        eligible+=1
        wrong=sum(len(r['methods']['union']-o-r['gold']-r['unknown']) for r,o in zip(rows,outputs))
        rank=(wrong,-p[0],-p[1],p[2],p[3])
        if best is None or rank>best[0]:best=(rank,p)
    # A null policy is not silently selected when no safe parent gate exists.
    return dict(policy=None if best is None else best[1],eligible=eligible,grid=len(grid))


def choose_extension(rows,gated,accepted):
    grid=list(product((.76,.80,.82,.84,.86),(2,3),(1,2,3),(False,True),(True,False)))
    best=None;eligible=0
    for p in grid:
        outputs=[extension(r,b,a,p) for r,b,a in zip(rows,gated,accepted)]
        if not safe(rows,outputs,'union'):continue
        eligible+=1
        gain=sum(len((o-b)&r['gold']) for r,o,b in zip(rows,outputs,gated))
        rank=(gain,p[0],p[1],p[2],not p[3],p[4])
        if best is None or rank>best[0]:best=(rank,p)
    return dict(policy=None if best is None else best[1],eligible=eligible,grid=len(grid))


def edge_veto(row,edges,policy):
    """Optional reject-only ablation of weak existing individual edges."""
    floor,wins,votes=policy
    weak={e for e,f in row['edgeFeatures'].items()
          if f['raw']<floor and f['wins']<wins and f['votes']<votes}
    return edges-weak


def choose_veto(rows,outputs):
    grid=list(product((.76,.78,.80,.82,.84,.86),(1,2,3),(1,2,3)))
    eligible=0;best=None
    for p in grid:
        candidate=[edge_veto(r,b,p) for r,b in zip(rows,outputs)]
        if not safe(rows,candidate,'union'):continue
        eligible+=1
        wrong=sum(len(b-o-r['gold']-r['unknown']) for r,b,o in zip(rows,outputs,candidate))
        rank=(wrong,-p[0],-p[1],-p[2])
        if best is None or rank>best[0]:best=(rank,p)
    return dict(policy=None if best is None else best[1],eligible=eligible,grid=len(grid))


def score(rows,parent,extra,veto=None):
    results={};summaries={};parents=defaultdict(Counter)
    for row in rows:
        gold,unknown=row['gold'],row['unknown'];methods=dict(row['methods'])
        if parent is None:
            base,accepted=methods['union'],set(row['features'])
        else:base,accepted=gate_case(row,parent)
        methods['parentReject']=base
        methods['parentRecover']=extension(row,base,accepted,extra) if extra else base
        methods['edgeVeto']=edge_veto(row,methods['parentRecover'],veto) if veto else methods['parentRecover']
        pair=row['pair'];family=summaries.setdefault(pair,{})
        for e in row['features']:
            # Same panel = known relevant passage, but crossing to another
            # panel (even same work) is an out-of-scope reference mismatch.
            truth=e[0]==e[1]
            parents[pair].update({('positive' if truth else 'negative'):1,
                ('positiveAccepted' if truth else 'negativeAccepted'):int(e in accepted)})
        measured={}
        for name,edges in methods.items():
            measured[name]={}
            for k in ('raw','skip','parent','union'):
                m=compare(edges,methods[k],gold,unknown)
                m['removedUnknown']=sorted((methods[k]-edges)&unknown)
                measured[name][k]=m
                total=family.setdefault(name,{}).setdefault(k,Counter())
                total.update({n:len(v) if isinstance(v,list) else v for n,v in m.items()})
                total.update(cases=1,unsafeCases=int(any(m[x] for x in ('newWrong','newUnknown','lostCorrect'))))
        results[row['id']]=dict(pair=pair,units=[len(row['ap']),len(row['bp'])],
            parentFeatures=[dict(source=p,target=q,accepted=(p,q) in accepted,**f) for (p,q),f in sorted(row['features'].items())],
            methods=measured)
    flags={}
    for method in ('parentReject','parentRecover','edgeVeto'):
        flags[method]={}
        for pair,f in summaries.items():
            m=f[method]['union']
            incremental=bool((m['removedWrong'] or m['addedCorrect']) and not m['unsafeCases'])
            strict=incremental and not any(f[method][k]['unsafeCases'] for k in ('raw','skip','parent'))
            flags[method][pair]=dict(incremental=incremental,strictAllComparators=strict)
    return dict(summary=summaries,parents=parents,qualification=flags,cases=results)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('development',type=Path);parser.add_argument('qualification',type=Path)
    args=parser.parse_args()
    dm,da,dev=observations(args.development)
    guard=choose_parent(dev)
    p=guard['policy']
    if p is None:raise ValueError('No safe parent policy on development')
    pairs=[gate_case(r,p) for r in dev]
    local=choose_extension(dev,[b for b,_ in pairs],[a for _,a in pairs])
    e=local['policy']
    if tuple(p)!=FROZEN_PARENT or tuple(e)!=FROZEN_LOCAL:
        raise ValueError('Development selection did not reproduce frozen policies')
    expanded=[extension(r,b,a,e) for r,(b,a) in zip(dev,pairs)]
    veto=choose_veto(dev,expanded)
    development=score(dev,p,e,veto['policy'])
    # Freeze and report the development policy before opening qualification.
    print(json.dumps(dict(parent=guard,local=local,veto=veto),sort_keys=True),file=__import__('sys').stderr,flush=True)
    qm,qa,qual=observations(args.qualification)
    def provenance(m,a):return dict(audit=a,inputs=m['inputs'],panels={k:{x:v[x] for x in ('pair','evidence','roster')} for k,v in m['panels'].items()})
    print(json.dumps(dict(schema='e5-parent-challenge-v1',policy=dict(parent=guard,local=local,veto=veto),
        development=dict(**provenance(dm,da),**development),
        qualification=dict(**provenance(qm,qa),**score(qual,p,e,veto['policy']))),sort_keys=True,separators=(',',':')))


if __name__=='__main__':main()
