"""Audit scope-aware reject-only projections from exact parent-global receipts.

This is a post-observation safety ablation, not a new held-out selection.
All complete-panel cases use exact already-scored reject-only edge deltas.
Clipped, dropped and reordered cases retain the exact original predictions.
No scores, labels or retuning enter this projection.
"""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path


def complete_ordered(case):
    scenario=case.rsplit('/',1)[-1]
    return scenario in ('intact','mixed','all-absent') or scenario.startswith('absent-')


def project(stage):
    totals=defaultdict(lambda:defaultdict(lambda:defaultdict(Counter)))
    cases={}
    for key,row in stage['cases'].items():
        eligible=complete_ordered(key)
        methods={}
        for rule in ('small','either'):
            for own in ('skip','hybrid','overlap'):
                if own not in row['methods']:continue
                source=rule+'-'+own if eligible else own
                m=dict(row['methods'][source])
                if not eligible and own not in m:
                    # Base method may originally have been audited only
                    # against another comparator. Self-comparison is exact:
                    # retain totals and clear every edge delta.
                    m[own]={k:[] if isinstance(v,list) else v for k,v in m['skip'].items()}
                m={k:v for k,v in m.items() if k in (own,'skip')}
                if own not in m:raise ValueError('Missing own-comparator audit')
                # All audited outputs are exact identity projections. The
                # skip and hybrid baselines are respected independently.
                name=rule+'-scope-'+own
                methods[name]=m
                for baseline,d in m.items():
                    total=totals[row['pair']][name][baseline]
                    total.update({k:len(v) if isinstance(v,list) else v for k,v in d.items()})
                    total.update(cases=1,eligibleCases=int(eligible),
                                 unsafeCases=int(any(d[k] for k in ('newWrong','newUnknown','lostCorrect'))))
        cases[key]=dict(pair=row['pair'],completeOrdered=eligible,methods=methods)
    return dict(summary=totals,cases=cases)


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('receipt',type=Path);args=p.parse_args()
    r=json.loads(args.receipt.read_bytes())
    print(json.dumps(dict(schema='parent-global-scope-v1',policy='post-observation: gate only caller-verified complete ordered parents',
                          qualification={k:project(v) for k,v in r['qualification'].items()}),sort_keys=True,separators=(',',':')))


if __name__=='__main__':main()
