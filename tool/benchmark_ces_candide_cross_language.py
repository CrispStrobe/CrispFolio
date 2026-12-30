"""Frozen two-encoder leaf guard on independently aligned CES EL/ES witnesses.

Read full pinned CES groups (including genuine one-sided nulls), then fixed
24-group panels: every twelfth plus every panel containing a null. This
explicit omission-focused sample is not representative; gold groups supply
conditional outer boundaries but never ranks/scores. Multi-unit Cartesian
compatibility is not sure individual-edge gold. No text/vectors published.
"""
import argparse
from collections import Counter, defaultdict
from hashlib import sha1
from itertools import product
import json
from pathlib import Path
import xml.etree.ElementTree as ET

import numpy as np

from benchmark_alibi_semantic_residual import MODEL_PINS, DEVELOPMENT, digest, strict, proposal_features, encode
from benchmark_alibi_natural_leaves import BASE, load_leaves, all_views
from benchmark_alibi_leaf_corroboration import MINILM_PINS, ORIGINAL, cached, encode_e5_bucketed, encode_minilm_bucketed, features, accept
from benchmark_alibi_leaf_rescue import rescue_features, rescue_edges
from benchmark_ces_lexical_residual import norm, require
from benchmark_medieval_narrative_corroboration import make_views

REVISION='12efc3bab7667da6a2757bf14d4025452a1bc31f'
BLOCK=24
SAMPLE_PERIOD=12
PINS={
 'el':('bd0811b892dd351aabe8a9d9f7e056ea26c0b06b','badaa29c0d9b70176466e3bb828e2d821e65b45c','afbf1b2a5fd63c6a8dc52a53e4eb130a52022fb9'),
 'es':('bd0811b892dd351aabe8a9d9f7e056ea26c0b06b','90862fbc65ee1fbaaf2245efdf280239df294da0','cefb4f98c81b839d0daabb732f8251081d6e865f'),
}


