"""Post-observation dual-window veto; freeze before further new confirmation.

The first challenge exposed one wrong addition and a single-view decoy pass.
Replay only the cases where parent membership changes, then use a third,
reference-disjoint roster and score without choosing any new thresholds.
"""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path

from benchmark_e5_parent_challenge import (FROZEN_PARENT,FROZEN_LOCAL,full_cases,
                                            gate_case,extension,observations)
from benchmark_e5_parent_natural import compare
from benchmark_parallel_robustness import read_inputs
from semantic_parent_evidence import accept_dual_windows, accept_parents, reject_edges


def measure(edges,baseline,gold,unknown):
    out=compare(edges,baseline,gold,unknown)
    out['removedUnknown']=sorted((baseline-edges)&unknown)
    return out


def evaluate(row, dual_window=True):
    base,accepted=gate_case(row,FROZEN_PARENT)
    previous=extension(row,base,accepted,FROZEN_LOCAL)
    dual=accept_dual_windows(row['features'],accepted) if dual_window else accepted
    ap,bp=row['ap'],row['bp'];gold,unknown=row['gold'],row['unknown']
    methods=row['methods']
    out={}
    for name in ('raw','skip','parent','union'):
        out['reject-'+name]={name:measure(reject_edges(methods[name],dual,ap,bp),methods[name],gold,unknown)}
    recovered=reject_edges(previous,dual,ap,bp)
    out['recover']={name:measure(recovered,methods[name],gold,unknown) for name in ('raw','skip','parent','union')}
    return dict(pair=row['pair'],units=[len(ap),len(bp)],parents=[
        dict(source=p,target=q,accepted=(p,q) in dual,**f) for (p,q),f in sorted(row['features'].items())],methods=out)


def intersection(m,gold):
    """Same frozen reject-only gate applied to a single comparator.

    Given the union-reject audit vs that comparator, the intersection keeps
    precisely its old decisions. Counts and removed edge identities are exact.
    """
    result=dict(m)
    a,b=Counter(i for i,j in gold),Counter(j for i,j in gold)
    result['correct']-=len(m['addedCorrect'])
    result['wrong']-=len(m['newWrong']);result['unknown']-=len(m['newUnknown'])
    result['multiCorrect']-=sum(a[i]>1 or b[j]>1 for i,j in m['addedCorrect'])
    for k in ('addedCorrect','newWrong','newUnknown'):result[k]=[]
    return result


def replay(directory,receipt):
    manifest,_,audit=read_inputs(directory,directory/'vectors.jsonl')
    if audit!=receipt['audit']:raise ValueError('Different first-challenge vectors')
    truth={name+('/reverse/' if flip else '/forward/')+case:gold
           for name,flip,case,a,b,ap,bp,gold,u in full_cases(manifest)}
    changed=set()
    for key,v in receipt['cases'].items():
        fs={(p['source'],p['target']):p for p in v['parentFeatures']}
        accepted={e for e,p in fs.items() if p['accepted']}
        if accept_dual_windows(fs,accepted)!=accepted:changed.add(key)
    _,_,rerun=observations(directory,changed)
    output={}
    for r in rerun:
        base,accepted=gate_case(r,FROZEN_PARENT)
        earlier=extension(r,base,accepted,FROZEN_LOCAL)
        measured=measure(earlier,r['methods']['union'],r['gold'],r['unknown'])
        old=receipt['cases'][r['id']]['methods']['parentRecover']['union']
        if json.loads(json.dumps(measured))!=old:raise ValueError('First-challenge replay differs')
        output[r['id']]=evaluate(r)
    if set(output)!=changed:raise ValueError('Incomplete changed-case replay')
    # For unaffected parent memberships, no decision can change. Apply the
    # same reject-only intersections from the exact published edge deltas.
    for key,v in receipt['cases'].items():
        if key in output:continue
        methods={f'reject-{c}':{c:intersection(v['methods']['parentReject'][c],truth[key])}
                 for c in ('raw','skip','parent','union')}
        methods['recover']=v['methods']['parentRecover']
        output[key]=dict(pair=v['pair'],units=v['units'],parents=v['parentFeatures'],methods=methods)
    return summarize(output),sorted(changed)


