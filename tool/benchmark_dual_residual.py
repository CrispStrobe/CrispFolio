#!/usr/bin/env python3
"""Independent lexical/second-checkpoint residual corroboration, offline.

Only full-pool reciprocal winners may corroborate a residual proposal. The
small encoder baseline is immutable; neither candidate labels nor ordering
are available to the scorer. Development selects by individual edge sets.
"""
import argparse
from itertools import product
import json
from pathlib import Path

import numpy as np

from benchmark_parallel_robustness import read_inputs, flatten, balanced, BASE, metrics
from benchmark_tatoeba_retrieval import csls, mutual, digest
from benchmark_strict_residual import edge_delta, safe, gold_edges, full_rank, margin, evidence
from semantic_lexical_corroboration import words, matrix
from prepare_lexical_corroboration import hash_json

SCHEMA='dual-lexical-residual-v1'
RULE=('Preserve all reciprocal E5-small links. Corroboration must be a strict full-pool reciprocal '
      'winner in an independently trained lexical association table and/or E5-base checkpoint; '
      'the latter shares a model family and is not independent training evidence. Exact edge-set '
      'safety on all development cases; freeze the best improving policy per family, then transfer '
      'without refit to new reference panels. No production promotion.')
FAMILIES=('lexical','checkpoint','intersection','either')


def load_tables(root):
    audit=json.loads((root/'training-audit.json').read_bytes())
    tables=json.loads((root/'tables.local.json').read_bytes())
    for pair,models in tables.items():
        for name,table in models.items():
            record=audit[pair][name] if pair=='ar-la' else audit[pair]
            if record['tableSha256']!=hash_json(table):raise ValueError('Lexical table digest mismatch')
            if any(not (0<v<=1) for row in table.values() for v in row.values()):raise ValueError('Invalid lexical weight')
    if set(tables)!={'ar-la','grc-eng','grc-la'} or set(tables['ar-la'])!={'bible','medieval'} or \
       any(set(tables[p])!={'annotated'} for p in ('grc-eng','grc-la')):
        raise ValueError('Unexpected lexical model roster')
    return tables,audit


def pooled(source,target,vectors):
    a,ag=flatten(source,vectors);b,bg=flatten(target,vectors)
    return balanced(a@b.T,ag,bg)


def score_case(source,target,vectors,base_vectors,strings,pair,tables):
    small=pooled(source,target,vectors);ss=csls(small);baseline=mutual(ss)
    ev=evidence(source,target,vectors)
    if baseline!=ev[0]:raise ValueError('Different reciprocal small baseline')
    _,anchors,n,m,_=ev
    lx={}
    langs=pair.split('-')
    for name,table in tables[pair].items():
        a=[words(' '.join(strings[i] for i in u['windows']),langs[0]) for u in source]
        b=[words(' '.join(strings[i] for i in u['windows']),langs[1]) for u in target]
        lm,counts=matrix(a,b,table)
        # A true candidate must win against *all* original endpoints, not
        # merely the remaining unlinked endpoints after baseline removal.
        lx[name]={e:(float(lm[e]),int(counts[e]),margin(lm,*e)) for e in mutual(lm)}
    base={}
    if base_vectors is not None:
        raw=pooled(source,target,base_vectors);bm=csls(raw)
        base={e:(float(raw[e]),margin(bm,*e)) for e in mutual(bm)}
    used_source={i for i,j in baseline};used_target={j for i,j in baseline}
    proposals=set(base).union(*(set(x) for x in lx.values()))
    candidates=[]
    for i,j in sorted(proposals):
        if i in used_source or j in used_target:continue
        candidates.append(dict(edge=(i,j),raw=float(small[i,j]),rank=full_rank(ss,i,j),
                               lexical=tuple(view[i,j] for view in lx.values() if (i,j) in view),
                               checkpoint=base.get((i,j))))
    return baseline,anchors,n,m,candidates


