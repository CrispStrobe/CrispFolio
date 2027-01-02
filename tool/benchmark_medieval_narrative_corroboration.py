"""Frozen ALIBI leaf corroboration on new medieval narrative-unit witnesses.

Parallelium annotation metadata is CC BY-NC-SA 4.0: local noncommercial
research only. Do not copy texts, group IDs or changed-edge lists into a
product or receipt. Aggregate counts and a digest of exact adjudicated changes
are reported. Its edited-for-manual-alignment mode is a provisional semantic
narrative reference, not independently verified final word/phrase gold.
"""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path

import numpy as np

from benchmark_alibi_semantic_residual import MODEL_PINS, digest, strict, proposal_features, proposed, encode
from benchmark_alibi_natural_leaves import BASE, load_leaves, all_views, DEVELOPMENT
from benchmark_alibi_leaf_corroboration import (
    MINILM_PINS, MINILM_REVISION, ORIGINAL, cached, encode_e5_bucketed, encode_minilm_bucketed, features, accept,
)
from benchmark_ces_lexical_residual import norm, require

REVISION='9b0d32347d24d3157c939de6fbad7707145d4f88'
BLOCK=24
SAMPLE_PERIOD=8
WORKS={
    'catilina':('catilina/catilina.json','la_catilina','es_catilina','b73c10ffb7113e21d5cf039f1e0b9e1e185879eabb5d7f98d6b417a81d384ab4'),
    'regimine':('gdr/gdr.json','la_regimine','es_regimine','95a10e444eecf68d692a49576fac5b37f2ac322df9629ffcc2c849492365a86f'),
    'magdalena':('legenda_aurea/magdalena/magdalena.json','la_magda_mirabile','es_magda_transcript','45ea3c8445555559b3383d5d72d894981dc726b772d58a63d2ff4b3a5a7d08c2'),
    'melusine':('melusine/melusine.json','fr_melusine','en_melusine','a37d0d4a2aac2b61117565a8a13cdb1069411c2ac4d8718dd49c53200afdd171'),
    'sidrac':('sidrac/sidrac.json','fr_sidrac','en_sidrac','8b7b5e350784a4f20c2a8a4803e8317805a03a315dda5293d5cc4da427008196'),
}


