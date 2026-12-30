"""Independent MiniLM/lexical corroboration of frozen ALIBI E5 leaf additions.

Select vetoes on Perrault and deterministic development stresses only. The
previous three qualification witnesses are a replay, not blind evidence.
The baseline is never removed or re-ranked. Optional local vector caches are
keyed by exact input/model digests; no vectors or learned table in receipts.
"""
import argparse
from collections import Counter, defaultdict
from itertools import product
import json
from pathlib import Path
import time

import numpy as np

from benchmark_alibi_semantic_residual import (
    REVISION, MODEL_PINS, DEVELOPMENT, QUALIFICATION, digest, encode, strict,
    proposed, proposal_features, load_work,
)
from benchmark_alibi_natural_leaves import (
    BASE, load_leaves, all_views, make_cases, report as original_report,
)
from benchmark_ces_lexical_residual import norm, require
from semantic_parent_evidence import order_evidence

MINILM_REVISION = 'e8f8c211226b894fcb81acc59f3b34ba3efd5f42'
MINILM_PINS = {
    'tokenizer.json': '2c3387be76557bd40970cec13153b3bbf80407865484b209e655e5e4729076b8',
    'onnx/model_quint8_avx2.onnx': '98a01d88b7de996cdea58c32ca71208c09968d143798814b2ea09d3439dc334f',
    'sentence_bert_config.json': '70f4448f31320443fe3557cacea5abf2dcc4915dda8c80646bec9f3bb0aa5a1f',
    '1_Pooling/config.json': '4be450dde3b0273bb9787637cfbd28fe04a7ba6ab9d36ac48e92b11e350ffc23',
}
ORIGINAL = (3,.1,.84,.01,.015)
# Parent order gates adapt the previously frozen .10 coverage / .05 tail
# rule to raw phrase and context matrices, and a distinct MiniLM model.
# Parent acceptance is independent of the candidate leaf identity.
GRID = tuple(product(('e5','either','both'),(.25,.40,.55,.70),(0.,.02,.05,.10), (False,True)))


def verify_pins(model,pins):
    for p,h in pins.items():
        require(digest((model/p).read_bytes())==h,'Model fingerprint differs: '+p)


def encode_minilm(strings,model,threads=4,batch=32):
    import onnxruntime as ort
    from tokenizers import Tokenizer
    verify_pins(model,MINILM_PINS)
    t=Tokenizer.from_file(str(model/'tokenizer.json'));t.no_truncation()
    t.enable_padding(pad_id=t.token_to_id('<pad>'),pad_token='<pad>')
    so=ort.SessionOptions();so.intra_op_num_threads=threads;so.inter_op_num_threads=1
    session=ort.InferenceSession(str(model/'onnx/model_quint8_avx2.onnx'),sess_options=so,providers=['CPUExecutionProvider'])
    a=np.zeros((len(strings),384),dtype=np.float64);max_tokens=0;skips=0
    for lo in range(0,len(strings),batch):
        enc=t.encode_batch(strings[lo:lo+batch]);lens=[sum(e.attention_mask) for e in enc]
        max_tokens=max(max_tokens,max(lens));keep=[i for i,n in enumerate(lens) if n<=128]
        skips+=len(lens)-len(keep)
        if not keep:continue
        # No truncation: take the full unpadded encoded sequence, then pad
        # only within the retained batch. Overlength rows abstain entirely.
        length=max(lens[i] for i in keep)
        ids=np.asarray([enc[i].ids[:length] for i in keep],dtype=np.int64)
        mask=np.asarray([enc[i].attention_mask[:length] for i in keep],dtype=np.int64)
        out=session.run(['last_hidden_state'],dict(input_ids=ids,attention_mask=mask,token_type_ids=np.zeros_like(ids)))[0]
        v=(out*mask[:,:,None]).sum(1)/mask.sum(1)[:,None];v=v/np.linalg.norm(v,axis=1)[:,None]
        a[np.asarray(keep)+lo]=v
    require(np.isfinite(a).all(),'Invalid MiniLM vectors')
    return a,dict(count=len(strings),skippedOverlength=skips,maxTokens=max_tokens,runtime=ort.__version__,
                  inputSha256=digest(json.dumps(strings,ensure_ascii=False,separators=(',',':')).encode()),
                  vectorSha256=digest(a.astype('<f8').tobytes()))


