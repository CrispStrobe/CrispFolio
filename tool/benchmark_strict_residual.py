#!/usr/bin/env python3
"""Label-free, baseline-preserving multi-view residual rescue.

Qualification uses exact edge-set differences, not counts. Nothing here
changes runtime alignment or exposes source texts/embedding vectors.
"""
import argparse
from itertools import product
import json
from pathlib import Path

import numpy as np

from benchmark_parallel_robustness import balanced, flatten, metrics, normalized, read_inputs
from benchmark_tatoeba_retrieval import csls, digest, mutual
from benchmark_window_support import apply_policy, support

SCHEMA = 'strict-residual-v1'
SCHEMA2 = 'strict-residual-v2'
RULE = ('Only mutually supported residual edges; retain all baseline edges. '
        'Require no newly added false edge and no lost previously correct edge in each case. '
        'Select on examined panels only and validate fixed policy on separate panels. '
        'Scores are not calibrated and no reader promotion is implied.')


def gold_edges(a, b):
    return {(i, j) for i, x in enumerate(a) for j, y in enumerate(b) if x['ref'] == y['ref']}


def edge_delta(old, new, gold):
    """Strictly compare individual pairs, including incorrect-edge swaps."""
    return dict(lostCorrect=sorted((old & gold)-new),
                newWrong=sorted((new-gold)-old),
                addedCorrect=sorted((new & gold)-old),
                removedWrong=sorted((old-gold)-new))


def safe(delta):
    return not delta['lostCorrect'] and not delta['newWrong']


def margin(matrix, i, j):
    return float(min(matrix[i, j]-np.delete(matrix[i], j).max(),
                     matrix[i, j]-np.delete(matrix[:, j], i).max()))


def full_rank(matrix, i, j):
    # Worst ranks including ties; evaluate before removing used endpoints.
    return max(int((matrix[i] >= matrix[i, j]).sum()),
               int((matrix[:, j] >= matrix[i, j]).sum()))


def evidence(source, target, vectors):
    a, ag = flatten(source, vectors); b, bg = flatten(target, vectors)
    raw_windows = a @ b.T
    raw = balanced(raw_windows, ag, bg)
    baseline_score = csls(raw)
    base = mutual(baseline_score)
    # These are correlated score views, not independent neural models.
    scaled = csls(balanced(csls(raw_windows), ag, bg))
    centered = csls(balanced(normalized(a-a.mean(axis=0)) @ normalized(b-b.mean(axis=0)).T, ag, bg))
    local = csls(raw, k=3)
    views = (baseline_score, scaled, centered, local)
    ii = [i for i in range(len(ag)) if i not in {a for a, _ in base}]
    jj = [j for j in range(len(bg)) if j not in {b for _, b in base}]
    matches = [mutual(v) for v in views]
    consensus = matches[0] & matches[1] & matches[2]
    anchors = sum(raw[e] >= .76 and min(margin(v,*e) for v in views[:3]) > 0 for e in consensus)
    candidates = []
    if min(len(ii), len(jj)) >= 2:
        residual = [v[np.ix_(ii,jj)] for v in views]
        votes = [mutual(v) for v in residual]
        for x,y in sorted(set().union(*votes)):
            i,j = ii[x],jj[y]
            # Mutual votes are strict and measured on the residual matrix;
            # rank and raw floor retain the original absolute competitors.
            winning = [margin(r,x,y) for r,e in zip(residual,votes) if (x,y) in e]
            candidates.append(dict(edge=(i,j), raw=float(raw[i,j]),
                                   vote_count=len(winning), margin=min(winning),
                                   full_rank=full_rank(baseline_score,i,j),
                                   alternative=(x,y) in votes[1] and (x,y) in votes[2]))
    return base, anchors, len(ag), len(bg), candidates


def predict(ev, policy):
    base, anchors,n,m,candidates = ev
    if policy is None or anchors < policy['anchors'] or anchors/min(n,m) < policy['coverage']:
        return set(base)
    eligible = [r['edge'] for r in candidates
                if r['raw'] >= policy['floor'] and r['vote_count'] >= policy['votes']
                and r['margin'] > policy['margin'] and r['full_rank'] <= policy['rank']
                and (not policy['alternative'] or r['alternative'])]
    # Never choose arbitrarily between conflicting candidates, even when
    # the policy accepts only a subset of the four view votes.
    return set(base) | {(i,j) for i,j in eligible
                        if sum(i==x for x,y in eligible)==sum(j==y for x,y in eligible)==1}


def policies(generation=1):
    if generation == 2:
        return [dict(floor=floor,votes=votes,margin=gap,rank=rank,anchors=anchors,coverage=coverage,alternative=alt)
                for floor,votes,gap,rank,anchors,coverage,alt in product(
                    (.76,.80,.84,.88),(2,3,4),(0.,.005,.01,.02),(2,3,5),(2,3,4),(.25,.4,.5,.65,.75),(False,True))]
    return [dict(floor=floor,votes=votes,margin=gap,rank=rank,anchors=anchors,coverage=coverage,alternative=alt)
            for floor,votes,gap,rank,anchors,coverage,alt in product(
                (.70,.76,.80,.84,.88),(2,3,4),(0.,.005,.01,.02),(2,3,5),(2,3),(.0,.25),(False,True))]


