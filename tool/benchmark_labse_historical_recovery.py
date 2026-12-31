"""CPU-only, additive LaBSE recovery across historical verse windows.

Tune only on the already observed displaced editions. Freeze before testing
new translators/passages. Verse-number compatibility is not word/span gold.
"""
import argparse
from collections import Counter, defaultdict
from hashlib import sha256
from itertools import product
import json
from pathlib import Path
import struct
import time

import numpy as np

from benchmark_alibi_semantic_residual import MODEL_PINS, digest, strict
from benchmark_alibi_leaf_corroboration import MINILM_PINS
from benchmark_ces_lexical_residual import norm, require, read_work, PINS as CES_PINS, REVISION as CES_REVISION
from benchmark_displaced_verse_windows import PINS as DEV_PINS, WORKS as DEV_WORKS, shifted_plans
from benchmark_semantic_window_expansion import (classify, deficit, development_receipt_digest,
    frozen_policies, full_pool, matrices, prepare, strings, additions, record)
from benchmark_verse_window_expansion import GREEK, REVISION, read_edition, excerpt
from benchmark_window_expansion_refinement import report, filtered
from semantic_parent_evidence import lis

LABSE_REVISIONS={'Xenova/LaBSE':'147002d501fc76ecd313c631999ea796520fea74',
                 'sentence-transformers/LaBSE':'836121a0533e5664b21c7aacc5d22951f2b8b25b'}
LABSE_PINS={
 'tokenizer.json':'09216b42d2697b7b4a26ac05ff09ba8bf52dc19b896c5ceee8bbff9f39055322',
 'onnx/model_quantized.onnx':'2d209704455c8e5718dbef9c46ca22c823eb35256b74b4122d90845310c7ef82',
 '1_Pooling/config.json':'c9bef85e8bbf4b2eab4941b3fb62bd33f88686748b478f2e264d256472d9643b',
 '2_Dense/config.json':'02a7646de76be592655235523e09b5315c115bb770d91de87f21a9b0746723b5',
 '2_Dense/model.safetensors':'f866c945fa2147ce4940c8ead0b4b20af4217e0f4664bd35f41c2a0967c4fe77',
 'sentence_bert_config.json':'fc1993fde0a95c24ec6c022539d41cf6e2f7c9721e5415d6fb6897472a9cd4b7',
 'modules.json':'41251094dfd3e7ff81a85ba97b3f4788df47e4039f1bc5037575b43c028beb40',
}
QUAL_PINS={GREEK:DEV_PINS[GREEK],
 'Noyes':('4d5373c4c11f920bdf2d41b00af62d30e0c1504a','c6917acc0df188d7265b0dcb57d7f325447c6d19cc4cc8e7450e2ec57c03335a'),
 'Rotherham':('353fba930f126dd9b5d83f2a4d4d48288244a596','1e98861ef0ee7bdd0b4826969c872403e7f761fe2e0c716ebf331845edb45ecb'),
 'FreCrampon':('0e6a14884bc76337d19f2bd139d9a8a25253b48a','890a174d5117adf53bde67916e152a9d3153439b259876200799f8ed0faa7336'),
 'GerTafel':('da55012412331fb18a61266f3ba4e747fd62d1c5','896a10a5a12e656e9c3ca18a459c0f2d4fa63fd4fcb8f240aa8c348e73ac4cc7'),
 'SrKDEkavski':('e947522b99554d883451deabbc2ca3835e7068e7','5ee2c17910ab392494bb70124721d7af12487ec76c146ba70e301326821b6155'),
}
QUAL_WORKS={'Noyes':('Mark',(13,14),(15,16)), 'Rotherham':('John',(15,16),(18,19)),
 'FreCrampon':('Luke',(16,17),(19,20)), 'GerTafel':('Matthew',(20,21),(24,25)),
 'SrKDEkavski':('Acts',(15,16),(20,21))}
HUMAN_WORKS=('JaneEyre','LaFauteDeLAbbeMouret','TheLastOfTheMohicans')
HUMAN_QUAL_WORKS=('Emma','LesTravailleursDeLaMer','LesConfessions')
# All scores are global. Order anchors use actual excerpt indices, not panel IDs.
# Full-pool raw/centered reciprocity, semantic floors, agreement, geometry.
GRID=tuple(product((.40,.50,.60,.70),(.005,.015,.025),(.05,.10,.15),(.20,.35),
                   ('flank','chain'),(4,8),(0,1)))