def predict(ev,policy):
    baseline,anchors,n,m,candidates=ev
    if policy is None or anchors<policy['anchors'] or anchors/min(n,m)<policy['coverage']:
        return set(baseline)
    eligible=[]
    for c in candidates:
        if c['raw']<policy['smallFloor'] or c['rank']>policy['rank']:continue
        lex=any(score>=policy['lexicalFloor'] and count>=policy['wordMatches'] and gap>policy['lexicalGap']
                for score,count,gap in c['lexical'])
        secondary=c['checkpoint'] is not None and c['checkpoint'][0]>=policy['baseFloor'] and c['checkpoint'][1]>policy['baseGap']
        use={'lexical':lex,'checkpoint':secondary,'intersection':lex and secondary,'either':lex or secondary}[policy['family']]
        if use:eligible.append(c['edge'])
    return set(baseline)|{(i,j) for i,j in eligible
                          if sum(i==x for x,y in eligible)==sum(j==y for x,y in eligible)==1}


def policies(family):
    if family not in FAMILIES:raise ValueError('Unknown policy family')
    lex=product((.0,.02,.04),(2,3,4),(0.,.005,.015)) if family!='checkpoint' else [(0.,2,0.)]
    sec=list(product((.65,.72,.78),(0.,.005,.015))) if family!='lexical' else [(0.,0.)]
    return [dict(family=family,smallFloor=sf,rank=r,anchors=a,coverage=c,lexicalFloor=lf,
                 wordMatches=w,lexicalGap=lg,baseFloor=bf,baseGap=bg)
            for (lf,w,lg),(bf,bg),sf,r,a,c in product(lex,sec,(.70,.76,.80,.84),(2,3,5),(2,3),(.0,.35))]


def prepare_items(manifest,vectors,base_vectors,strings,tables):
    rows=[]
    for panel in manifest['panels']:
        for scenario,(a,b) in panel['cases'].items():
            ev=score_case(a,b,vectors,base_vectors,strings,panel['pair'],tables)
            secondary=mutual(csls(pooled(a,b,base_vectors))) if base_vectors is not None else None
            rows.append((panel['id'],scenario,a,b,ev,gold_edges(a,b),secondary))
    return rows


def evaluate(items,policy,details=False):
    gold=correct=wrong=added=lost=newwrong=0;cases=[]
    for panel,scenario,a,b,ev,G,_ in items:
        old=ev[0];new=predict(ev,policy);d=edge_delta(old,new,G)
        gold+=len(G);correct+=len(new&G);wrong+=len(new-G);added+=len(d['addedCorrect']);lost+=len(d['lostCorrect']);newwrong+=len(d['newWrong'])
        if details:cases.append(dict(panel=panel,scenario=scenario,baseline=metrics(a,b,old),result=metrics(a,b,new),edgeChanges=d))
    return dict(gold=gold,correct=correct,wrong=wrong,addedCorrect=added,lostCorrect=lost,newWrong=newwrong,
                safe=lost==newwrong==0,**({'cases':cases} if details else {}))


def standalone_base(items):
    if any(secondary is None for *_,secondary in items):return None
    gold=correct=wrong=lost=newwrong=added=removed=0;panels={}
    for panel,scenario,a,b,ev,G,secondary in items:
        d=edge_delta(ev[0],secondary,G)
        row=dict(gold=len(G),correct=len(secondary&G),wrong=len(secondary-G),
                 lostCorrect=len(d['lostCorrect']),newWrong=len(d['newWrong']),
                 addedCorrect=len(d['addedCorrect']),removedWrong=len(d['removedWrong']))
        acc=panels.setdefault(panel,{k:0 for k in row})
        for k,v in row.items():acc[k]+=v
        gold+=row['gold'];correct+=row['correct'];wrong+=row['wrong'];lost+=row['lostCorrect'];newwrong+=row['newWrong'];added+=row['addedCorrect'];removed+=row['removedWrong']
    return dict(gold=gold,correct=correct,wrong=wrong,lostCorrect=lost,newWrong=newwrong,
                addedCorrect=added,removedWrong=removed,safe=lost==newwrong==0,panels=panels)