def load_narrative(root,w):
    file,a,b,pin=WORKS[w]; raw=(root/'data'/'medieval_prose'/file).read_bytes()
    require(digest(raw)==pin,'Changed narrative source: '+w)
    obj=json.loads(raw);require(obj['mode']=='edited_for_manual_alignment','Unexpected source mode')
    rows=obj['alignement_id'];require(isinstance(rows,dict) and rows,'No reference groups')
    blocks={};present=[set(),set()];counts=Counter(rows=len(rows));
    for i,(ident,groups) in enumerate(rows.items()):
        require(isinstance(ident,str) and len(groups)==1 and isinstance(groups[0],dict),'Unexpected group format')
        block=blocks.setdefault(i//BLOCK,[[],[]]);g=groups[0]
        for k,key in enumerate((a,b)):
            if key not in g:continue
            text=g[key];require(isinstance(text,str) and text.strip(),'Blank narrative unit')
            present[k].add(ident);block[k].append((i,i,ident,' '.join(text.split())))
    # Conditional retrieval needs nonempty sides; record omitted blocks rather
    # than invent labels from missing version fields.
    counts['pairedGroups']=len(present[0]&present[1]);counts['leftOnlyUnknown']=len(present[0]-present[1]);counts['rightOnlyUnknown']=len(present[1]-present[0])
    available={g:sides for g,sides in blocks.items() if all(sides)}
    require(available,'No paired narrative panels')
    usable={g:sides for g,sides in available.items() if g%SAMPLE_PERIOD==0 or g in (min(available),max(available))}
    counts['unpairedBlocks']=len(blocks)-len(available);counts['pairedBlocks']=len(available);counts['sampledBlocks']=len(usable)
    counts['pairedGroupsEvaluated']=sum(len({x[2] for x in a}&{x[2] for x in b}) for a,b in usable.values())
    return usable,present,dict(counts),dict(sha256=pin,bytes=len(raw),path=file,versions=[a,b],mode=obj['mode'])


def make_views(records,model):
    from tokenizers import Tokenizer
    t=Tokenizer.from_file(str(model/'tokenizer.json'));t.no_truncation();out={};shortened=0
    for w,(blocks,*_) in records.items():
        out[w]={}
        for g,sides in blocks.items():
            spans=[]
            for side in sides:
                s=[v[3] for v in side];context=[]
                for i,text in enumerate(s):
                    # No truncation. Drop only exterior context units until
                    # the full source unit plus context fits the encoder.
                    n=2
                    while True:
                        c=' '.join(s[max(0,i-n):i+n+1]);size=len(t.encode('passage: '+c).ids)
                        if size<=512:break
                        require(n>0,'Overlength individual E5 narrative unit');n-=1
                    shortened+=int(n<2);context.append(c)
                spans.append([s,context])
            out[w][g]=spans
    return out,shortened


def language_pair(w):return tuple(v.split('_')[0] for v in WORKS[w][1:3])


def make_cases(records,views,e5,seen):
    for w,(blocks,present,_,_) in records.items():
        gids=sorted(blocks);rivals=[v for v in records if v!=w and language_pair(v)==language_pair(w)]
        require(rivals,'Missing same-language decoy work')
        for at,g in enumerate(gids):
            grp=blocks[g];near=gids[(at+1)%len(gids)];other=rivals[at%len(rivals)];other_ids=sorted(records[other][0]);foreign=(other,other_ids[at%len(other_ids)])
            for d in (0,1):
                src=grp[d];tv=views[w][g][d]
                x=[np.asarray([e5[s] for s in layer]) for layer in tv]
                true=grp[1-d];indices=list(range(len(true)));missing=[i for i in indices if i!=len(true)//2]
                def part(v,c,js=None):
                    return v,c,list(range(len(records[v][0][c][1-d]))) if js is None else js
                scenarios=[('intact',[part(w,g)]),('near_absent',[part(w,near)]),('cross_absent',[part(*foreign)]),('mixed',[part(w,g),part(w,near),part(*foreign)])]
                if missing:scenarios.append(('withheld_member',[part(w,g,missing)]))
                for name,parts in scenarios:
                    labels=[];bounds=[];tx=[[],[]]
                    for v,c,js in parts:
                        lo=len(labels);labels.extend((v,c,j) for j in js);bounds.append((lo,len(labels)))
                        for k in (0,1):tx[k].extend(views[v][c][1-d][k][j] for j in js)
                    y=[np.asarray([e5[s] for s in layer]) for layer in tx]
                    raw=x[0]@y[0].T;ctx=x[1]@y[1].T
                    baseline=strict(raw,*BASE);feat=proposal_features(.65*raw+.35*ctx,bounds,baseline)
                    xt,yt=list(map(norm,tv[0])),list(map(norm,tx[0]));ca,cb=Counter(xt),Counter(yt)
                    veto=({i for i,s in enumerate(xt) if ca[s]>1 or s in seen},{j for j,s in enumerate(yt) if cb[s]>1 or s in seen})
                    def outcome(i,j):
                        v,c,k=labels[j];a=src[i][2];b=records[v][0][c][1-d][k][2]
                        if (v,c)!=(w,g):return 'wrong'
                        if a==b:return 'correct'
                        # Missing source/target version is unreviewable, not
                        # an explicitly annotated natural null.
                        if a not in present[1-d] or b not in present[d]:return 'unknown'
                        return 'wrong'
                    gold=len({v[2] for v in src}&{records[a][0][c][1-d][j][2] for a,c,j in labels if (a,c)==(w,g)})
                    outcomes={(i,j):outcome(i,j) for i,j in baseline|{(i,j) for i,j,*_ in feat}}
                    yield dict(w=w,gid=g,d=d,name=name,base=baseline,feat=feat,veto=veto,labels=labels,gold=gold,
                               outcomes=outcomes)


def evaluate(cases,records,policy):
    totals=Counter();per=defaultdict(Counter);scenarios=defaultdict(Counter);unique=set();exact=[]
    for c in cases:
        count=Counter(gold=c['gold'])
        for e in c['base']:count['baseline'+c['outcomes'][e].title()]+=1
        for f in c['guard']:
            i,j=f['edge'];kind=c['outcomes'][i,j];count['offered'+kind.title()]+=1
            if policy is None or not accept(f,policy):continue
            count['new'+kind.title()]+=1
            w,g,d=c['w'],c['gid'],c['d'];v,h,k=c['labels'][j];a=records[w][0][g][d][i][2];b=records[v][0][h][1-d][k][2]
            exact.append((w,g,d,c['name'],a,v,h,b,kind))
            if kind=='correct':unique.add((w,a))
        totals.update(count);per[c['w']].update(count);scenarios[c['name']].update(count)
    keys=('gold','baselineCorrect','baselineWrong','baselineUnknown','offeredCorrect','offeredWrong','offeredUnknown','newCorrect','newWrong','newUnknown')
    t={k:totals[k] for k in keys};t.update(lostCorrect=0,uniqueCorrect=len(unique),safe=not (t['newWrong'] or t['newUnknown']))
    return dict(totals=t,perWork={w:{k:v[k] for k in keys} for w,v in per.items()},
                perScenario={w:{k:v[k] for k in keys} for w,v in scenarios.items()},
                changedEdgeSha256=digest(json.dumps(sorted(exact),ensure_ascii=False,separators=(',',':')).encode()))


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('source',type=Path);p.add_argument('alibi',type=Path);p.add_argument('e5',type=Path);p.add_argument('minilm',type=Path);p.add_argument('cache',type=Path);p.add_argument('frozen',type=Path);p.add_argument('--threads',type=int,default=4);args=p.parse_args()
    raw=args.frozen.read_bytes();frozen=json.loads(raw)
    require(frozen['stage']=='development' and frozen['e5Pins']==MODEL_PINS and frozen['minilmPins']==MINILM_PINS and tuple(frozen['originalPolicy'])==ORIGINAL,'Changed frozen policy')
    policy=frozen['selected']['neural'];require(policy is not None and not policy[-1],'No transferable neural policy')
    records={w:load_narrative(args.source,w) for w in WORKS};views,shortened=make_views(records,args.e5)
    strings=list(dict.fromkeys(t for g in views.values() for chunk in g.values() for a in chunk for layer in a for t in layer))
    raw_strings=list(dict.fromkeys(t for g in views.values() for chunk in g.values() for a in chunk for t in a[0]))
    e5,ea=cached(strings,args.e5,MODEL_PINS,encode_e5_bucketed,args.cache,args.threads);mini,ma=cached(raw_strings,args.minilm,MINILM_PINS,encode_minilm_bucketed,args.cache,args.threads)
    dev=all_views({w:load_leaves(args.alibi,w) for w in DEVELOPMENT});seen={norm(t) for g in dev.values() for chunk in g.values() for a in chunk for t in a[0]}
    cases=list(make_cases(records,views,e5,seen))
    for c in cases:c['guard']=features(c,views,e5,mini,set())
    result=dict(revision=REVISION,license='CC BY-NC-SA 4.0 alignment metadata; local noncommercial research only',referenceMode='edited_for_manual_alignment; provisional narrative groups, not sure words',
                e5Pins=MODEL_PINS,minilmRevision=MINILM_REVISION,minilmPins=MINILM_PINS,frozenSha256=digest(raw),policy=policy,originalPolicy=ORIGINAL,
                blockRows=BLOCK,samplingPeriod=SAMPLE_PERIOD,sourcePins={w:records[w][3] for w in WORKS},coverage={w:records[w][2] for w in WORKS},
                encodings=dict(e5=ea,minilm=ma,contextViewsShortened=shortened),report=evaluate(cases,records,policy),readerPromotion=False)
    print(json.dumps(result,indent=2,ensure_ascii=False))


if __name__=='__main__':main()