def summarize(cases):
    parents=defaultdict(Counter);totals={}
    for key,row in cases.items():
        pair=row['pair']
        for p in row['parents']:
            truth=p['source']==p['target'];label='positive' if truth else 'negative'
            parents[pair].update({label:1,label+'Accepted':int(p['accepted'])})
        for name,comparators in row['methods'].items():
            for k,values in comparators.items():
                out=totals.setdefault(pair,{}).setdefault(name,{}).setdefault(k,Counter())
                out.update({n:len(v) if isinstance(v,list) else v for n,v in values.items()})
                out.update(cases=1,unsafeCases=int(any(values[n] for n in ('newWrong','newUnknown','lostCorrect'))))
    flags={}
    for pair,f in totals.items():
        flags[pair]={}
        for name,comparators in f.items():
            primary=next(iter(comparators)) if name.startswith('reject-') else 'union'
            m=comparators[primary]
            flags[pair][name]=dict(incremental=bool((m['removedWrong'] or m['addedCorrect']) and not m['unsafeCases']),
                                   allReportedComparators=not any(v['unsafeCases'] for v in comparators.values()))
    return dict(parents=parents,summary=totals,qualification=flags,cases=cases)


def confirm_original(directory, confirmation):
    """Compare the already-frozen first gate on the independent confirmation.

    Reuse only cases with identical accepted parent memberships. Recompute
    affected cases and verify their dual audit matches the original run.
    """
    _,_,audit=read_inputs(directory,directory/'vectors.jsonl')
    if audit!=confirmation['audit']:raise ValueError('Different confirmation vectors')
    changed=set()
    for key,v in confirmation['cases'].items():
        fs={(p['source'],p['target']):p for p in v['parents']}
        if accept_parents(fs,FROZEN_PARENT)!={e for e,p in fs.items() if p['accepted']}:
            changed.add(key)
    _,_,rows=observations(directory,changed)
    cases=dict(confirmation['cases'])
    for r in rows:
        key=r['id']
        if json.loads(json.dumps(evaluate(r)))!=cases[key]:
            raise ValueError('Confirmation replay differs')
        cases[key]=evaluate(r,dual_window=False)
    if {r['id'] for r in rows}!=changed:raise ValueError('Incomplete original-gate replay')
    return dict(changedCases=sorted(changed),audit=audit,**summarize(cases))


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('first',type=Path);p.add_argument('receipt',type=Path)
    p.add_argument('confirmation',type=Path)
    p.add_argument('--audit-original',type=Path,help='Reuse an exact dual receipt; re-run changed confirmation cases only')
    args=p.parse_args()
    if args.audit_original:
        result=json.loads(args.audit_original.read_bytes())
        if result['schema']!='e5-parent-dual-v1':raise ValueError('Unexpected receipt schema')
        result['originalConfirmation']=confirm_original(args.confirmation,result['confirmation'])
    else:
        first=json.loads(args.receipt.read_bytes())['qualification']
        replayed,changed=replay(args.first,first)
        manifest,audit,rows=observations(args.confirmation)
        confirmation=summarize({r['id']:evaluate(r) for r in rows})
        original=summarize({r['id']:evaluate(r,dual_window=False) for r in rows})
        changed_original=sorted(r['id'] for r in rows if
            accept_parents(r['features'],FROZEN_PARENT)!=
            accept_dual_windows(r['features'],accept_parents(r['features'],FROZEN_PARENT)))
        result=dict(schema='e5-parent-dual-v1',policy=dict(windowTail=.05,windowCoverage=.10,
            parent=FROZEN_PARENT,local=FROZEN_LOCAL),replay=dict(changedCases=changed,audit=first['audit'],**replayed),
            confirmation=dict(audit=audit,inputs=manifest['inputs'],panels={k:{x:v[x] for x in ('pair','evidence','roster')} for k,v in manifest['panels'].items()},
                              excludedGreekRows=manifest['excludedGreekRows'],greekPunctuation=manifest['greekPunctuation'],**confirmation),
            originalConfirmation=dict(changedCases=changed_original,audit=audit,**original))
    print(json.dumps(result,sort_keys=True,separators=(',',':')))


if __name__=='__main__':main()
