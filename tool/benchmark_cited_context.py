"""Independent, model-free context diagnostic on real editorially bounded spans.

Uses only observed length/context features, not citation IDs or paired order
as a score. Citation boundaries define segmentation/gold (not free-text or
natural omission gold). All raw reading text stays local.
"""
import argparse
import itertools
import json
from pathlib import Path
import re
import unicodedata
import numpy as np
from alcorpus_cited_ranges import (SCHEMES, build, load_witness, body,
    source_marker_nodes, target_marker_nodes, BLOCKED, NS)

DEV=('alcorpus-fara-int','alcorpus-jazzar-obl','alcorpus-aver-mcint')
HOLDOUT=('alcorpus-alex-sens','alcorpus-juzjani-prol')
GRID=tuple(itertools.product((.10,.20,.35,.50),(.025,.05,.10),(.10,.25,.50)))


def marker_offsets(root, markers):
    """Return boundary offsets in local reading stream; markers are not text."""
    positions={id(x):i for i,(x,_) in enumerate(markers)}
    out=[None]*len(markers);chunks=[];at=0
    def append(s):
        nonlocal at
        if s:chunks.append(s);at+=len(s)
    def walk(x,read=True):
        tag=x.tag.rsplit('}',1)[-1]
        if id(x) in positions:out[positions[id(x)]]=at
        if tag in BLOCKED:
            if tag=='choice' and read:
                choices=[c for c in x if c.tag in (NS+'expan',NS+'corr')]
                if len(choices)!=1:raise ValueError('Unreviewed editorial choice')
                walk(choices[0],read)
            return
        if tag in ('milestone','pb','lb'):return
        read=read and tag not in ('head','figure')
        if read:
            if tag in ('p','div','l'):append(' ')
            append(x.text)
        for c in x:
            walk(c,read)
            if read:append(c.tail)
        if read and tag in ('p','div','l'):append(' ')
    walk(body(root))
    if None in out or any(a>b for a,b in zip(out,out[1:])):raise ValueError('Missing/out-of-order reading marker')
    return ''.join(chunks),out


def counts(text):
    text=re.sub(r'(?<=\w)-\s*\n\s*(?=\w)','',text)
    text=unicodedata.normalize('NFKD',text)
    text=''.join(c for c in text if unicodedata.category(c)!='Mn')
    words=re.findall(r'[^\W_]+',text,re.UNICODE)
    return (len(words),sum(map(len,words)))


def panels(source,registry,works):
    # Process development or qualification independently; gold is used only
    # to form the known cited units and to evaluate outputs, never for scores.
    schemes=[s for s in SCHEMES if s.work in works]
    receipt=build(source,registry,schemes); records={w['id']:w for w in registry['works']}
    result={}
    for r,s in zip(receipt['works'],schemes):
        src,_=load_witness(source,registry,records,s.work,s.citing)
        tgt,_=load_witness(source,registry,records,s.work,r['targetLanguage'])
        a,ai=marker_offsets(src,source_marker_nodes(src,s));b,bi=marker_offsets(tgt,target_marker_nodes(tgt,s.target_kind))
        aa=[];bb=[];ids=[];excluded=[]
        for link in r['ranges']:
            key=link['citingStartOrdinal']
            x=counts(a[ai[key-1]:ai[link['citingEndExclusiveOrdinal']-1]])
            y=counts(b[bi[link['targetStartOrdinal']-1]:bi[link['targetEndExclusiveOrdinal']-1]])
            if min(*x,*y)<1:excluded.append(key);continue
            ids.append(key);aa.append(x);bb.append(y)
        if len(ids)<4:raise ValueError('Too few nonempty cited ranges')
        result[s.work]=(ids,np.array(aa),np.array(bb),excluded)
    return result


def distances(a,b,view):
    # Robust marginal normalization per observed roster; no use of true
    # translation length ratio or true span IDs. Context uses neighboring
    # available units on each side, not equal absolute index.
    x=np.log(a.astype(float));y=np.log(b.astype(float))
    x-=np.median(x,axis=0);y-=np.median(y,axis=0)
    direct=np.abs(x[:,None,view]-y[None,:,view]);total=direct.copy();n=np.ones_like(direct)
    for offset in (-1,1):
        i=np.arange(len(a));j=np.arange(len(b));ii=np.clip(i+offset,0,len(a)-1);jj=np.clip(j+offset,0,len(b)-1)
        mask=(ii!=i)[:,None]&(jj!=j)[None,:]
        # Context in relative lengths, not absolute position.
        z=np.abs((x[ii,view]-x[:,view])[:,None]-(y[jj,view]-y[:,view])[None,:]);total+=z*mask;n+=mask
    return direct,total/n,n


