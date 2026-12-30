"""Frozen lexical + semantic qualification on untouched historical works.

Training and selection use only the seven previously examined work panels.
For every case, exclude *both* source/target author families from lexical
induction; confirmation excludes its author families as well. Gold edges
are retained separately for measurement, including actual natural overlaps.
"""
import argparse
from functools import lru_cache
import json
from pathlib import Path

import numpy as np

from benchmark_tatoeba_retrieval import MODEL,digest,json_bytes
from benchmark_short_boundary_consensus import load_vectors
from benchmark_paired_historical import one_by_one,merged,edge_delta,safe
from benchmark_paragraph_splits import metrics,totals
from semantic_lexical_corroboration import tokens,induce,evidence,candidate_features,predict,grid,expanded_grid

ROOT=Path(__file__).parent.parent/'docs'/'benchmarks'
RULE=('Cross-author held-out lexical induction: train binary, reciprocal ranked lexical associations '
      'only on examined seven historical works, with at least three unit cooccurrences across two '
      'works; exclude both active authors in every scenario. Add only lexical-corroborated semantic '
      'blocks, isolated residual singles, or one partial crossing between two shared diagonal anchors; '
      'strict outside lexical competition and no positional IDs. Choose maximum exact correct '
      'increment with zero newly wrong or lost correct in every development scenario; freeze before '
      'checking three new works including real manuscript/editorial paragraph overlap. No reader promotion.')
AUTHOR={'albumasar-conjunctions-ii':'albumasar','avic-qualities-i':'avic','gazali-metaphysics-divisions':'gazali',
 'aristotle-parts-xiii':'aristotle','avic-de-caelo':'avic','albucasis-chirurgia-i':'albucasis',
 'ibn-tumart-union':'ibntumart','kindi-sleep-natural':'kindi','avic-anima-early':'avic','aristotle-posterior-i':'aristotle',
 'alcabitius-prior':'alcabitius','plants-prior':'nicolaus','albumasar-prior':'albumasar','meteorology-prior':'aristotle',
 'zahel-prior':'zahel','albat-prior':'albat','causis-prior':'ps-aristotle'}


def load(stage,root):
    p=ROOT/f'lexical-historical-{stage}-audit.json';audit=json.loads(p.read_bytes())
    enc=(root/'encoding.json').read_bytes();units=(root/'units.json').read_bytes()
    if digest(enc)!=audit['manifestSha256'] or digest(units)!=audit['unitsSha256']:
        raise ValueError('Inputs differ from frozen source audit')
    rows=json.loads(enc)['pairs']['windows']['rows'];strings=[r['source'] for r in rows]
    if len(set(strings))!=len(strings) or len(strings)!=audit['uniqueWindows'] or any(r['target']!=r['source'] for r in rows):
        raise ValueError('Invalid windows')
    data=json.loads(units)
    if set(data)!=set(audit['panels']):raise ValueError('Unexpected cohort')
    for name,sides in data.items():
        panel=audit['panels'][name]
        if set(sides)!={'ar','la'}:raise ValueError('Unexpected languages')
        for lang,index in [('ar',0),('la',1)]:
            if [r['id'] for r in sides[lang]]!=panel['sourceIds' if lang=='ar' else 'targetIds']:
                raise ValueError('Unexpected unit identifiers')
            for row in sides[lang]:
                refs={f'{i}:{j}' for i,j in panel['referenceEdges'] if (i,j)[index]==row['id']}
                if not refs or refs!=set(row['refs']) or not row['text'].strip():raise ValueError('Unexpected reference edges')
                row['refs']=frozenset(row['refs']);row['terms']=tokens(row['text'],lang)
    return data,strings,enc,dict(sourceAuditSha256=digest(p.read_bytes()),manifestSha256=digest(enc),
              unitsSha256=digest(units),uniqueWindows=len(strings))


def cached_dev_vectors(paths):
    vals={};audits=[]
    for path in paths:
        raw=(path/'encoding.json').read_bytes();strings=[r['source'] for r in json.loads(raw)['pairs']['windows']['rows']]
        new,sha=load_vectors(path/'vectors.jsonl',raw,strings)
        for t,v in new.items():
            if t in vals and not np.array_equal(vals[t],v):raise ValueError('Conflicting vector cache')
            vals[t]=v
        audits.append(dict(manifestSha256=digest(raw),vectorSha256=sha,uniqueWindows=len(strings)))
    return vals,audits


def materialize(data,values,strings):
    if set(values)!=set(strings):raise ValueError('Cache does not cover exactly expected windows')
    for sides in data.values():
        for rows in sides.values():
            for r in rows:
                for v in ('raw','norm'):r[v]=np.stack([values[x] for x in r[v]])


