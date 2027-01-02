"""Frozen anchored residual completion on human CES sentence groups.

Research only: compatible edges are not sure word/sentence links in multi-
sentence groups. Exact group coverage is reported separately. Unknown and
partial annotation boundaries are never counted as newly correct.
"""
import argparse
from collections import Counter, defaultdict
from itertools import product
import hashlib
import json
from pathlib import Path
import re
import unicodedata
import xml.etree.ElementTree as ET

import numpy as np

from benchmark_cited_semantic import load_vectors, sha
from benchmark_tatoeba_retrieval import csls, mutual, json_bytes
from prepare_transread_span_gold import REVISION, sentences
from prepare_natural_boundary_gold import groups
from semantic_lexical_corroboration import induce

LIMIT = 128
STAGES = {
    'development': ('JaneEyre', 'VoyageAuCentreDeLaTerre'),
    'replay': ('Emma', 'LesTravailleursDeLaMer', 'AlicesAdventuresInWonderland'),
    'fresh': ('LaFauteDeLAbbeMouret', 'TheLastOfTheMohicans'),
}
# Predeclared finite grid. A positive residual margin is a same-encoder
# geometric view, not an independent model. Lexical evidence is separate.
GRID = [
    dict(brackets=b, rawFloor=f, gain=g, pooledGap=p, evidence=e)
    for b,f,g,p,e in product((2,1), (.68,.74,.80), (-.005,0.,.005),
                             (0.,.015), ('context','residual','lexical','both'))
    if b==2 or e!='context'
]


def tokenize(text,lang):
    text=''.join(c for c in unicodedata.normalize('NFKD',text.casefold())
                 if not unicodedata.combining(c))
    terms=set()
    suffixes=('ements','ement','ations','ation','iques','ique','ees','es','s') if lang=='fr' else (
              'ations','ation','ingly','ing','edly','ed','ies','es','s')
    for word in re.findall('[a-z]+',text):
        if len(word)<4:
            continue
        for suffix in suffixes:
            if word.endswith(suffix) and len(word)-len(suffix)>=4:
                word=word[:-len(suffix)]
                break
        terms.add(word)
    return frozenset(terms)


def fingerprint(text):
    return sha(' '.join(re.findall(r'[^\W_]+',''.join(c for c in
        unicodedata.normalize('NFKD',text.casefold()) if not unicodedata.combining(c)))).encode())


