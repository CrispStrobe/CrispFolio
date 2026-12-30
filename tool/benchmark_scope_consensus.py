"""Frozen scope/consensus transfer. Fit nothing on any qualification input."""
import argparse
from collections import Counter, defaultdict
from functools import lru_cache
from itertools import product
import json
from pathlib import Path
import sys

from benchmark_e5_parent_challenge import full_cases, whole_pipeline, POLICY
from benchmark_e5_parent_natural import compare
from benchmark_parent_global import read_both, partial_cases
from benchmark_parent_scope import complete_ordered
from benchmark_global_base import hybrid
from semantic_global import lattice, affinity
from semantic_wide_blocks import features
from semantic_parent_evidence import pair_features
from semantic_parent_global import parent_policy, scope_reject
from semantic_overlap import gate as overlap_gate
from semantic_consensus import recover_consensus
from semantic_scope_consensus import add_consensus, scope_global_consensus

# No selection or parameter grid: the previous scope-aware retention
# policy and upstream consensus remain unchanged. Two fixed variants
# distinguish local-only from doubly corroborated additions.
RULE='parent either for retention; both + >=2 old local MAP anchors for additions; verified complete ordered scope only'


def evaluate(directory,partial=False):
    manifest,vectors,audit=read_both(directory)
    prior_policy=json.loads(POLICY.read_bytes())['policy']
    def bind(units,v,prefix):return [(frozenset({(prefix,i)}),v[list(ids)]) for i,ids in enumerate(units)]
    def packed(aa,bb,v):return tuple([v[list(ids)] for ids in side] for side in (aa,bb))
    @lru_cache(maxsize=256)
    def paths(aa,bb):
        x,y=list(map(len,aa)),list(map(len,bb))
        return [lattice(affinity(features(bind(aa,v,0),bind(bb,v,1)),x,y),x,y) for v in vectors]
    @lru_cache(maxsize=256)
    def parents(aa,bb):
        return [pair_features(bind(aa,v,0),bind(bb,v,1)) for v in vectors]
    def cons(prior,aa,bb,pp):
        s,sp,_=pp[0];t,tp,_=pp[1]
        return recover_consensus(prior,*[packed(aa,bb,v) for v in vectors],s,sp,t,tp)
    totals=defaultdict(lambda:defaultdict(lambda:defaultdict(Counter)))
    by_case={}; parent_totals=defaultdict(Counter)
    for name,flip,case,a,b,ap,bp,gold,unknown in (partial_cases(manifest) if partial else full_cases(manifest)):
        key=name+('/reverse/' if flip else '/forward/')+case
        pair=manifest['panels'][name]['pair'];a,b=tuple(map(tuple,a)),tuple(map(tuple,b))
        methods,_=whole_pipeline(bind(a,vectors[0],0),bind(b,vectors[0],1),ap,bp,prior_policy)
        pp=paths(a,b);s,sp,sm=pp[0];t,tp,tm=pp[1];x,y=list(map(len,a)),list(map(len,b))
        skip=methods['skip'];h=hybrid(skip,x,y,s,sp,sm,t,tp)
        overlap=overlap_gate(h,*[packed(a,b,v) for v in vectors],s,sp,t,tp)
        consensus=cons(overlap,a,b,pp);hc=cons(h,a,b,pp)
        sf,bf,details={},{},{}
        eligible=set(product(dict.fromkeys(ap),dict.fromkeys(bp))) if complete_ordered(key) else set()
        for p,q in eligible:
            ii=[i for i,k in enumerate(ap) if k==p];jj=[j for j,k in enumerate(bp) if k==q]
            aa,bb=tuple(a[i] for i in ii),tuple(b[j] for j in jj)
            sf[p,q],bf[p,q]=parents(aa,bb)
            details[p,q]=(ii,jj,aa,bb)
        either=parent_policy(sf,bf,'either');both=parent_policy(sf,bf,'both')
        scoped=scope_reject(h,either,ap,bp,eligible)
        scopes=scope_reject(skip,either,ap,bp,eligible)
        scopec=scope_reject(consensus,either,ap,bp,eligible)
        scopehc=scope_global_consensus(h,hc,either,ap,bp,eligible)
        local=set();anchors={}
        for p,q in both:
            ii,jj,aa,bb=details[p,q]
            ai={k:i for i,k in enumerate(ii)};bi={k:j for j,k in enumerate(jj)}
            prior={(ai[i],bi[j]) for i,j in scoped if i in ai and j in bi}
            if len(prior)<2:continue
            localp=paths(aa,bb)
            u,up,_=localp[0];v,vp,_=localp[1]
            fixed={e for e in prior&u&v if min(up[e],vp[e])>=.8}
            anchors[p,q]={(ii[i],jj[j]) for i,j in fixed}
            if len(fixed)<2:continue
            for i,j in cons(prior,aa,bb,localp)-prior:local.add((ii[i],jj[j]))
        strict=add_consensus(scoped,local,hc-h,anchors,ap,bp,eligible,both,True)
        localonly=add_consensus(scoped,local,hc-h,anchors,ap,bp,eligible,both,False)
        outputs=dict(skip=skip,hybrid=h,overlap=overlap,consensus=consensus,
                     hybridConsensus=hc,scopeSkip=scopes,scopeHybrid=scoped,
                     scopeConsensus=scopec,scopeHybridConsensus=scopehc,
                     strictLocalConsensus=strict,localConsensus=localonly)
        # Compare every output to both prior families; preserving its own
        # input need not imply safety relative to skip/hybrid.
        methods={}
        for method,edges in outputs.items():
            cs=('skip','hybrid','consensus','scopeHybrid') if method not in ('skip','hybrid') else ('skip','hybrid')
            methods[method]={}
            for baseline in cs:
                base=outputs[baseline];d=compare(edges,base,gold,unknown)
                d['removedUnknown']=sorted((base-edges)&unknown)
                methods[method][baseline]=d
                total=totals[pair][method][baseline]
                total.update({k:len(v) if isinstance(v,list) else v for k,v in d.items()})
                total.update(cases=1,unsafeCases=int(any(d[k] for k in ('newWrong','newUnknown','lostCorrect'))))
        ps=[]
        for p,q in sorted(eligible):
            # Parent ground truth is diagnostic only, never passed to gate.
            correct_parent=any(ap[i]==p and bp[j]==q for i,j in gold)
            parent_totals[pair].update(eligible=1,positive=int(correct_parent),
                positiveEither=int(correct_parent and (p,q) in either),negative=int(not correct_parent),
                negativeEither=int(not correct_parent and (p,q) in either))
            ps.append(dict(source=p,target=q,small=sf[p,q],base=bf[p,q],
                           either=(p,q) in either,both=(p,q) in both,positive=correct_parent,
                           anchors=sorted(anchors.get((p,q),()))))
        by_case[key]=dict(pair=pair,units=[len(a),len(b)],eligible=bool(eligible),parents=ps,
                          localClaims=sorted(local),globalClaims=sorted(hc-h),methods=methods)
        if len(by_case)%20==0:print(directory.name,'partial' if partial else 'full',len(by_case),'cases',file=sys.stderr,flush=True)
    return dict(audit=audit,inputs=manifest['inputs'],
                panels={k:{x:v[x] for x in ('pair','evidence','roster')} for k,v in manifest['panels'].items()},
                summary=totals,parentSummary=parent_totals,cases=by_case)


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('directory',type=Path)
    p.add_argument('--partial',action='store_true');a=p.parse_args()
    print(json.dumps(dict(schema='scope-consensus-v1',policy=RULE,partial=a.partial,
                          **evaluate(a.directory,a.partial)),sort_keys=True,separators=(',',':')))


if __name__=='__main__':main()