def prepare_items(manifest, vectors, prior):
    result=[]
    for panel in manifest['panels']:
        for scenario,(a,b) in panel['cases'].items():
            ev=evidence(a,b,vectors)
            old=ev[0]
            prior_ev=support(a,b,vectors)
            if old != apply_policy(prior_ev,None):
                raise ValueError('Different reciprocal baseline')
            previous=apply_policy(prior_ev,prior)
            result.append((panel['id'],scenario,a,b,ev,gold_edges(a,b),previous))
    return result


def evaluate(items,policy,details=False):
    correct=wrong=gold=added=removed=lost=new_wrong=0
    records=[]
    for panel,scenario,a,b,ev,reference,previous in items:
        old=ev[0]; new=predict(ev,policy)
        d=edge_delta(old,new,reference)
        gold += len(reference);correct += len(new & reference);wrong += len(new-reference)
        added += len(d['addedCorrect']);removed += len(d['removedWrong']);lost += len(d['lostCorrect']);new_wrong += len(d['newWrong'])
        if details:
            pd=edge_delta(old,previous,reference)
            records.append(dict(panel=panel,scenario=scenario,baseline=metrics(a,b,old),
                                result=metrics(a,b,new),edgeChanges=d,prior=metrics(a,b,previous),
                                priorEdgeChanges=pd,priorExactSafe=safe(pd)))
    return dict(gold=gold,correct=correct,wrong=wrong,addedCorrect=added,removedWrong=removed,
                lostCorrect=lost,newWrong=new_wrong,safe=lost==new_wrong==0,
                **({'cases':records} if details else {}))


def choose(items,generation=1):
    best=None; best_key=None; eligible=0
    for p in policies(generation):
        r=evaluate(items,p)
        if not r['safe'] or r['addedCorrect']==0:
            continue
        eligible+=1
        key=(r['addedCorrect'],-r['wrong'])
        if best_key is None or key>best_key:
            best,best_key=p,key
    return best,eligible


def audit_panels(manifest):
    return [{k:v for k,v in p.items() if k!='cases'} for p in manifest['panels']]


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('mode',choices=('development','qualification'))
    p.add_argument('bundles',nargs='+',type=Path,help='Directories with original manifest, encoding and vectors.jsonl')
    p.add_argument('--prior',required=True,type=Path,help='Window-support development receipt')
    p.add_argument('--development-receipt',type=Path)
    p.add_argument('--generation',type=int,choices=(1,2),default=1)
    a=p.parse_args()
    schema=SCHEMA if a.generation==1 else SCHEMA2
    r=a.prior.read_bytes(); prior=json.loads(r)
    if prior['schema']!='parallel-window-support-v1' or prior['split']!='development':
        raise ValueError('Wrong prior receipt')
    items=[]; audits=[]; panels=[]
    for bundle in a.bundles:
        manifest,vectors,audit=read_inputs(bundle,bundle/'vectors.jsonl')
        if manifest['windowWidth']!=24 or manifest['maxWindowsPerUnit'] is not None:
            raise ValueError('Wrong full-window protocol')
        items.extend(prepare_items(manifest,vectors,prior['selected']))
        audits.append(audit);panels.extend(audit_panels(manifest))
    ids=[p['id'] for p in panels]
    if len(set(ids))!=len(ids):raise ValueError('Duplicate panel')
    if a.mode=='development':
        if a.development_receipt:raise ValueError('Unexpected frozen input')
        selected,count=choose(items,a.generation); frozen=None
    else:
        if not a.development_receipt:raise ValueError('Missing development receipt')
        raw=a.development_receipt.read_bytes(); dev=json.loads(raw); frozen=digest(raw)
        if (dev['schema']!=schema or dev['rule']!=RULE or dev['split']!='development' or
                dev['priorReceiptSha256']!=digest(r) or any(x in {p['id'] for p in dev['panels']} for x in ids) or
                any(x['encodingSha256']==y['encodingSha256'] for x in audits for y in dev['audits']) or
                (dev['selected'] is not None and dev['selected'] not in policies(a.generation))):
            raise ValueError('Wrong or overlapping frozen development receipt')
        # Bind common source witness IDs to selected references. Source text
        # disjointness across different Ugarit witnesses is checked by prep.
        previous_refs={(x['sha256'],ref) for p in dev['panels'] for x in p['inputs'] if x['url'].endswith(('.json','.xml','.zip')) for ref in p['selectedRefs']}
        if any((x['sha256'],ref) in previous_refs for p in panels for x in p['inputs'] if x['url'].endswith(('.json','.xml','.zip')) for ref in p['selectedRefs']):
            raise ValueError('Reused witness reference')
        selected,count=dev['selected'],None
    base=evaluate(items,None); result=evaluate(items,selected,True)
    qualified=bool(a.mode=='qualification' and selected and result['safe'] and result['addedCorrect']>0)
    receipt=dict(schema=schema,rule=RULE,split=a.mode,audits=audits,panels=panels,
                 priorReceiptSha256=digest(r),developmentReceiptSha256=frozen,gridSize=len(policies(a.generation)),
                 eligiblePolicies=count,selected=selected,baseline=base,result=result,
                 qualified=qualified,readerPromotion=False)
    print(json.dumps(receipt,indent=2,ensure_ascii=False))


if __name__=='__main__':
    main()