# New grid declared only after the first human transfer failed. Both E5 views
# must independently agree; strong anchors are optional in this new search.
HUMAN_GRID=tuple(product((.60,.70,.80,.90),(.015,.035,.060),(.05,.10),(.35,.50,.65),
                         ('flank','chain'),(4,8),(0,1),(.80,.85),(False,True)))
# Document-level evidence after the local-only refinement failed.
DOC_GRID=tuple(product((.50,.65,.80),(.005,.025),(.075,.15),(.20,.40),
                      ('flank',),(4,8),(0,1),(.72,.80),(False,),(.15,.25,.35),(4,8)))


def project(cls, weight, bias):
    z=np.tanh(cls @ weight.T + bias).astype(np.float64)
    n=np.linalg.norm(z,axis=1,keepdims=True)
    require(np.isfinite(z).all() and (n>0).all(),'Invalid LaBSE projection')
    return z/n


def encode_labse(texts,model,cache,threads):
    import onnxruntime as ort
    from tokenizers import Tokenizer
    for p,h in LABSE_PINS.items():
        with (model/p).open('rb') as f:require(sha256_file(f)==h,'Changed LaBSE pin '+p)
    input_sha=digest(json.dumps(texts,ensure_ascii=False,separators=(',',':')).encode());protocol='cls-dense-tanh-l2-bucketed-v1'
    key=digest(json.dumps([input_sha,LABSE_PINS,protocol],sort_keys=True).encode());path=cache/(key+'.npz');cache.mkdir(parents=True,exist_ok=True)
    if path.exists():
        with np.load(path,allow_pickle=False) as data:a=data['vectors'];audit=json.loads(str(data['audit']))
        require(a.shape==(len(texts),768) and np.isfinite(a).all() and audit['inputSha256']==input_sha and audit['vectorSha256']==digest(a.astype('<f8').tobytes()),'Changed LaBSE cache')
        return dict(zip(texts,a)),audit
    start=time.monotonic();raw=(model/'2_Dense/model.safetensors').read_bytes();size=struct.unpack('<Q',raw[:8])[0];hdr=json.loads(raw[8:8+size]);buf=raw[8+size:]
    def tensor(name,shape):
        h=hdr[name];lo,hi=h['data_offsets'];require(h['dtype']=='F32' and h['shape']==list(shape),'Unexpected dense tensor');return np.frombuffer(buf[lo:hi],dtype='<f4').reshape(shape)
    weight=tensor('linear.weight',(768,768));bias=tensor('linear.bias',(768,))
    tok=Tokenizer.from_file(str(model/'tokenizer.json'));tok.no_truncation();tok.no_padding();enc=tok.encode_batch(texts);lens=[len(x.ids) for x in enc];pad=tok.token_to_id('[PAD]');require(pad is not None,'Missing LaBSE pad')
    so=ort.SessionOptions();so.intra_op_num_threads=threads;so.inter_op_num_threads=1
    session=ort.InferenceSession(str(model/'onnx/model_quantized.onnx'),sess_options=so,providers=['CPUExecutionProvider'])
    ordered=sorted((i for i,n in enumerate(lens) if n<=256),key=lambda i:(lens[i],i));a=np.zeros((len(texts),768),dtype=np.float64);lo=0
    while lo<len(ordered):
        inds=ordered[lo:lo+min(24,max(1,2048//max(1,lens[ordered[lo]])))];length=max(lens[i] for i in inds);ids=np.full((len(inds),length),pad,dtype=np.int64);mask=np.zeros_like(ids)
        for k,i in enumerate(inds):ids[k,:lens[i]]=enc[i].ids;mask[k,:lens[i]]=1
        kwargs=dict(input_ids=ids,attention_mask=mask,token_type_ids=np.zeros_like(ids));out=session.run(['last_hidden_state'],{x.name:kwargs[x.name] for x in session.get_inputs()})[0]
        a[inds]=project(out[:,0],weight,bias);lo+=len(inds)
    audit=dict(count=len(texts),runtime=ort.__version__,protocol=protocol,skippedOverlength=len(texts)-len(ordered),maxTokens=max(lens),inputSha256=input_sha,vectorSha256=digest(a.astype('<f8').tobytes()),seconds=round(time.monotonic()-start,2));tmp=path.with_suffix('.tmp.npz');np.savez(tmp,vectors=a,audit=json.dumps(audit));tmp.replace(path)
    return dict(zip(texts,a)),audit


def sha256_file(f):
    h=sha256()
    for chunk in iter(lambda:f.read(1<<20),b''):h.update(chunk)
    return h.hexdigest()


def geometry(anchors,s,t,span,drift,mode):
    # Adjacent offset support must be noncrossing and within both axes.
    a=[(u,v) for u,v in anchors if 0<abs(s-u)<=span and 0<abs(t-v)<=span and (s-u)*(t-v)>0 and abs((s-u)-(t-v))<=drift]
    left=[(u,v) for u,v in a if u<s];right=[(u,v) for u,v in a if u>s]
    if left and right:return True
    if mode=='flank':return False
    return any(u<x and v<y for group in (left,right) for u,v in group for x,y in group) and len(anchors)>=3


def document_support(records,lab,e5,mini):
    # Full source and target both compete. No candidate pair is identified by
    # its record name or reference groups; names only address the data.
    support={}
    for w,r in records.items():
        for d in (0,1):
            sx=r['docs'][d];x=np.asarray([lab[s] for s in sx]);xe=np.asarray([e5[s] for s in sx]);xm=np.asarray([mini[s] for s in sx])
            for v,z in records.items():
                sy=z['docs'][1-d];y=np.asarray([lab[s] for s in sy]);ye=np.asarray([e5[s] for s in sy]);ym=np.asarray([mini[s] for s in sy]);valid=(np.linalg.norm(x,axis=1)>.5)[:,None]&(np.linalg.norm(y,axis=1)>.5)[None,:];mv=(np.linalg.norm(xm,axis=1)>.5)[:,None]&(np.linalg.norm(ym,axis=1)>.5)[None,:]
                a=np.where(valid,x@y.T,-2.);b=xe@ye.T;c=np.where(mv,xm@ym.T,-2.)
                edges={(i,j) for i,j in strict(a,.55,.01) if mv[i,j] and b[i,j]>=.70 and c[i,j]>=.20 and max(deficit(b,i,j),deficit(c,i,j))<=.12}
                n=len(edges);k=lis([j for i,j in sorted(edges)]);coverage=k/min(len(sx),len(sy));order=k/n if n else 0.
                support[w,d,v]=(coverage,order,edges)
    return support


def feature_cases(records,old,context,lab,ap,document=False):
    cs,views,e5,mini,seen=context;out=[];doc_support=document_support(records,lab,e5,mini) if document else {}
    for c,prev in zip(cs,filtered(old,None,ap),strict=True):
        w,g,d,name=c['w'],c['gid'],c['d'],c['name'];labels=c['labels'];full=full_pool(records,w,g,d,name,labels)
        base=dict(prev['base']);base.update((f['edge'],f['truth']) for f in additions(prev['adds'],ap));used_a={s for s,v,t in base};used_b={(v,t) for s,v,t in base}
        er,ctx,ms,mvalid,sx,sy=matrices(w,g,d,full,views,e5,mini);comb=.65*er+.35*ctx
        x=np.asarray([lab[s] for s in sx]);y=np.asarray([lab[s] for s in sy]);valid=(np.linalg.norm(x,axis=1)>.5)[:,None]&(np.linalg.norm(y,axis=1)>.5)[None,:];raw=np.where(valid,x@y.T,-2.)
        # Double-center only over valid vectors; raw scores still gate every edge.
        valid_x=np.flatnonzero(valid.any(1));valid_y=np.flatnonzero(valid.any(0));center=np.full_like(raw,-2.)
        if len(valid_x) and len(valid_y):
            a=raw[np.ix_(valid_x,valid_y)];center[np.ix_(valid_x,valid_y)]=a-a.mean(0)-a.mean(1)[:,None]+a.mean()
        ra=strict(raw,.40,.005);ca=strict(center,-2,.005);offers=ra|ca
        target=[(v,records[v]['panels'][1-d][h][k]) for v,h,k in full];original=set(labels)
        anchors=defaultdict(list);strong_anchors=defaultdict(list)
        for i,j in strict(raw,.45,.01):
            if valid[i,j] and mvalid[i,j] and ms[i,j]>=.20 and min(deficit(er,i,j),deficit(comb,i,j))<=.08 and deficit(ms,i,j)<=.10:
                v,t=target[j];anchors[v].append((c['source'][i],t))
                if raw[i,j]>=.70 and ms[i,j]>=.45 and min(er[i,j],comb[i,j])>=.80 and max(deficit(er,i,j),deficit(comb,i,j),deficit(ms,i,j))<=.08:strong_anchors[v].append((c['source'][i],t))
        an,bn=list(map(norm,sx)),list(map(norm,sy));ac,bc=Counter(an),Counter(bn);fs=[]
        for i,j in sorted(offers):
            s=c['source'][i];v,t=target[j]
            if not valid[i,j] or not mvalid[i,j] or full[j] in original or s in used_a or (v,t) in used_b or ac[an[i]]>1 or bc[bn[j]]>1 or an[i] in seen or bn[j] in seen:continue
            # Margin is measured on whichever reciprocal route proposed it.
            margins=[]
            for mat,off in ((raw,ra),(center,ca)):
                if (i,j) in off:
                    r=np.delete(mat[i],j);col=np.delete(mat[:,j],i);margins.append(min(mat[i,j]-r.max() if len(r) else 2.,mat[i,j]-col.max() if len(col) else 2.))
            fs.append(dict(edge=(s,v,t),truth=classify(records,w,d,s,v,t),raw=float(raw[i,j]),margin=float(max(margins)),rawDeficit=deficit(raw,i,j),e5=float(max(er[i,j],comb[i,j])),mini=float(ms[i,j]),agreement=max(min(deficit(er,i,j),deficit(comb,i,j)),deficit(ms,i,j)),anchors=anchors[v],e5Both=float(min(er[i,j],comb[i,j])),bothDeficit=max(deficit(er,i,j),deficit(comb,i,j),deficit(ms,i,j)),strongAnchors=strong_anchors[v]))
            if document:
                cov,order,edges=doc_support[w,d,v];fs[-1].update(docCoverage=cov,docOrder=order,docReciprocal=(s,t) in edges,docInterior=min(s,t,len(records[w]['docs'][d])-1-s,len(records[v]['docs'][1-d])-1-t))
        out.append(dict(w=w,g=g,d=d,name=name,fullGold=prev['fullGold'],poolGold=prev['poolGold'],expandedGold=prev['expandedGold'],base=base,offers=fs))
    return out


def admit(fs,p):
    if p is None:return []
    floor,margin,agreement,mini,mode,span,drift,*human=p
    a=[f for f in fs if f['raw']>=floor and f['margin']>=margin and f['rawDeficit']<=.075 and f['e5']>=.65 and f['mini']>=mini and f['agreement']<=agreement and geometry(f['anchors'],f['edge'][0],f['edge'][2],span,drift,mode)]
    if human:
        both,strong,*doc=human;a=[f for f in a if f['e5Both']>=both and f['bothDeficit']<=agreement and (not strong or geometry(f['strongAnchors'],f['edge'][0],f['edge'][2],span,drift,mode))]
        if doc:
            coverage,interior=doc;a=[f for f in a if f['docCoverage']>=coverage and f['docOrder']>=.80 and f['docReciprocal'] and f['docInterior']>=interior]
    ac=Counter(f['edge'][0] for f in a);bc=Counter(f['edge'][1:] for f in a)
    return [f for f in a if ac[f['edge'][0]]==bc[f['edge'][1:]]==1]


def evaluate(cases,p,detail=False):
    total=Counter();works=defaultdict(Counter);scenarios=defaultdict(Counter);unique=set();changes=[];keys=('fullGold','poolGold','expandedGold','baselineCorrect','baselineWrong','baselineUnknown','addCorrect','addWrong','addUnknown')
    for c in cases:
        w,g,d,n=(c[k] for k in ('w','g','d','name'));z=Counter({k:c[k] for k in keys[:3]});z.update('baseline'+t.title() for t in c['base'].values())
        for f in admit(c['offers'],p):
            s,v,t=f['edge'];truth=f['truth'];z['add'+truth.title()]+=1
            if truth=='correct':unique.add((w,s,t) if d==0 else (w,t,s))
            if detail:changes.append((w,g,d,n,s,v,t,truth))
        total.update(z);works[w].update(z);scenarios[n].update(z)
    counts=lambda x:{k:x[k] for k in keys}
    result=counts(total);result.update(uniqueCorrect=len(unique),newWrong=total['addWrong'],newUnknown=total['addUnknown'],lostCorrect=0,safe=not(total['addWrong'] or total['addUnknown']))
    return dict(totals=result,perWork={w:counts(z) for w,z in works.items()},perScenario={n:counts(z) for n,z in scenarios.items()},changedEdges=sorted(changes)) if detail else result


def build(source,stage):
    pins=DEV_PINS if stage=='development' else QUAL_PINS;works=DEV_WORKS if stage=='development' else QUAL_WORKS;greek,gpin=read_edition(source,GREEK,pins);records={};plan=[];extra=[];verified={GREEK:gpin}
    for w,(book,*spans) in works.items():
        text,pin=read_edition(source,w,pins);verified[w]=pin;pair={f'{w}:{book}:{lo}-{hi}':excerpt(greek,text,book,lo,hi,{GREEK:gpin,w:pin}) for lo,hi in spans};records.update(pair);pp,ee=shifted_plans(pair);plan.extend(pp);extra.extend(ee)
    return records,plan,extra,verified


def human_excerpt(docs,groups,fraction,pins,width=128):
    # Both starts are chosen independently of the CES alignment labels. Any
    # partially clipped ordinary group is unreviewable, not a null or gold.
    starts=[(len(doc)-width)*fraction//5 for doc in docs];require(min(starts)>=0,'Short CES witness')
    selected=[];unknown=[set(),set()]
    for group in groups:
        clip=tuple(tuple(i-starts[d] for i in group[d] if starts[d]<=i<starts[d]+width) for d in (0,1))
        if not any(clip):continue
        if all(group) and any(len(clip[d])!=len(group[d]) for d in (0,1)):
            for d in (0,1):unknown[d].update(clip[d])
        selected.append(clip)
    return record([doc[start:start+width] for doc,start in zip(docs,starts)],selected,pins,4,unknown)


def build_human(source,works=HUMAN_WORKS):
    records={};plan=[];extra=[];verified={}
    for w in works:
        docs,groups,pins=read_work(source,w,CES_PINS);verified[w]=pins
        pair={f'{w}:position-{k}-of-5':human_excerpt(docs,groups,k,pins) for k in (1,3)};records.update(pair);pp,ee=shifted_plans(pair);plan.extend(pp);extra.extend(ee)
    return records,plan,extra,verified


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('stage',choices=('development','qualification','human-transfer','human-refinement','human-qualification','human-document-development','human-document-qualification'))
    for k in ('source','alibi','e5','minilm','labse','cache','guard','rescue','parent','refined','displaced'):p.add_argument(k,type=Path)
    p.add_argument('--threads',type=int,default=4);p.add_argument('--frozen',type=Path);p.add_argument('--human-prior',type=Path);p.add_argument('--human-frozen',type=Path);p.add_argument('--failed-local',type=Path);a=p.parse_args();gp,rp,gs,rs=frozen_policies(a)
    raw=a.parent.read_bytes();ref=a.refined.read_bytes();oldraw=a.displaced.read_bytes();f=json.loads(raw);r=json.loads(ref);past=json.loads(oldraw);ap=r['additionPolicy'];parent=development_receipt_digest(raw)
    require(r['parentSha256']==parent and f['selected']['addition']==ap and past['parentSha256']==parent and past['refinedSha256']==digest(ref) and past['additionPolicy']==ap and past['guardSha256']==gs and past['rescueSha256']==rs and past['e5Pins']==MODEL_PINS and past['minilmPins']==MINILM_PINS,'Wrong prior freeze')
    ident=dict(parentSha256=parent,refinedSha256=digest(ref),displacedSha256=digest(oldraw),guardSha256=gs,rescueSha256=rs,labsePins=LABSE_PINS,e5Pins=MODEL_PINS,minilmPins=MINILM_PINS)
    fs=None;grid=None
    if a.stage!='development':
        require(a.frozen is not None,'Freeze development first');frozen=a.frozen.read_bytes();fr=json.loads(frozen);require(fr['stage']=='development' and all(fr[k]==v for k,v in ident.items()),'Wrong LaBSE freeze');p=fr['selected'];require(p is None or tuple(p) in GRID,'Unrecognized frozen policy');fs=digest(frozen)
    human=a.stage.startswith('human-');document=a.stage.startswith('human-document-');refinement=a.stage!='human-transfer' and human;human_prior=None;historical_policy=p if a.stage!='development' else None
    if refinement:
        require(a.human_prior is not None,'First human failure receipt required');hraw=a.human_prior.read_bytes();human_prior=json.loads(hraw);require(human_prior['stage']=='human-transfer' and human_prior['frozenSha256']==fs and human_prior['selected']==historical_policy and all(human_prior[k]==v for k,v in ident.items()) and not human_prior['report']['totals']['safe'],'Wrong human failure receipt');ident['humanPriorSha256']=digest(hraw);ident['historicalFrozenSha256']=fs
        if document:
            require(a.failed_local is not None,'Failed local human refinement required');lr=a.failed_local.read_bytes();lf=json.loads(lr);require(lf['stage']=='human-refinement' and lf['selected'] is None and all(lf[k]==v for k,v in ident.items()),'Wrong failed local refinement');ident['failedLocalSha256']=digest(lr)
        if a.stage in ('human-qualification','human-document-qualification'):
            require(a.human_frozen is not None,'Freeze human refinement before qualification');hr=a.human_frozen.read_bytes();hf=json.loads(hr);require(hf['stage']==('human-document-development' if document else 'human-refinement') and all(hf[k]==v for k,v in ident.items()),'Wrong human refinement freeze');p=hf['selected'];require(p is not None and tuple(p) in (DOC_GRID if document else HUMAN_GRID),'No selected human policy to qualify');fs=digest(hr)
    records,plan,extra,pins=build_human(a.source,HUMAN_QUAL_WORKS if a.stage in ('human-qualification','human-document-qualification') else HUMAN_WORKS) if human else build(a.source,a.stage);old,_,audit,context=prepare(records,plan,extra,a,gp,rp,return_context=True)
    previous=report(old,None,ap,True)
    if a.stage=='development':require(json.loads(json.dumps(previous))==past['report'],'Prior displaced result did not reproduce')
    _,texts=strings(context[1]);lab,la=encode_labse(texts,a.labse,a.cache,a.threads);cases=feature_cases(records,old,context,lab,ap,document=document)
    if a.stage in ('human-refinement','human-document-development'):require(json.loads(json.dumps(evaluate(cases,historical_policy,True)))==human_prior['report'],'Failed human transfer did not reproduce')
    if a.stage in ('development','human-refinement','human-document-development'):
        grid=[(p,evaluate(cases,p)) for p in (DOC_GRID if document else HUMAN_GRID if refinement else GRID)];eligible=[(p,t) for p,t in grid if t['safe'] and t['uniqueCorrect']];p=max(eligible,key=lambda v:(v[1]['uniqueCorrect'],v[1]['addCorrect'],v[0][0],v[0][1],-v[0][2],v[0][3],v[0][4]=='flank',-v[0][5],-v[0][6],*v[0][7:]))[0] if eligible else None
        grid=[(p,*[t[k] for k in ('uniqueCorrect','addCorrect','addWrong','addUnknown')]) for p,t in grid]
    print(json.dumps(dict(stage=a.stage,**ident,sourceRevision=CES_REVISION if human else REVISION,sourcePins=pins,coverage={w:r['counts'] for w,r in records.items()},sourceLicense='TransRead CES annotations/database CC BY-SA 4.0' if human else 'StatResGNT CC BY 4.0; targets Public Domain per source metadata',labseRevisions=LABSE_REVISIONS,reference='Human CES complete groups; clipped partial groups unknown; independent index excerpts and synthetic displacement' if human else 'same book/chapter/verse number; variant absence unknown; synthetic displacement',selected=p,frozenSha256=fs,gridColumns=['policy','uniqueCorrect','addCorrect','addWrong','addUnknown'],grid=grid,encodings=dict(old=audit,labse=la),priorTotals=previous['totals'],report=evaluate(cases,p,True),readerPromotion=False),separators=(',',':')))


if __name__=='__main__':main()