def chunks(text):
    words=text.split()
    if not words:
        raise ValueError('Empty sentence')
    n=(len(words)+79)//80
    return [' '.join(words[i*len(words)//n:(i+1)*len(words)//n]) for i in range(n)]


def read_work(source,pins,work):
    docs_dir=work+'_EN-FR'
    names=[f'{docs_dir}/cut_{work}_{l}.xml' for l in ('en','fr')]+[
        f'{docs_dir}/{work}_sent_align_en-fr.xml']
    roots=[]
    for name in names:
        raw=(source/name).read_bytes()
        pin=pins['files'][name]
        if len(raw)!=pin['bytes'] or sha(raw)!=pin['sha256'] or hashlib.sha1(
                b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest()!=pin['gitBlob']:
            raise ValueError('Pinned source differs: '+name)
        roots.append(ET.fromstring(raw))
    docs=[sentences(r) for r in roots[:2]]
    root=roots[2]
    if (root.tag,root.get('fromDoc'),root.get('toDoc'))!=(
            'cesAlign',work+'_en.xml',work+'_fr.xml'):
        raise ValueError('Invalid CES witness')
    return [list(d.values()) for d in docs],groups(root,docs,LIMIT),groups(root,docs,max(map(len,docs))),names


def load_stage(source,pins,stage):
    if pins['revision']!=REVISION:
        raise ValueError('Unexpected corpus revision')
    works={}
    for work in STAGES[stage]:
        docs,clipped,full,names=read_work(source,pins,work)
        works[work]=dict(docs=docs,clipped=clipped,full=full,pins=names)
    return works


def train(works):
    # Complete 1:1 tail groups only, both members beyond independent prefix.
    # No exact normalized prefix repeats, no qualification work.
    excluded={fingerprint(t) for w in works.values() for d in w['docs'] for t in d[:LIMIT]}
    rows=[]
    for name,w in works.items():
        a,b=w['docs']
        for g in w['full']:
            x,y=g['units']
            if g['status']!='covered' or len(x)!=1 or len(y)!=1 or min(x[0],y[0])<LIMIT:
                continue
            s,t=a[x[0]],b[y[0]]
            if fingerprint(s) in excluded or fingerprint(t) in excluded:
                continue
            rows.append((name,tokenize(s,'en'),tokenize(t,'fr')))
    lex=induce(rows,min_docs=3,min_works=2,min_affinity=.20,min_lift=1.6)
    return lex,dict(rows=len(rows),works=list(lex.train_works),
                    associations=len(lex.pairs),associationSha256=sha(json_bytes(lex.pairs)))


def encoding(works):
    strings=list(dict.fromkeys(s for w in works.values()
                            for d in w['docs'] for t in d[:LIMIT] for s in chunks(t)))
    return json_bytes(dict(pairs={'sentences':dict(rows=[dict(source=s,target=s) for s in strings])}))


def normalize(v):
    norm=np.linalg.norm(v)
    if not np.isfinite(norm) or norm<1e-10:
        return None
    return v/norm


def pool(x,w):
    v=normalize(np.average(x,axis=0,weights=w))
    if v is None:
        raise ValueError('Cannot pool cancelled vectors')
    return v


def gap(v,i):
    return float(v[i]-max(np.delete(v,i),default=-np.inf))


def residual_margin(other,extra,parents,j):
    # Project out the content shared with the remaining block. Short residuals
    # are unstable; abstain rather than let normalization inflate them.
    r=extra-(extra@other)*other
    n=np.linalg.norm(r)
    p=parents-(parents@other)[:,None]*other
    norms=np.linalg.norm(p,axis=1)
    if n<.15 or norms[j]<.15:
        return -1.,-1.
    sims=p@(r/n)/np.maximum(norms,1e-10)
    sims[norms<.15]=-1
    return float(sims[j]),gap(sims,j)


def exclusive(fine,coarse,associations):
    # In addition to trained associations, admit identical long normalized
    # tokens (names, cognates) as a language-pair specific independent view.
    hits=[(set().union(*(associations.get(t,set()) for t in terms)) |
           {t for t in terms if len(t)>=5}) & coarse for terms in fine]
    return [len(h-set.union(set(),*(k for j,k in enumerate(hits) if i!=j)))
            for i,h in enumerate(hits)]


def direction(a,b,base,pairs):
    x=np.stack([u['vector'] for u in a])
    y=np.stack([u['vector'] for u in b])
    weights=np.sqrt([u['words'] for u in a])
    raw=x@y.T
    links=dict(base)
    assoc=defaultdict(set)
    for s,t in pairs:
        assoc[s].add(t)
    candidates=[]
    for i,j in sorted(base):
        for size in (2,3,4):
            for start in range(max(0,i-size+1),min(i,len(a)-size)+1):
                ids=list(range(start,start+size))
                extra=[k for k in ids if k!=i]
                if any(k in links for k in extra):
                    continue
                bracket=sum((links.get(start-1)==j-1 and j>0,
                             links.get(start+size)==j+1 and j+1<len(b)))
                if not bracket:
                    continue
                v=pool(x[ids],weights[ids])
                score=float(v@y[j])
                whole_gap=gap(v@y.T,j)
                gains=[];res=[];rg=[]
                for k in extra:
                    others=[n for n in ids if n!=k]
                    other=pool(x[others],weights[others])
                    gains.append(score-float(other@y[j]))
                    value,margin=residual_margin(other,x[k],y,j)
                    res.append(value);rg.append(margin)
                lexical=exclusive([a[k]['terms'] for k in ids],b[j]['terms'],assoc)
                candidates.append(dict(edges=frozenset((k,j) for k in ids),
                    brackets=bracket,rawFloor=min(float(raw[k,j]) for k in extra),
                    gain=min(gains),pooledGap=whole_gap, residual=min(res),
                    residualGap=min(rg),lexical=min(lexical[ids.index(k)] for k in extra)))
    return candidates


def features(a,b,pairs):
    base=mutual(csls(np.stack([u['vector'] for u in a])@np.stack([u['vector'] for u in b]).T))
    forward=direction(a,b,base,pairs)
    backward=direction(b,a,{(j,i) for i,j in base},[(y,x) for x,y in pairs])
    for g in backward:
        g['edges']=frozenset((j,i) for i,j in g['edges'])
    return base,forward+backward


def propose(base,candidates,policy):
    if policy is None:
        return set(base)
    blocks=[]
    for c in candidates:
        if (c['brackets']<policy['brackets'] or c['rawFloor']<policy['rawFloor']
                or c['gain']<policy['gain'] or c['pooledGap']<=policy['pooledGap']):
            continue
        if policy['evidence'] in ('lexical','both') and c['lexical']<1:
            continue
        if policy['evidence'] in ('residual','both') and (c['residual']<.10 or c['residualGap']<=0):
            continue
        blocks.append(c['edges'])
    # Nested admissible blocks may be extended, but incomparable conflicts
    # are rejected whole. Never replace or delete an established link.
    blocks=set(blocks)
    maximal=[b for b in blocks if not any(b<c for c in blocks)]
    result=set(base)
    for b in maximal:
        x,y=map(set,zip(*b))
        if sum(bool(x&{i for i,j in c} or y&{j for i,j in c}) for c in maximal)==1:
            result.update(b)
    return result


def scenarios(works):
    rosters={name: [[(name,i) for i in range(min(LIMIT,len(d))) ] for d in w['docs']]
             for name,w in works.items()}
    for name,(a,b) in rosters.items():
        yield name+'/natural',a,b
        yield name+'/source-omissions',[u for i,u in enumerate(a) if i%7],b
        yield name+'/target-omissions',a,[u for i,u in enumerate(b) if i%7]
        for other,(x,y) in rosters.items():
            if name==other:
                continue
            yield name+'/cross/'+other,a,y
            yield name+'/mixed/'+other,a,b+y


def gold_for(works,a,b):
    # Only independently closed groups are positive reference compatibility.
    # Cross-work, explicit absence, or incompatible closed/partial groups
    # are errors; new edges involving clipped truth are conservatively unknown.
    good,unknown=set(),set()
    by_a={r:i for i,r in enumerate(a)}
    by_b={r:j for j,r in enumerate(b)}
    complete=[]
    for name,w in works.items():
        for g in w['clipped']:
            x,y=[{(name,i) for i in side} for side in g['units']]
            xx={by_a[r] for r in x if r in by_a}
            yy={by_b[r] for r in y if r in by_b}
            if g['status']=='covered':
                good.update(product(xx,yy))
                if xx and yy and len(xx)==len(x) and len(yy)==len(y):
                    complete.append((xx,yy))
            elif g['status'] in ('partial','unknown'):
                unknown.update((i,j) for i in xx for j,r in enumerate(b) if r[0]==name)
                unknown.update((i,j) for j in yy for i,r in enumerate(a) if r[0]==name)
    unknown-=good
    return good,unknown,complete


def group_count(edges,complete):
    # Exact span coverage: every unit has an incident in-group edge and
    # neither side has an external incident edge. No Cartesian certainty.
    return sum({i for i,j in edges if j in y}==x and
               {j for i,j in edges if i in x}==y for x,y in complete)


def evaluate(cases,policy,details=False):
    totals=Counter();records={}
    for key,a,b,good,unknown,complete,base,feat in cases:
        out=propose(base,feat,policy)
        extra=out-base
        wrong=lambda e:e-good-unknown
        row=dict(compatibleGold=len(good),closedGroups=len(complete),
            baselineCorrect=len(base&good),baselineWrong=len(wrong(base)),baselineUnknown=len(base&unknown),
            baselineGroups=group_count(base,complete),correct=len(out&good),wrong=len(wrong(out)),
            unknown=len(out&unknown),groups=group_count(out,complete),
            gainedCorrect=len(extra&good),newWrong=len(wrong(extra)),
            newUnknown=len(extra&unknown),lostCorrect=len((base-out)&good))
        row['gainedGroups']=row['groups']-row['baselineGroups']
        totals.update(row)
        if details:
            def refs(e):
                return [[a[i],b[j]] for i,j in sorted(e)]
            records[key]=dict(row,addedCorrect=refs(extra&good),
                              addedWrong=refs(wrong(extra)),addedUnknown=refs(extra&unknown))
    return dict(totals=dict(totals),cases=records)


def safe(row):
    return row['newWrong']==row['newUnknown']==row['lostCorrect']==0 and row['gainedGroups']>=0


def score(works,directory,lex):
    raw=encoding(works)
    if (directory/'encoding.json').read_bytes()!=raw:
        raise ValueError('Encoding sequence changed')
    vectors,va=load_vectors(directory,json.loads(raw),sha(raw))
    units={}
    for name,w in works.items():
        sides=[]
        for lang,d in zip(('en','fr'),w['docs']):
            side=[]
            for text in d[:LIMIT]:
                rs=chunks(text)
                side.append(dict(vector=pool(np.stack([vectors[r] for r in rs]),
                        [len(r.split()) for r in rs]),terms=tokenize(text,lang),words=len(text.split())))
            sides.append(side)
        units[name]=sides
    pairs=[(x,y) for x,y,*_ in lex.pairs]
    records=[]
    for key,a,b in scenarios(works):
        base,feat=features([units[w][0][i] for w,i in a],[units[w][1][j] for w,j in b],pairs)
        good,unknown,complete=gold_for(works,a,b)
        records.append((key,a,b,good,unknown,complete,base,feat))
    return records,dict(regionInputSha256=sha(raw),**va)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action',choices=('prepare','score'))
    parser.add_argument('stage',choices=STAGES)
    parser.add_argument('source',type=Path)
    parser.add_argument('pins',type=Path)
    parser.add_argument('output',type=Path)
    parser.add_argument('--frozen',type=Path)
    args=parser.parse_args()
    if (args.stage=='development')==bool(args.frozen):
        parser.error('Qualification requires frozen development; development does not accept a frozen receipt')
    pins=json.loads(args.pins.read_bytes())
    works=load_stage(args.source,pins,args.stage)
    args.output.mkdir(parents=True,exist_ok=True)
    if args.action=='prepare':
        raw=encoding(works)
        (args.output/'encoding.json').write_bytes(raw)
        print(args.stage,len(json.loads(raw)['pairs']['sentences']['rows']),sha(raw))
        return
    dev=load_stage(args.source,pins,'development')
    lex,la=train(dev)
    identity=dict(scorerSha256=sha(Path(__file__).read_bytes()),revision=REVISION,limit=LIMIT,
                  devPins={n:pins['files'][n] for w in dev.values() for n in w['pins']},lexicon=la)
    if args.stage!='development':
        frozen_raw=args.frozen.read_bytes()
        frozen=json.loads(frozen_raw)
        if frozen['identity']!=identity:
            raise ValueError('Frozen development identity differs')
        dev_text={fingerprint(t) for w in dev.values() for d in w['docs'] for t in d}
        test_text={fingerprint(t) for w in works.values() for d in w['docs'] for t in d[:LIMIT]}
        # Common short literary utterances can repeat in unrelated works.
        # Audit their number without using them to fit or select the policy.
        overlap=len(dev_text&test_text)
    cases,audit=score(works,args.output,lex)
    stagepins={n:pins['files'][n] for w in works.values() for n in w['pins']}
    if args.stage=='development':
        grid=[dict(policy=p,totals=evaluate(cases,p)['totals']) for p in GRID]
        eligible=[r for r in grid if safe(r['totals']) and r['totals']['gainedCorrect']>0]
        def choose(rows):
            return max(rows,key=lambda r:(r['totals']['gainedGroups'],r['totals']['gainedCorrect'],
                    r['policy']['evidence'] in ('both','lexical'),r['policy']['brackets']))['policy'] if rows else None
        selected=choose(eligible)
        independent=choose([r for r in eligible if r['policy']['evidence'] in ('both','lexical')])
        result=dict(identity=identity,audit=audit,pins=stagepins,grid=grid,
                    selected=selected,independent=independent,
                    result=evaluate(cases,selected,True),independentResult=evaluate(cases,independent,True))
    else:
        selected,independent=frozen['selected'],frozen['independent']
        def audit_repeated(view):
            repeated=0
            for row in view['cases'].values():
                row['gainedWithDevelopmentTextRepeat']=sum(
                    fingerprint(works[wa]['docs'][0][i]) in dev_text or
                    fingerprint(works[wb]['docs'][1][j]) in dev_text
                    for (wa,i),(wb,j) in row['addedCorrect'])
                repeated+=row['gainedWithDevelopmentTextRepeat']
            view['totals']['gainedWithDevelopmentTextRepeat']=repeated
            return view
        result=dict(identity=identity,audit=audit,pins=stagepins,normalizedTextOverlap=overlap,
                    frozenSha256=sha(frozen_raw),selected=selected,independent=independent,
                    result=audit_repeated(evaluate(cases,selected,True)),
                    independentResult=audit_repeated(evaluate(cases,independent,True)))
    (args.output/'receipt.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
    print(args.stage,selected,result['result']['totals'],'independent',independent,result['independentResult']['totals'])


if __name__=='__main__':
    main()