def scenarios(panels):
    for name,v in panels.items():
        a=list(range(len(v['ar'])));b=list(range(len(v['la'])));x,y=one_by_one(a),one_by_one(b)
        for label,ii,jj in (
            ('intact',x,y),('sourceInitialOmission',x[1:],y),('targetInitialOmission',x,y[1:]),
            ('sourceTerminalOmission',x[:-1],y),('targetTerminalOmission',x,y[:-1]),
            ('internalSource',one_by_one(i for i in a if i%3!=1),y),
            ('internalTarget',x,one_by_one(j for j in b if j%3!=1)),
            ('bothStaggered',one_by_one(i for i in a if i%3!=1),one_by_one(j for j in b if j%3!=2)),
            ('disjointForward',x[:len(a)//2],y[-(len(b)//2):]),('disjointReverse',x[-(len(a)//2):],y[:len(b)//2]),
            ('reverseTarget',x,y[::-1]),('permuteSource',x[::2]+x[1::2],y),
            ('sourceMerges',merged(a,0),y),('targetMerges',x,merged(b,1)),
            ('sourceMergeTargetOmission',merged(a,0),one_by_one(j for j in b if j%3!=2)),
            ('targetMergeSourceOmission',one_by_one(i for i in a if i%3!=1),merged(b,0))):
            if min(len(ii),len(jj))>=2:yield name+'/'+label,name,name,ii,jj
    for a in panels:
        for b in panels:
            if a!=b:yield 'cross/'+a+'/'+b,a,b,one_by_one(range(len(panels[a]['ar']))),one_by_one(range(len(panels[b]['la'])))


def select(rows,idxs,panel):
    return [dict(refs=frozenset((panel,r) for i in ix for r in rows[i]['refs']),
            terms=frozenset().union(*(rows[i]['terms'] for i in ix)),
            raw=np.vstack([rows[i]['raw'] for i in ix]),norm=np.vstack([rows[i]['norm'] for i in ix])) for ix in idxs]


def lexical_training_rows(training,prior=None):
    rows=[]
    for w,sides in training.items():
        a,b=sides['ar'],sides['la']
        # Training panels are audited 1:1 only; explicitly reject any other
        # map rather than silently treating equal indices as correspondence.
        lookup={r['refs']:r['terms'] for r in b}
        if len(lookup)!=len(a) or len(b)!=len(a) or any(len(r['refs'])!=1 or r['refs'] not in lookup for r in a):
            raise ValueError('Training source is not exact 1:1 structural gold')
        rows.extend((w,r['terms'],lookup[r['refs']]) for r in a)
    if prior is not None:
        for w,record in prior.items():
            if w in training or record['author']!=AUTHOR[w]:raise ValueError('Unexpected prior training author')
            rows.extend((w,tokens(r['ar'],'ar'),tokens(r['la'],'la')) for r in record['rows'])
    return rows


def train_lexicon(rows,excluded,expanded):
    lex=induce(((w,a,b) for w,a,b in rows if AUTHOR[w] not in excluded),**({'min_docs':4,'min_works':3} if expanded else {}))
    if any(AUTHOR[w] in excluded for w in lex.train_works):raise AssertionError('Author overlap')
    return lex


def prepare_cases(panels,training,prior=None):
    rows=lexical_training_rows(training,prior)
    @lru_cache(None)
    def lexicon(excluded):
        return train_lexicon(rows,excluded,prior is not None)
    cases={};folds={}
    for name,a,b,ii,jj in scenarios(panels):
        excluded=tuple(sorted({AUTHOR[a],AUTHOR[b]}));lex=lexicon(excluded)
        key='+'.join(excluded)
        folds[key]=dict(trainWorks=list(lex.train_works),trainUnits=lex.train_units,lexicalPairs=len(lex.pairs),
            lexiconSha256=digest(json_bytes(lex.pairs)))
        x=select(panels[a]['ar'],ii,a);y=select(panels[b]['la'],jj,b)
        ev=evidence([r['terms'] for r in x],[r['terms'] for r in y],lex)
        feat=candidate_features([r['raw'] for r in x],[r['raw'] for r in y],[r['norm'] for r in x],[r['norm'] for r in y])
        left=[(r['refs'],r['raw']) for r in x];right=[(r['refs'],r['raw']) for r in y]
        gold={(i,j) for i,(r,_) in enumerate(left) for j,(s,_) in enumerate(right) if r&s}
        cases[name]=(left,right,gold,feat,ev)
    return cases,folds


def prediction(c,p):return predict(*c[3],c[4],p)


def choose(cases,options):
    chosen=None;gain=0;eligible=0;outcomes={}
    for p in options:
        result=tuple(frozenset(prediction(c,p)) for c in cases.values())
        if result not in outcomes:
            ds=[edge_delta(c[3][0],r,c[2]) for c,r in zip(cases.values(),result)]
            outcomes[result]=(all(safe(d) for d in ds),sum(d['addedCorrect'] for d in ds))
        passed,g=outcomes[result]
        if passed:
            eligible+=1
            if g>gain:chosen=p;gain=g
    return chosen,eligible,len(outcomes)


def report(cases,pol):
    rows={};base={};new={};deltas=[]
    for name,c in cases.items():
        prev=c[3][0];out=prediction(c,pol);base[name]=metrics(prev,c[0],c[1]);new[name]=metrics(out,c[0],c[1])
        d=edge_delta(prev,out,c[2]);deltas.append(d)
        rows[name]=dict(raw=base[name],lexical=new[name],delta=d,addedEdges=sorted(out-prev),
            semanticBlocks=len(c[3][1]),residualSingles=len(c[3][2]),partialCrosses=len(c[3][3]),
            lexicalSupportedEdges=int((c[4].count>0).sum()),exclusiveSupportedEdges=int((c[4].exclusive>0).sum()))
    return dict(raw=totals(base),lexical=totals(new),exactDelta={k:sum(d[k] for d in deltas) for k in deltas[0]},
                exactSafe=all(safe(d) for d in deltas),cases=rows)


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('stage',choices=['dev','fresh']);p.add_argument('dev',type=Path)
    p.add_argument('--dev-vector-roots',type=Path,nargs=2,required=True);p.add_argument('--fresh',type=Path)
    p.add_argument('--prior-training',type=Path);p.add_argument('--small-development-receipt',type=Path);
    p.add_argument('--development-receipt',type=Path);p.add_argument('--development-sha256');a=p.parse_args()
    training,strings,enc,dev_audit=load('dev',a.dev)
    vv,va=cached_dev_vectors(a.dev_vector_roots);materialize(training,vv,strings)
    dev_audit.update(vectorCaches=va,modelSha256=MODEL,truncatedVectors=0)
    prior=None;options=grid();common=dict(rule=RULE,gridSize=len(options),devAudit=dev_audit,
        frozenFreshAuditSha256=digest((ROOT/'lexical-historical-fresh-audit.json').read_bytes()))
    if a.prior_training:
        if not a.small_development_receipt: p.error('Expanded training needs failed small-development receipt')
        small=a.small_development_receipt.read_bytes();s=json.loads(small)
        if s['stage']!='dev' or s['selected'] is not None or any(s.get(k)!=v for k,v in common.items()):raise ValueError('Unexpected small-development outcome')
        raw=a.prior_training.read_bytes();audit=(ROOT/'lexical-historical-prior-training-audit.json').read_bytes();ad=json.loads(audit)
        if digest(raw)!=ad['unitsSha256']:raise ValueError('Prior training cache differs from source audit')
        prior=json.loads(raw)
        if set(prior)!=set(ad['works']) or any(len(r['rows'])!=ad['works'][w]['units'] for w,r in prior.items()):raise ValueError('Unexpected prior training census')
        options=expanded_grid();common.update(rule=RULE+' Expanded experiment after small-development abstention: add 166 prior audited units, require at least four cooccurrences across three works, stronger lexical support and touching splits.',gridSize=len(options),priorTrainingAuditSha256=digest(audit),priorTrainingUnitsSha256=digest(raw),smallDevelopmentReceiptSha256=digest(small))
    elif a.small_development_receipt:p.error('Unexpected small-development receipt')
    if a.stage=='dev':
        if a.fresh or a.development_receipt or a.development_sha256:p.error('Development cannot access fresh score cache')
        cases,folds=prepare_cases(training,training,prior);selected,eligible,outcomes=choose(cases,options)
        extra=dict(eligible=eligible,distinctOutcomes=outcomes)
    else:
        if not a.fresh or not a.development_receipt or not a.development_sha256:p.error('Need exact frozen development receipt')
        raw=a.development_receipt.read_bytes();d=json.loads(raw)
        if digest(raw)!=a.development_sha256 or d['stage']!='dev' or any(d.get(k)!=v for k,v in common.items()) or not d['result']['exactSafe'] or d['selected'] not in [None,*options]:
            raise ValueError('Unverified frozen receipt')
        selected=d['selected'];panels,strings,enc,audit=load('fresh',a.fresh)
        if set(panels)&set(training):raise ValueError('Fresh work overlaps training')
        values,sha=load_vectors(a.fresh/'vectors.jsonl',enc,strings);materialize(panels,values,strings)
        cases,folds=prepare_cases(panels,training,prior)
        extra=dict(freshAudit={**audit,'vectorSha256':sha,'modelSha256':MODEL,'truncatedVectors':0},developmentReceiptSha256=digest(raw))
    result=report(cases,selected)
    print(json_bytes(dict(stage=a.stage,**common,**extra,folds=folds,caseCount=len(cases),selected=selected,result=result,
        qualified=a.stage=='fresh' and result['exactSafe'] and result['exactDelta']['addedCorrect']>0,readerPromotion=False)).decode())

if __name__=='__main__':main()