def reciprocal(d,maximum,margin):
    out=set()
    if min(d.shape)<2:return out
    for i,j in enumerate(d.argmin(axis=1)):
        best=d[i,j]
        if (d[:,j].argmin()==i and best<=maximum and
            np.partition(d[i],1)[1]-best>margin and np.partition(d[:,j],1)[1]-best>margin):
            out.add((i,int(j)))
    return out


def scenarios(data):
    result=[]
    for work,(ids,a,b,_) in data.items():
        n=len(ids);ix=list(range(n));rosters=(('complete',ix,ix),('source-omissions',[i for i in ix if i%3],ix),
            ('target-omissions',ix,[i for i in ix if i%3]),('disjoint',ix[:n//2],ix[n//2:]))
        for name,si,ti in rosters:
            aa,bb=a[si],b[ti];d,w,wn=distances(aa,bb,0);_,c,cn=distances(aa,bb,1)
            gold={(i,j) for i,x in enumerate(si) for j,y in enumerate(ti) if x==y}
            prior=reciprocal(d,.20,.05)
            result.append((work+'/'+name,si,ti,gold,prior,w,c,wn,cn))
    return result


def evaluate(cases,policy):
    totals=dict(gold=0,baselineCorrect=0,baselineWrong=0,correct=0,wrong=0,gainedCorrect=0,newWrong=0,lostCorrect=0)
    rows={}
    for name,si,ti,gold,prior,w,c,wn,cn in cases:
        out=set(prior)
        if policy is not None:
            maximum,margin,agreement=policy
            # Both complementary (correlated) count views agree, with actual
            # neighbor evidence; context-only additions never replace prior.
            q=reciprocal(w,maximum,margin)&reciprocal(c,maximum,margin)
            out|={(i,j) for i,j in q if wn[i,j]>=2 and cn[i,j]>=2 and abs(w[i,j]-c[i,j])<=agreement}
        m=dict(gold=len(gold),baselineCorrect=len(prior&gold),baselineWrong=len(prior-gold),correct=len(out&gold),wrong=len(out-gold),
               gainedCorrect=len((out-prior)&gold),newWrong=len((out-prior)-gold),lostCorrect=len((prior-out)&gold))
        for k,v in m.items():totals[k]+=v
        rows[name]=dict(m,additions=[[si[i]+1,ti[j]+1] for i,j in sorted(out-prior)])
    return totals,rows


def run(source,registry):
    dev=panels(source,registry,DEV);dc=scenarios(dev)
    grid=[(p,evaluate(dc,p)[0]) for p in GRID]
    safe=[(p,x) for p,x in grid if x['newWrong']==x['lostCorrect']==0 and x['gainedCorrect']>0]
    selected=max(safe,key=lambda q:q[1]['gainedCorrect'])[0] if safe else None
    # No held-out panels are loaded before policy selection.
    fresh=panels(source,registry,HOLDOUT);fc=scenarios(fresh)
    result={'schema':'ari06-cited-context-v1','readerPromotion':False,'grid':grid,'selected':selected,
        'referenceScope':'Exclusive citation-bounded segmentation; IDs only used for scoring; synthetic omissions, not natural absence or unrestricted passage gold.',
        'panels':{}}
    for name,data,cases in [('development',dev,dc),('holdout',fresh,fc)]:
        m,rows=evaluate(cases,selected)
        result['panels'][name]={'works':{w:{'nonemptyRanges':len(x[0]),'excludedEmpty':x[3]} for w,x in data.items()},
            'summary':m,'cases':rows,'qualified':m['gainedCorrect']>0 and m['lostCorrect']==m['newWrong']==0}
    return result


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('source',type=Path);a=p.parse_args()
    registry=json.loads(Path(__file__).with_name('alcorpus_works.json').read_text())
    print(json.dumps(run(a.source,registry),indent=1,sort_keys=True))
