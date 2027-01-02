#!/usr/bin/env python3
"""Re-audit the frozen #291 policies with exact individual-edge set differences.

Legacy aggregate receipts are preserved, and no policy is refitted.
"""
import argparse
import json
from pathlib import Path

from benchmark_parallel_robustness import read_inputs
from benchmark_strict_residual import edge_delta, gold_edges, safe
from benchmark_window_support import support, apply_policy
from benchmark_window_splits import routed_evidence, fixed_predictions, hybrid, split_scenarios
from benchmark_tatoeba_retrieval import digest


def summarize(rows):
    return dict(cases=len(rows), passed=all(safe(r['edgeChanges']) for r in rows),
                **{k:sum(len(r['edgeChanges'][k]) for r in rows)
                   for k in ('lostCorrect','newWrong','addedCorrect','removedWrong')},
                violations=[r for r in rows if not safe(r['edgeChanges'])])


def split_gold(a,b):
    return {(i,j) for i,(r,_) in enumerate(a) for j,(s,_) in enumerate(b) if r&s}


def replay(bundle, prior, split_policy):
    manifest,vectors,audit=read_inputs(bundle,bundle/'vectors.jsonl')
    output={k:[] for k in ('directional_vs_baseline','raw_split_vs_baseline','hybrid_vs_baseline','hybrid_vs_raw')}
    for panel in manifest['panels']:
        name=panel['id']
        def record(key,scenario,old,new,gold):
            output[key].append(dict(panel=name,scenario=scenario,edgeChanges=edge_delta(old,new,gold)))
        for scenario,(a,b) in panel['cases'].items():
            ev=support(a,b,vectors)
            record('directional_vs_baseline',scenario,apply_policy(ev,None),apply_policy(ev,prior['selected']),gold_edges(a,b))
        if 'independent' in panel['labelKind']:
            continue
        def side(units):
            return [(frozenset([u['ref']]),vectors[u['windows']]) for u in units]
        if 'intact' in panel['cases']:
            a,b=map(side,panel['cases']['intact']); cases=split_scenarios(a,b)
        else:
            a,b=map(side,panel['cases']['cross-work']);cases=[('cross-work',a,b)]
        for scenario,a,b in cases:
            ev=routed_evidence(a,b)
            fixed,gates=fixed_predictions(ev,split_policy['policy'])
            h=hybrid(ev,fixed,gates,split_policy['policy'],split_policy['selected'])
            gold=split_gold(a,b)
            record('raw_split_vs_baseline',scenario,fixed['baseline'],fixed['raw'],gold)
            record('hybrid_vs_baseline',scenario,fixed['baseline'],h,gold)
            record('hybrid_vs_raw',scenario,fixed['raw'],h,gold)
    return dict(audit=audit,panels=[p['id'] for p in manifest['panels']],
                results={k:summarize(v) for k,v in output.items() if v})


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('bundles',nargs='+',type=Path)
    p.add_argument('--directional-receipt',required=True,type=Path)
    p.add_argument('--split-receipt',required=True,type=Path)
    a=p.parse_args()
    r,s=a.directional_receipt.read_bytes(),a.split_receipt.read_bytes()
    prior,split=json.loads(r),json.loads(s)
    if (prior['schema']!='parallel-window-support-v1' or split['schema']!='parallel-window-splits-v1' or
            prior['split']!='development' or split['split']!='development'):
        raise ValueError('Frozen development receipts required')
    print(json.dumps(dict(schema='window-exact-edge-replay-v1',directionalReceiptSha256=digest(r),
                          splitReceiptSha256=digest(s),readerPromotion=False,
                          bundles=[replay(b,prior,split) for b in a.bundles]),indent=2))


if __name__=='__main__':main()
