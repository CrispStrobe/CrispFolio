"""Natural human-annotated ALIBI leaf constituents, conditional on outer chunks.

Phrase boundaries are supplied by the annotation; gold is exact leaf ID
correspondence, not Cartesian word support. Test synthetic missing members,
nearby and cross-work candidate chunks without exposing leaf IDs to the scorer.
"""
import argparse
from collections import Counter, defaultdict
from itertools import product
import json
from pathlib import Path
import re
import time
import xml.etree.ElementTree as ET

import numpy as np

from benchmark_alibi_semantic_residual import (
    REVISION, MODEL_REVISION, MODEL_PINS, DEVELOPMENT, QUALIFICATION,
    digest, encode, strict, proposal_features, proposed,
)
from benchmark_ces_lexical_residual import norm, require

NS = {'t': 'http://transread.limsi.fr'}
XML = {
    'LaBarbeBleue_BlueBeard': ('BarbeBleue_BlueBeard.ali.xml','388206ee21521cd5047a9150806d66f163f7eff0cc1015371cbdc07b38428e88'),
    'ChatBotte_MasterCat': ('ChatBotte_MasterCat.ali.xml','cfdab161b0383fa0bd8d1cb9430ae95c1e8d7d6e28b42a5070bbf44d98275949'),
    'LaDerniereClasse_TheLastLesson': ('Laderniereclasse_Thelastlesson.ali.xml','831644a09ae408e9dfb6622bb5f3cb1e6a250bc42107e6320fb66c1db53d8aa1'),
    'LAuberge_TheInn': ('LAuberge_TheInn.ali.xml','9455146f7046aa37b0edcff34a25207211c5f6a035a3c7b4883ecb547b353ede'),
    'LaVision_TheVision': ('LaVision_TheVision.ali.xml','e35aaad2601fdbdd5d8a8a640a40af8d78d2d8fa6e2c489f2f4de0f0bd8307d7'),
}
BASE = (.76,.01)
# Natural leaf: raw phrase reciprocal baseline, additional context score only
# for residuals. Same local geometry and no-rematching semantics. Strict
# development gate includes explicit synthetic missing-member and decoy cases.
GRID = tuple(product((2,3,4,8),(.10,.20),(.76,.80,.84,.88),(.01,.025,.05),(.005,.015)))


def load_leaves(root, work):
    file,pin=XML[work]; raw=(root/'dat'/file).read_bytes()
    require(digest(raw)==pin,'Changed hierarchy: '+work)
    doc=ET.fromstring(raw); chunks={}; audit=Counter()
    for g in doc.findall('t:linkList[@level="chunk"]/t:linkGroup',NS):
        gid=int(g.attrib['id']); require(gid not in chunks,'Repeated chunk')
        links=g.findall('t:link',NS); ids={e.attrib['id'] for e in links}
        require(len(ids)==len(links),'Repeated link')
        parents={e.attrib['parentID'] for e in links}
        require(parents<=ids|{'ROOT'},'Unknown parent')
        if not links: audit['emptyChunks']+=1; continue
        groups=[[],[]]; occupied=[set(),set()]
        for link in links:
            ident=link.attrib['id']; m=re.fullmatch(r'(\d+)\.(\d+)_(\d+)-(\d+)_(\d+)-(\d+)',ident)
            require(m is not None and int(m[1])==gid,'Invalid span id')
            if ident in parents: continue
            spans=link.findall('t:docSpan',NS)
            require(len(spans)==2 and link.attrib['certainty']=='1','Unexpected link certainty or arity')
            for k,sp in enumerate(spans):
                start,end=int(m[3+k*2]),int(m[4+k*2]); indices=set(range(start,end+1))
                lang=('fr','en')[k]; text=' '.join((sp.text or '').split())
                require(text and indices and not (indices&occupied[k]) and
                        sp.attrib['beginPos'].startswith('doc_'+lang+' ') and
                        sp.attrib['endPos'].startswith('doc_'+lang+' '),'Invalid/overlap leaf')
                occupied[k].update(indices); groups[k].append((start,end,ident,text))
            audit['leafPairs']+=1
            audit['multiTokenLeafPairs']+=int(int(m[4])>int(m[3]) or int(m[6])>int(m[5]))
        # Sort each witness separately. Gold IDs never used to order second side.
        for k in (0,1): groups[k].sort(key=lambda s:s[0])
        require(len(groups[0])==len(groups[1]) and groups[0],'Empty leaf chunk')
        chunks[gid]=groups
    audit['chunks']=len(chunks)
    return chunks,dict(audit),dict(sha256=pin,bytes=len(raw),file=file)