def load_ces(root,lang):
    p=root/('Candide_EN-'+lang.upper()); names=('cut_Candide_en.xml',f'cut_Candide_{lang}.xml',f'Candide_sent_align_en-{lang}.xml');raw=[(p/n).read_bytes() for n in names]
    for r,h in zip(raw,PINS[lang]):require(sha1(b'blob '+str(len(r)).encode()+b'\0'+r).hexdigest()==h,'CES pin differs')
    docs=[]
    for r in raw[:2]:
        doc=ET.fromstring(r); units={}
        for s in doc.iter('s'):
            ident=s.get('id');require(ident and ident not in units and len(s) and all(t.tag=='w' and t.text and not len(t) for t in s),'Invalid CES unit')
            units[ident]=' '.join(t.text for t in s)
        docs.append(units)
    idx=[{k:i for i,k in enumerate(d)} for d in docs];gold=ET.fromstring(raw[2]);require(gold.get('fromDoc')=='Candide_en.xml' and gold.get('toDoc')==f'Candide_{lang}.xml','Wrong witness')
    groups=[];seen=[set(),set()]
    for g in gold.iter('link'):
        sides=g.attrib['xtargets'].split(';');require(len(sides)==2,'Wrong CES arity');part=tuple(tuple(s.split()) for s in sides)
        require(any(part),'Empty group')
        for d,ids in enumerate(part):require(len(ids)==len(set(ids)) and not seen[d].intersection(ids) and all(x in idx[d] for x in ids),'Overlapping/unknown CES unit');seen[d].update(ids)
        groups.append(part)
    require(all(set(docs[d])==seen[d] for d in (0,1)),'Incomplete CES coverage')
    null_blocks={i//BLOCK for i,g in enumerate(groups) if not all(g)}
    blocks={};present=[set(),set()];selected=[]
    for lo in range(0,len(groups),BLOCK):
        gid=lo//BLOCK
        if gid%SAMPLE_PERIOD and gid not in null_blocks:continue
        sides=[[],[]]
        for i,g in enumerate(groups[lo:lo+BLOCK],lo):
            for d,ids in enumerate(g):
                if ids:present[d].add(i)
                for ident in ids:sides[d].append((idx[d][ident],idx[d][ident],i,docs[d][ident]))
        for side in sides:side.sort(key=lambda s:s[0])
        if all(sides):blocks[gid]=sides;selected.extend(groups[lo:lo+BLOCK])
    counts=dict(totalGroups=len(groups),totalUnits=list(map(len,docs)),selectedGroups=len(selected),selectedBlocks=len(blocks),
                selectedNullGroups=sum(not all(g) for g in selected),totalNullGroups=sum(not all(g) for g in groups),
                selectedMultiGroups=sum(all(g) and sum(map(len,g))>2 for g in selected),selectedUnits=[sum(len(s[d]) for s in blocks.values()) for d in (0,1)])
    return blocks,present,counts,{n:dict(gitBlob=h,sha256=digest(r),bytes=len(r)) for n,h,r in zip(names,PINS[lang],raw)}


def cases(records,views,e5,seen):
    for w,(blocks,present,_,_) in records.items():
        gids=sorted(blocks)
        for at,g in enumerate(gids):
            near=gids[(at+1)%len(gids)];far=gids[(at+len(gids)//2)%len(gids)]
            for d in (0,1):
                src=blocks[g][d];true=blocks[g][1-d];sv=views[w][g][d]
                x=[np.asarray([e5[s] for s in layer]) for layer in sv]
                all_t=list(range(len(true)));missing=[i for i in all_t if i!=len(true)//2]
                def part(h,ids=None):return h,list(range(len(blocks[h][1-d]))) if ids is None else ids
                scenarios=[('intact',[part(g)]),('near_absent',[part(near)]),('far_absent',[part(far)]),('mixed',[part(g),part(near),part(far)])]
                if missing:scenarios.append(('withheld_member',[part(g,missing)]))
                for name,parts in scenarios:
                    labels=[];bounds=[];tx=[[],[]]
                    for h,ids in parts:
                        lo=len(labels);labels.extend((w,h,j) for j in ids);bounds.append((lo,len(labels)))
                        for k in (0,1):tx[k].extend(views[w][h][1-d][k][j] for j in ids)
                    y=[np.asarray([e5[s] for s in layer]) for layer in tx];raw=x[0]@y[0].T;ctx=x[1]@y[1].T
                    baseline=strict(raw,*BASE);feat=proposal_features(.65*raw+.35*ctx,bounds,baseline)
                    xt,yt=list(map(norm,sv[0])),list(map(norm,tx[0]));ca,cb=Counter(xt),Counter(yt)
                    veto=({i for i,s in enumerate(xt) if ca[s]>1 or s in seen},{j for j,s in enumerate(yt) if cb[s]>1 or s in seen})
                    def correct(i,j):
                        _,h,k=labels[j];return h==g and src[i][2]==blocks[h][1-d][k][2]
                    # No clipped group: a synthetic removed member is absent
                    # from the candidate pool, other compatible edges remain.
                    tc=Counter(blocks[h][1-d][k][2] for _,h,k in labels if h==g)
                    yield dict(w=w,gid=g,d=d,name=name,base=baseline,feat=feat,veto=veto,labels=labels,
                               gold=sum(tc[a[2]] for a in src),ok={(i,j):correct(i,j) for i,j in baseline|{(i,j) for i,j,*_ in feat}},
                               naturalNull={i for i,a in enumerate(src) if a[2] not in present[1-d]})


def result(cases,records,gp,rp):
    totals=Counter();per=defaultdict(Counter);scenarios=defaultdict(Counter);edges=[];distinct=set()
    for c in cases:
        w,g,d=c['w'],c['gid'],c['d'];blocks=records[w][0];z=Counter(gold=c['gold'])
        for e in c['base']:
            z['baselineCorrect' if c['ok'][e] else 'baselineWrong']+=1
            z['baselineNaturalNull']+=int(e[0] in c['naturalNull'])
        def add(i,j,lane):
            _,h,k=c['labels'][j];s=blocks[g][d][i];t=blocks[h][1-d][k];ok=h==g and s[2]==t[2]
            z[lane+('Correct' if ok else 'Wrong')]+=1;z[lane+'NaturalNull']+=int(i in c['naturalNull'])
            edges.append([w,g,d,c['name'],s[0],h,t[0],lane,ok])
            if ok:distinct.add((w,s[0],t[0]) if d==0 else (w,t[0],s[0]))
        for f in c['guard']:
            i,j=f['edge'];z['offeredCorrect' if c['ok'][i,j] else 'offeredWrong']+=1
            if accept(f,gp):add(i,j,'guard')
        for i,j in rescue_edges(c['rescue'],rp):add(i,j,'rescue')
        totals.update(z);per[w].update(z);scenarios[c['name']].update(z)
    keys=('gold','baselineCorrect','baselineWrong','baselineNaturalNull','offeredCorrect','offeredWrong','guardCorrect','guardWrong','guardNaturalNull','rescueCorrect','rescueWrong','rescueNaturalNull')
    t={k:totals[k] for k in keys};t.update(newCorrect=t['guardCorrect']+t['rescueCorrect'],newWrong=t['guardWrong']+t['rescueWrong'],newUnknown=0,lostCorrect=0,uniqueCorrect=len(distinct),safe=not (t['guardWrong'] or t['rescueWrong']))
    return dict(totals=t,perWitness={w:{k:v[k] for k in keys} for w,v in per.items()},perScenario={w:{k:v[k] for k in keys} for w,v in scenarios.items()},changedEdges=edges)


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('source',type=Path);p.add_argument('alibi',type=Path);p.add_argument('e5',type=Path);p.add_argument('minilm',type=Path);p.add_argument('cache',type=Path);p.add_argument('guard',type=Path);p.add_argument('rescue',type=Path);p.add_argument('--threads',type=int,default=4);args=p.parse_args()
    raw=args.guard.read_bytes();guard=json.loads(raw);rr=args.rescue.read_bytes();res=json.loads(rr)
    require(guard['stage']=='development' and res['stage']=='development' and res['guardSha256']==digest(raw) and guard['e5Pins']==MODEL_PINS and guard['minilmPins']==MINILM_PINS,'Wrong frozen receipts')
    gp=guard['selected']['neural'];rp=res['selected'];require(gp is not None,'No selected guard')
    records={w:load_ces(args.source,w) for w in PINS};views,shortened=make_views(records,args.e5)
    strings=list(dict.fromkeys(t for g in views.values() for chunk in g.values() for a in chunk for layer in a for t in layer));raw_strings=list(dict.fromkeys(t for g in views.values() for chunk in g.values() for a in chunk for t in a[0]))
    e5,ea=cached(strings,args.e5,MODEL_PINS,encode_e5_bucketed,args.cache,args.threads);mini,ma=cached(raw_strings,args.minilm,MINILM_PINS,encode_minilm_bucketed,args.cache,args.threads)
    dev=all_views({w:load_leaves(args.alibi,w) for w in DEVELOPMENT});seen={norm(t) for g in dev.values() for chunk in g.values() for a in chunk for t in a[0]}
    cs=list(cases(records,views,e5,seen))
    for c in cs:c['guard']=features(c,views,e5,mini,set());c['rescue']=rescue_features(c,views,e5,mini,gp)
    print(json.dumps(dict(revision=REVISION,sourcePins={w:records[w][3] for w in records},coverage={w:records[w][2] for w in records},blockGroups=BLOCK,samplingPeriod=SAMPLE_PERIOD,
                     guardSha256=digest(raw),rescueSha256=digest(rr),guardPolicy=gp,rescuePolicy=rp,originalPolicy=ORIGINAL,
                     encodings=dict(e5=ea,minilm=ma,contextViewsShortened=shortened),report=result(cs,records,gp,rp),readerPromotion=False),indent=2))


if __name__=='__main__':main()
