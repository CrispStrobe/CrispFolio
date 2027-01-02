#!/usr/bin/env python3
"""Post-observation agreement of two frozen rules, then untouched confirmation.

No new grid or threshold fitting. The agreement was specified after seeing
third-roster failures, so that replay is explicitly not qualification.
Only the fourth roster can confirm it; exact new wrong/lost correct edge
counts are the promotion gate (research only).
"""
import argparse
import json
from pathlib import Path

from benchmark_dual_residual import (load_tables,prepare_items,predict,witness_refs,standalone_base)
from benchmark_parallel_robustness import read_inputs,BASE,metrics
from benchmark_strict_residual import edge_delta,safe
from benchmark_tatoeba_retrieval import digest
from prepare_lexical_corroboration import queried_texts,biblical_pairs,medieval_pairs,hash_json
from prepare_dual_residual import load_ugarit,examined_ids
from prepare_strict_residual import PRIOR,norm

RULE='Intersection of the separately frozen lexical-only and checkpoint-only predictions, with unchanged baseline. No refit; post-observation replay on roster three is not qualification. Fourth roster must introduce zero wrong edges, lose zero prior correct edges, and add at least one correct edge.'


def training_overlap(ugarit,bible,alcorpus,previous_bundles,new_bundle,audit):
    digests=sorted(digest((p/'encoding.json').read_bytes()) for p in previous_bundles)
    if digests!=audit['queryExclusion']['inputSha256']:raise ValueError('Wrong original query exclusion inputs')
    old=queried_texts(previous_bundles);new=queried_texts([new_bundle])
    if len(old)!=audit['queryExclusion']['normalizedUnits']:raise ValueError('Wrong original exclusion census')
    data=load_ugarit(ugarit);ids,_=examined_ids(data,PRIOR)
    training=[]
    for lang,ii in ids.items():
        training.extend((data[lang][i]['grc'],data[lang][i][lang],None) for i in ii)
    training.extend(biblical_pairs(bible)[0]);training.extend(medieval_pairs(alcorpus,ugarit)[0])
    seen={norm(x) for r in training if not ({norm(r[0]),norm(r[1])}&old) for x in r[:2]}
    overlap=len(seen&new);prior=len(old&new)
    if overlap or prior:raise ValueError('Confirmation overlaps original training or query text')
    return dict(encoderInputSha256=digest((new_bundle/'encoding.json').read_bytes()),queryUnits=len(new),
                trainingOverlap=overlap,priorQueryOverlap=prior,originalInputSha256=digests,
                trainingAuditSha256=hash_json(audit))


def agreement(ev,lexical,checkpoint):
    return predict(ev,lexical)&predict(ev,checkpoint)


def evaluate(rows,lexical,checkpoint):
    correct=wrong=gold=added=lost=new_wrong=0;cases=[]
    for panel,scenario,a,b,ev,G,_ in rows:
        old=ev[0];new=agreement(ev,lexical,checkpoint);d=edge_delta(old,new,G)
        gold+=len(G);correct+=len(new&G);wrong+=len(new-G);added+=len(d['addedCorrect']);lost+=len(d['lostCorrect']);new_wrong+=len(d['newWrong'])
        cases.append(dict(panel=panel,scenario=scenario,baseline=metrics(a,b,old),result=metrics(a,b,new),edgeChanges=d))
    return dict(gold=gold,correct=correct,wrong=wrong,addedCorrect=added,lostCorrect=lost,newWrong=new_wrong,
                safe=lost==new_wrong==0,cases=cases)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('bundle',type=Path);p.add_argument('--lexical',required=True,type=Path)
    p.add_argument('--development-receipt',required=True,type=Path);p.add_argument('--third-receipt',required=True,type=Path)
    p.add_argument('--ugarit',required=True,type=Path);p.add_argument('--bible',required=True,type=Path);p.add_argument('--alcorpus',required=True,type=Path)
    p.add_argument('--previous-bundles',required=True,nargs='+',type=Path)
    a=p.parse_args();tables,audit=load_tables(a.lexical)
    devraw=a.development_receipt.read_bytes();thirdraw=a.third_receipt.read_bytes();dev,third=map(json.loads,(devraw,thirdraw))
    if (dev['schema']!='dual-lexical-residual-v1' or dev['split']!='development' or third['split']!='qualification' or
        third['developmentReceiptSha256']!=digest(devraw) or dev['selected']!=third['selected'] or
        dev['lexicalAuditSha256']!=hash_json(audit) or third['lexicalAuditSha256']!=hash_json(audit)):
        raise ValueError('Wrong frozen evidence')
    policies={f:dev['selected'][f] for f in ('lexical','checkpoint')}
    if not all(policies.values()):raise ValueError('Cannot agree without two frozen choices')
    # Replay the intersection of exact additions on the observed third
    # roster directly from verified receipts. Neither policy removes a
    # baseline edge, so common added edges fully determine the replay.
    l=third['results']['lexical']['cases'];q=third['results']['checkpoint']['cases'];replay=[]
    if len(l)!=len(q):raise ValueError('Different third-roster cases')
    for x,y in zip(l,q):
        if (x['panel'],x['scenario'],x['baseline'])!=(y['panel'],y['scenario'],y['baseline']):raise ValueError('Different baseline')
        if any(c['edgeChanges']['lostCorrect'] or c['edgeChanges']['removedWrong'] for c in (x,y)):raise ValueError('Non-additive frozen result')
        dx,dy=x['edgeChanges'],y['edgeChanges']
        replay.append(dict(panel=x['panel'],scenario=x['scenario'],
              addedCorrect=sorted(set(map(tuple,dx['addedCorrect']))&set(map(tuple,dy['addedCorrect']))),
              newWrong=sorted(set(map(tuple,dx['newWrong']))&set(map(tuple,dy['newWrong'])))))
    replay_summary=dict(addedCorrect=sum(len(c['addedCorrect']) for c in replay),newWrong=sum(len(c['newWrong']) for c in replay),lostCorrect=0)
    provenance=training_overlap(a.ugarit,a.bible,a.alcorpus,a.previous_bundles,a.bundle,audit)
    manifest,sv,sa=read_inputs(a.bundle,a.bundle/'vectors.jsonl');m,bv,ba=read_inputs(a.bundle,a.bundle/'base.jsonl',model=BASE)
    if m!=manifest or manifest['maxWindowsPerUnit'] is not None or manifest['windowWidth']!=24:raise ValueError('Wrong confirmation vector protocol')
    panels=[{k:v for k,v in x.items() if k!='cases'} for x in manifest['panels']]
    if (set(p['id'] for p in panels)&set(p['id'] for p in dev['panels']+third['panels']) or
        witness_refs(panels)&witness_refs(dev['panels']+third['panels'])):raise ValueError('Reused confirmation reference')
    s=json.loads((a.bundle/'encoding.json').read_bytes());strings=list(dict.fromkeys(r[k] for r in s['pairs']['windows']['rows'] for k in ('source','target')))
    rows=prepare_items(manifest,sv,bv,strings,tables);result=evaluate(rows,**policies)
    print(json.dumps(dict(schema='dual-frozen-agreement-confirmation-v1',rule=RULE,developmentReceiptSha256=digest(devraw),
                          thirdReceiptSha256=digest(thirdraw),selected=policies,postObservationReplay=replay_summary,
                          lexicalOverlapAudit=provenance,audits=dict(small=sa,base=ba),panels=panels,
                          standaloneCheckpoint=standalone_base(rows),result=result,
                          qualified=result['safe'] and result['addedCorrect']>0,readerPromotion=False),ensure_ascii=False,indent=2))


if __name__=='__main__':main()