def _encode_bucketed(strings,model,pins,prefix,max_length,model_file,threads):
    """Length buckets avoid padding short inputs up to unrelated long ones.

    This is a separate recorded inference batching protocol for new corpora;
    it does not change the text, prompts, model or score thresholds.
    """
    import onnxruntime as ort
    from tokenizers import Tokenizer
    verify_pins(model,pins)
    t=Tokenizer.from_file(str(model/'tokenizer.json'));t.no_truncation();t.no_padding()
    encoded=t.encode_batch([prefix+s for s in strings]);lens=[len(x.ids) for x in encoded]
    pad=t.token_to_id('<pad>');require(pad is not None,'Missing padding token')
    so=ort.SessionOptions();so.intra_op_num_threads=threads;so.inter_op_num_threads=1
    session=ort.InferenceSession(str(model/model_file),sess_options=so,providers=['CPUExecutionProvider'])
    order=sorted((i for i,n in enumerate(lens) if n<=max_length),key=lambda i:(lens[i],i))
    if max_length==512:require(len(order)==len(strings),'Overlength E5 input; no truncation')
    a=np.zeros((len(strings),384),dtype=np.float64);lo=0
    while lo<len(order):
        size=min(24,max(1,2048//max(1,lens[order[lo]])))
        indices=order[lo:lo+size];length=max(lens[i] for i in indices)
        ids=np.full((len(indices),length),pad,dtype=np.int64);mask=np.zeros_like(ids)
        for k,i in enumerate(indices):ids[k,:lens[i]]=encoded[i].ids;mask[k,:lens[i]]=1
        out=session.run(['last_hidden_state'],dict(input_ids=ids,attention_mask=mask,token_type_ids=np.zeros_like(ids)))[0]
        v=(out*mask[:,:,None]).sum(1)/mask.sum(1)[:,None];a[indices]=v/np.linalg.norm(v,axis=1)[:,None]
        lo+=len(indices)
    require(np.isfinite(a).all(),'Invalid bucketed vector')
    return a,dict(count=len(strings),skippedOverlength=len(strings)-len(order),maxTokens=max(lens),runtime=ort.__version__,
                  batching='stable-length-buckets-2048-token-budget-v1',
                  inputSha256=digest(json.dumps(strings,ensure_ascii=False,separators=(',',':')).encode()),
                  vectorSha256=digest(a.astype('<f8').tobytes()))


def encode_e5_bucketed(strings,model,threads=4):
    return _encode_bucketed(strings,model,MODEL_PINS,'passage: ',512,'onnx/model_quantized.onnx',threads)


def encode_minilm_bucketed(strings,model,threads=4):
    return _encode_bucketed(strings,model,MINILM_PINS,'',128,'onnx/model_quint8_avx2.onnx',threads)


def cached(strings,model,pins,encoder,cache,threads):
    verify_pins(model,pins)
    input_sha=digest(json.dumps(strings,ensure_ascii=False,separators=(',',':')).encode())
    identity=dict(input=input_sha,pins=pins)
    if encoder.__name__.endswith('_bucketed'):identity['batching']='stable-length-buckets-2048-token-budget-v1'
    key=digest(json.dumps(identity,sort_keys=True).encode())
    path=cache/(key+'.npz'); cache.mkdir(parents=True,exist_ok=True)
    if path.exists():
        with np.load(path,allow_pickle=False) as data:
            a=data['vectors'];audit=json.loads(str(data['audit']))
        require(a.shape==(len(strings),384) and np.isfinite(a).all() and audit['inputSha256']==input_sha
                and audit['vectorSha256']==digest(a.astype('<f8').tobytes()),'Changed vector cache')
    else:
        start=time.monotonic();a,audit=encoder(strings,model,threads=threads)
        audit['seconds']=round(time.monotonic()-start,2)
        require(audit['inputSha256']==input_sha,'Input order mismatch')
        tmp=path.with_suffix('.tmp.npz');np.savez(tmp,vectors=a,audit=json.dumps(audit));tmp.replace(path)
    return dict(zip(strings,a)),audit


def lexical_table(source):
    """Independent sure word links only from two development works.

    Cross-work support, unique reciprocal most frequent partner, and a
    minimum conditional fraction .5 in both directions. No inferred missing
    words and no qualification text/labels used in table fitting.
    """
    count=Counter();works=defaultdict(set);a=Counter();b=Counter()
    for w in DEVELOPMENT:
        (fr,en),links,_=load_work(source,w)
        for f,e,edges in zip(fr,en,links):
            for (i,j),k in edges.items():
                x,y=norm(f[i]),norm(e[j])
                if k!='-' or not x or not y:continue
                count[x,y]+=1;a[x]+=1;b[y]+=1;works[x,y].add(w)
    row=defaultdict(list);col=defaultdict(list)
    for (x,y),n in count.items():row[x].append(n);col[y].append(n)
    table={(x,y) for (x,y),n in count.items() if len(works[x,y])==len(DEVELOPMENT) and
           n>=2 and n/a[x]>=.5 and n/b[y]>=.5 and sum(k>=n for k in row[x])==1 and sum(k>=n for k in col[y])==1}
    audit=dict(pairs=len(table),sourceWorks=list(DEVELOPMENT),tableSha256=digest(json.dumps(sorted(table),separators=(',',':')).encode()))
    return table,audit


def lex_support(a,b,table,direction):
    x=set(norm(a).split());y=set(norm(b).split())
    if direction:x,y=y,x
    return bool(any((u,v) in table for u in x for v in y) or
                any(len(u)>=4 or u.isdecimal() for u in x&y))


def parent_order(matrix):
    cov,_,tail,anchors=order_evidence(strict(matrix,-1,0),*matrix.shape)
    return cov>=.10 and tail<=.05,dict(coverage=cov,tail=tail,anchors=anchors)


def parent_ranges(labels):
    out=[];lo=0
    for j in range(1,len(labels)+1):
        if j==len(labels) or labels[j][:2]!=labels[lo][:2]:out.append((lo,j));lo=j
    return out


def features(c,views,e5,mini,table):
    w,g,d=c['w'],c['gid'],c['d'];src=views[w][g][d]
    tx=[[views[v][chunk][1-d][k][j] for v,chunk,j in c['labels']] for k in (0,1)]
    raw=np.asarray([e5[s] for s in src[0]])@np.asarray([e5[s] for s in tx[0]]).T
    ctx=np.asarray([e5[s] for s in src[1]])@np.asarray([e5[s] for s in tx[1]]).T
    mx=np.asarray([mini[s] for s in src[0]]);my=np.asarray([mini[s] for s in tx[0]])
    scores=mx@my.T;valid_x=np.linalg.norm(mx,axis=1)>.5;valid_y=np.linalg.norm(my,axis=1)>.5
    # Overlength units have no MiniLM evidence, not zero similarity matches.
    scores=np.where(valid_x[:,None]&valid_y[None,:],scores,-2.)
    bounds=parent_ranges(c['labels']);accepted={}
    for lo,hi in bounds:
        e5a,_=parent_order(raw[:,lo:hi]);e5b,_=parent_order(ctx[:,lo:hi]);
        # Do not let invalid/zero vectors supply evidence to MiniLM ordering.
        mat=scores[:,lo:hi];ed={(i,j) for i,j in strict(mat,-1,0) if valid_x[i] and valid_y[lo+j]}
        cov,_,tail,_=order_evidence(ed,*mat.shape);mn=cov>=.10 and tail<=.05
        for k in range(lo,hi):accepted[k]=(e5a or e5b,mn)
    out=[]
    for i,j in sorted(proposed(c['feat'],c['base'],c['veto'],ORIGINAL)):
        e,m=accepted[j];r=float(scores[i,j]);deficit=max(float(scores[i].max()-r),float(scores[:,j].max()-r))
        out.append(dict(edge=(i,j),e5Parent=e,miniParent=m,miniScore=r,miniDeficit=deficit,
                        lexical=lex_support(src[0][i],tx[0][j],table,d)))
    return out


def accept(f,p):
    parent,floor,deficit,lex=p
    ordered=(f['e5Parent'] if parent=='e5' else f['e5Parent'] or f['miniParent'] if parent=='either' else f['e5Parent'] and f['miniParent'])
    return ordered and f['miniScore']>=floor and f['miniDeficit']<=deficit+1e-12 and (not lex or f['lexical'])


def evaluate(cases,policy,detail=False):
    totals=Counter();per=defaultdict(Counter);unique=set();changes=[];multi=set()
    for c in cases:
        z=Counter(gold=c['gold'],baselineCorrect=sum(c['ok'][e] for e in c['base']),baselineWrong=sum(not c['ok'][e] for e in c['base']))
        for f in c['guard']:
            i,j=f['edge'];v,chunk,k=c['labels'][j];correct=c['ok'][i,j]
            z['offeredCorrect' if correct else 'offeredWrong']+=1
            if policy is None or not accept(f,policy):continue
            z['newCorrect' if correct else 'newWrong']+=1
            if correct:
                key=(c['w'],c['gid'],i,k) if c['d']==0 else (c['w'],c['gid'],k,i);unique.add(key)
                if i in c['multi']:multi.add(key)
            if detail:changes.append([c['w'],c['gid'],c['d'],c['name'],i,v,chunk,k,correct])
        totals.update(z);per[c['w']].update(z)
    t={k:totals[k] for k in ('gold','baselineCorrect','baselineWrong','offeredCorrect','offeredWrong','newCorrect','newWrong')}
    t.update(newUnknown=0,lostCorrect=0,uniqueCorrect=len(unique),uniqueMultiTokenSource=len(multi),safe=not t['newWrong'])
    return dict(totals=t,perWork={w:dict(p) for w,p in per.items()},changes=changes) if detail else t


def stressed_cases(cases,records,views,e5,seen):
    """New omission and adjacent-reorder scenarios from intact parents only."""
    for c in cases:
        if c['name']!='intact':continue
        w,g,d=c['w'],c['gid'],c['d'];groups=records[w][0][g];src=groups[d];true=groups[1-d]
        n=len(true);source_text=views[w][g][d]
        if n<5:continue
        for name,ids in [('swap',list(range(n))),
                         ('band',[i for i in range(n) if not n//3<=i<n//3+max(2,n//6)])]:
            # Exact adjacent swaps on disjoint pairs, including the final
            # pair only when both positions exist.
            if name=='swap':
                ids=list(range(n))
                for j in range(2,n-1,4):ids[j],ids[j+1]=ids[j+1],ids[j]
            if not ids:continue
            labels=[(w,g,i) for i in ids];target=[[views[w][g][1-d][k][i] for i in ids] for k in (0,1)]
            a,b=[np.asarray([e5[s] for s in layer]) for layer in source_text],[np.asarray([e5[s] for s in layer]) for layer in target]
            raw=a[0]@b[0].T;ctx=a[1]@b[1].T;baseline=strict(raw,*BASE);feat=proposal_features(.65*raw+.35*ctx,[(0,len(ids))],baseline)
            xt,yt=list(map(norm,source_text[0])),list(map(norm,target[0]));ca,cb=Counter(xt),Counter(yt)
            veto=({i for i,s in enumerate(xt) if ca[s]>1 or s in seen},{j for j,s in enumerate(yt) if cb[s]>1 or s in seen})
            yield dict(w=w,gid=g,d=d,name=name,base=baseline,feat=feat,veto=veto,labels=labels,gold=len(ids),
                       ok={(i,j):src[i][2]==true[ids[j]][2] for i,j in baseline|{(i,j) for i,j,*_ in feat}},multi=c['multi'])


def select(cases):
    grid=[dict(policy=p,totals=evaluate(cases,p)) for p in GRID]
    policies={}
    for lex in (False,True):
        options=[r for r in grid if r['policy'][-1]==lex and r['totals']['safe'] and r['totals']['newCorrect']]
        # Same exact safety gate on all original and additional development cases.
        best=max(options,key=lambda r:(r['totals']['uniqueCorrect'],r['totals']['newCorrect'],
              r['policy'][0]=='both',r['policy'][1],-r['policy'][2])) if options else None
        policies['lexical' if lex else 'neural']=best['policy'] if best else None
    return policies,grid


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('stage',choices=('development','replay'))
    p.add_argument('source',type=Path);p.add_argument('e5',type=Path);p.add_argument('minilm',type=Path);p.add_argument('cache',type=Path)
    p.add_argument('--original',type=Path,required=True);p.add_argument('--frozen',type=Path);p.add_argument('--threads',type=int,default=4)
    args=p.parse_args();q=args.stage=='replay';works=DEVELOPMENT+QUALIFICATION if q else DEVELOPMENT
    original_raw=args.original.read_bytes();original=json.loads(original_raw)
    require(tuple(original['selected'])==ORIGINAL and original['stage']==('qualification' if q else 'development'),'Wrong original receipt')
    frozen=None
    if q:
        require(args.frozen is not None,'Freeze development first');frozen_raw=args.frozen.read_bytes();frozen=json.loads(frozen_raw)
        require(frozen['stage']=='development' and frozen['minilmPins']==MINILM_PINS and frozen['e5Pins']==MODEL_PINS,'Wrong frozen receipt')
    records={w:load_leaves(args.source,w) for w in works};views=all_views(records)
    strings=list(dict.fromkeys(t for w in works for g in views[w].values() for side in g for layer in side for t in layer))
    raw_strings=list(dict.fromkeys(t for w in works for g in views[w].values() for side in g for t in side[0]))
    e5,ea=cached(strings,args.e5,MODEL_PINS,encode,args.cache,args.threads)
    mini,ma=cached(raw_strings,args.minilm,MINILM_PINS,encode_minilm,args.cache,args.threads)
    table,lex_audit=lexical_table(args.source)
    seen={norm(t) for w in DEVELOPMENT for g in views[w].values() for side in g for t in side[0]} if q else set()
    original_cases=list(make_cases(records,views,e5,QUALIFICATION if q else DEVELOPMENT,seen))
    replay=original_report(original_cases,ORIGINAL,True)
    require(replay==original['report'],'Original leaf receipt replay mismatch')
    stress=list(stressed_cases(original_cases,records,views,e5,seen));cases=original_cases+stress
    for c in cases:c['guard']=features(c,views,e5,mini,table)
    policies,grid=(frozen['selected'],None) if q else select(cases)
    result=dict(stage=args.stage,revision=REVISION,e5Pins=MODEL_PINS,minilmRevision=MINILM_REVISION,minilmPins=MINILM_PINS,
                originalSha256=digest(original_raw),originalPolicy=ORIGINAL,originalReplay=replay['totals'],
                encodings=dict(e5=ea,minilm=ma),lexicalTraining=lex_audit,sourcePins={w:records[w][2] for w in works},
                selected=policies,grid=grid,readerPromotion=False,results={})
    if q:result['frozenSha256']=digest(frozen_raw)
    for name,p in policies.items():result['results'][name]=dict(original=evaluate(original_cases,p,True),stress=evaluate(stress,p,True))
    print(json.dumps(result,indent=2,ensure_ascii=False))


if __name__=='__main__':main()