def text_views(groups):
    """Local phrase context from adjacent visible annotated leaves only."""
    s=[v[3] for v in groups]
    return s,[' '.join(s[max(0,i-2):i+3]) for i in range(len(s))]


def all_views(records):
    return {w:{gid:[text_views(side) for side in sides] for gid,sides in groups.items()}
            for w,(groups,_,_) in records.items()}


def make_cases(records, views, vec, queries, seen):
    for w in queries:
        chunks=records[w][0]
        gids=sorted(chunks)
        decoy_work=next(x for x in DEVELOPMENT if x!=w)
        decoys=sorted(records[decoy_work][0])
        for at,gid in enumerate(gids):
            groups=chunks[gid]; near=gids[(at+1)%len(gids)]
            foreign=(decoy_work,decoys[at%len(decoys)])
            for d in (0,1):
                src_views=views[w][gid][d]; src=groups[d]; true=groups[1-d]
                # Drop the deterministic middle target leaf, not chosen by model/gold outcome.
                all_true=list(range(len(true))); deleted=[j for j in all_true if j!=len(true)//2]
                def part(work,chunk,indices=None):
                    side=records[work][0][chunk][1-d]
                    return (work,chunk,list(range(len(side))) if indices is None else indices)
                scenarios=[('intact',[part(w,gid)]),('missing_member',[part(w,gid,deleted)]) if deleted else None,
                           ('near_absent',[part(w,near)]),('cross_absent',[part(*foreign)]),
                           ('mixed',[part(w,gid),part(w,near),part(*foreign)])]
                for item in scenarios:
                    if item is None:continue
                    name,parts=item; labels=[]; parents=[]; tx=[[],[]]
                    for v,c,inds in parts:
                        if not inds:continue
                        lo=len(labels); labels.extend((v,c,j) for j in inds); parents.append((lo,len(labels)))
                        for k in (0,1): tx[k].extend(views[v][c][1-d][k][j] for j in inds)
                    x=[np.asarray([vec[s] for s in t]) for t in src_views]
                    y=[np.asarray([vec[s] for s in t]) for t in tx]
                    raw=x[0]@y[0].T; context=x[1]@y[1].T
                    baseline=strict(raw,*BASE)
                    # No forced pairing by outer-chunk size. Context is independent
                    # within each witness, never a translated pair fed to model.
                    combined=.65*raw+.35*context
                    feat=proposal_features(combined,parents,baseline)
                    # Veto repeats qualified on full roster; do not rematch.
                    a,b=[list(map(norm,t)) for t in (src_views[0],tx[0])]
                    ca,cb=Counter(a),Counter(b)
                    veto=({i for i,s in enumerate(a) if ca[s]>1 or s in seen},
                          {j for j,s in enumerate(b) if cb[s]>1 or s in seen})
                    def correct(i,j):
                        v,c,k=labels[j]; return (v,c)==(w,gid) and src[i][2]==true[k][2]
                    gold=sum((v,c)==(w,gid) for v,c,k in labels)
                    yield dict(w=w,gid=gid,d=d,name=name,base=baseline,feat=feat,veto=veto,
                               labels=labels,gold=gold,ok={e:correct(*e) for e in baseline|{(i,j) for i,j,*_ in feat}},
                               multi={i for i,s in enumerate(src) if s[1]>s[0]})


def report(cases,policy,detail=False):
    totals=Counter(); per=defaultdict(Counter); unique=set(); multi=set(); changes=[]
    for c in cases:
        z=Counter(gold=c['gold'],baselineCorrect=sum(c['ok'][e] for e in c['base']),
                  baselineWrong=sum(not c['ok'][e] for e in c['base']))
        added=proposed(c['feat'],c['base'],c['veto'],policy)
        for i,j in sorted(added):
            v,chunk,k=c['labels'][j]; correct=c['ok'][i,j]; z['newCorrect' if correct else 'newWrong']+=1
            if correct:
                key=(c['w'],c['gid'],i,k) if c['d']==0 else (c['w'],c['gid'],k,i); unique.add(key)
                if i in c['multi']:multi.add(key)
            if detail:changes.append([c['w'],c['gid'],c['d'],c['name'],i,v,chunk,k,correct])
        totals.update(z);per[c['w']].update(z)
    t={k:totals[k] for k in ('gold','baselineCorrect','baselineWrong','newCorrect','newWrong')}
    t.update(newUnknown=0,lostCorrect=0,uniqueCorrect=len(unique),uniqueMultiTokenSource=len(multi),safe=not t['newWrong'])
    return dict(totals=t,perWork={w:dict(p) for w,p in per.items()},changes=changes) if detail else t


def select(cases):
    rows=[dict(policy=p,totals=report(cases,p)) for p in GRID]
    safe=[r for r in rows if r['totals']['safe'] and r['totals']['newCorrect']]
    best=max(safe,key=lambda r:(r['totals']['uniqueCorrect'],r['totals']['newCorrect'],
              -r['policy'][0],-r['policy'][1],r['policy'][2],-r['policy'][3],r['policy'][4])) if safe else None
    return best['policy'] if best else None,rows


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('stage',choices=('development','qualification'))
    p.add_argument('source',type=Path);p.add_argument('model',type=Path);p.add_argument('--frozen',type=Path)
    p.add_argument('--threads',type=int,default=2);args=p.parse_args(); q=args.stage=='qualification'
    frozen=None
    if q:
        require(args.frozen is not None,'Freeze development first');raw=args.frozen.read_bytes();frozen=json.loads(raw)
        require(frozen['stage']=='development' and frozen['modelPins']==MODEL_PINS and frozen['revision']==REVISION and tuple(frozen['baseline'])==BASE,'Bad frozen receipt')
    works=DEVELOPMENT+QUALIFICATION if q else DEVELOPMENT
    records={w:load_leaves(args.source,w) for w in works};views=all_views(records)
    strings=list(dict.fromkeys(t for w in works for g in views[w].values() for side in g for layer in side for t in layer))
    start=time.monotonic();vectors,audit=encode(strings,args.model,threads=args.threads);audit['seconds']=round(time.monotonic()-start,2)
    vec=dict(zip(strings,vectors));seen={norm(t) for w in DEVELOPMENT for g in views[w].values() for side in g for t in side[0]} if q else set()
    cases=list(make_cases(records,views,vec,QUALIFICATION if q else DEVELOPMENT,seen))
    policy,grid=(frozen['selected'],None) if q else select(cases)
    result=dict(stage=args.stage,revision=REVISION,modelRevision=MODEL_REVISION,modelPins=MODEL_PINS,
                sourcePins={w:records[w][2] for w in works},annotations={w:records[w][1] for w in works},encoding=audit,
                baseline=BASE,selected=policy,grid=grid,report=report(cases,policy,True),readerPromotion=False)
    if q:result['frozenSha256']=digest(raw)
    print(json.dumps(result,indent=2,ensure_ascii=False))


if __name__=='__main__':main()