def choose(items,family):
    selected=None;best=-1;eligible=0
    for p in policies(family):
        r=evaluate(items,p)
        if r['safe'] and r['addedCorrect']>0:
            eligible+=1
            if r['addedCorrect']>best:selected=p;best=r['addedCorrect']
    return selected,eligible


def witness_refs(panels):
    return {(r['sha256'],ref) for p in panels for r in p['inputs'] if r['url'].endswith(('.json','.xml','.zip')) for ref in p['selectedRefs']}


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('mode',choices=('development','qualification'))
    p.add_argument('--bundle',nargs=2,action='append',required=True,metavar=('DIRECTORY','BASE_VECTOR_CACHE'))
    p.add_argument('--lexical',required=True,type=Path);p.add_argument('--families',nargs='+',choices=FAMILIES,default=list(FAMILIES))
    p.add_argument('--development-receipt',type=Path);a=p.parse_args()
    if len(set(a.families))!=len(a.families):raise ValueError('Duplicate family')
    tables,audit=load_tables(a.lexical);audit_sha=hash_json(audit);rows=[];panels=[];audits=[]
    for directory,base_cache in a.bundle:
        d=Path(directory);manifest,sv,sa=read_inputs(d,d/'vectors.jsonl')
        if sa['encodingSha256'] not in audit['queryExclusion']['inputSha256']:raise ValueError('Lexical training was not checked for exact query-text overlap')
        if manifest['windowWidth']!=24 or manifest['maxWindowsPerUnit'] is not None:raise ValueError('Wrong window protocol')
        if base_cache=='-':
            if a.families!=['lexical']:raise ValueError('Missing checkpoint cache')
            bv=None;ba=None
        else:
            bm,bv,ba=read_inputs(d,Path(base_cache),model=BASE)
            if bm!=manifest:raise ValueError('Different exact manifests')
        s=json.loads((d/'encoding.json').read_bytes());strings=list(dict.fromkeys(r[k] for r in s['pairs']['windows']['rows'] for k in ('source','target')))
        rows.extend(prepare_items(manifest,sv,bv,strings,tables));panels.extend({k:v for k,v in x.items() if k!='cases'} for x in manifest['panels'])
        audits.append(dict(small=sa,base=ba))
    if len({p['id'] for p in panels})!=len(panels):raise ValueError('Duplicate panel')
    if a.mode=='development':
        if a.development_receipt:raise ValueError('Unexpected frozen input')
        selected={};eligible={};frozen=None
        for f in a.families:selected[f],eligible[f]=choose(rows,f)
    else:
        if not a.development_receipt:raise ValueError('Missing frozen development receipt')
        raw=a.development_receipt.read_bytes();dev=json.loads(raw);frozen=digest(raw)
        if (dev['schema']!=SCHEMA or dev['rule']!=RULE or dev['split']!='development' or dev['lexicalAuditSha256']!=audit_sha or
            set(dev['selected'])!=set(a.families) or set(p['id'] for p in dev['panels'])&set(p['id'] for p in panels) or
            witness_refs(dev['panels'])&witness_refs(panels) or
            any(x['small']['encodingSha256']==y['small']['encodingSha256'] for x in audits for y in dev['audits'])):
            raise ValueError('Reused or invalid development receipt')
        selected=dev['selected'];eligible=None
        if any(s is not None and s not in policies(f) for f,s in selected.items()):raise ValueError('Wrong frozen selection')
    base=evaluate(rows,None);results={f:evaluate(rows,selected[f],True) for f in a.families}
    qualified={f:bool(a.mode=='qualification' and selected[f] is not None and results[f]['safe'] and results[f]['addedCorrect']>0) for f in a.families}
    print(json.dumps(dict(schema=SCHEMA,rule=RULE,split=a.mode,panels=panels,audits=audits,
                          lexicalAuditSha256=audit_sha,developmentReceiptSha256=frozen,
                          gridSize={f:len(policies(f)) for f in a.families},selected=selected,eligiblePolicies=eligible,
                          baseline=base,standaloneCheckpoint=standalone_base(rows),results=results,qualified=qualified,readerPromotion=False),ensure_ascii=False,indent=2))


if __name__=='__main__':main()
