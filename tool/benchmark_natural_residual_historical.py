"""Cross-language replay of the frozen CES policies on cited historical ranges.

Actual edition offsets restore reading order *only in preparation*, after the
previous benchmark's deliberate independent shuffling. The scorer sees only
ordered texts, vectors and lexical terms, never shared Arabic reference cuts.
This is a replay of earlier Arabic–Latin folds, not a new held-out selection.
"""
import argparse
from collections import defaultdict
import json
from pathlib import Path

import numpy as np

import benchmark_natural_residual as residual
import benchmark_complementary_coverage as coverage
from benchmark_cited_semantic import (read_stage,load_vectors,train_lexicon,
        text_fingerprints,scenarios,natural_scenarios,stage_audit,sha)
from semantic_lexical_corroboration import tokens


def components(good):
    left=defaultdict(set);right=defaultdict(set)
    for i,j in good:
        left[i].add(j)
        right[j].add(i)
    result=[]
    seen=set()
    for i in sorted(left):
        if i in seen:
            continue
        a,b={i},set()
        while True:
            new_b=set.union(set(),*(left[k] for k in a))
            new_a=set.union(set(),*(right[k] for k in new_b))
            if a==new_a and b==new_b:
                break
            a,b=new_a,new_b
        seen.update(a)
        result.append((a,b))
    return result


def ordered(rows,positions):
    # The positions are local edition token or paragraph offsets, not gold
    # reference interval indices. Equal-start competing cuts are invalid.
    if len({positions[u[2]] for u in rows})!=len(rows):
        raise ValueError('Ambiguous edition order')
    return sorted(rows,key=lambda u:positions[u[2]])


def cited_cases(data,stage,vectors,pairs):
    if stage in ('natural','confirmation'):
        positions=[{},{}]
        for name,p in data['pairs'].items():
            for r in p['rows']:
                ref=name+':'+r['id']
                for side,lang in enumerate(('arabic','latin')):
                    positions[side][ref]=r[lang][0]
        all_cases=[(k,ordered(a,positions[0]),ordered(b,positions[1]))
                   for k,a,b in natural_scenarios(data)]
    else:
        all_cases=[]
        for name,p in data['pairs'].items():
            positions=[{r['id']:r[lang][0] for r in p['rows']}
                       for lang in ('arabic','latin')]
            all_cases.extend((name+'/'+k,ordered(a,positions[0]),ordered(b,positions[1]))
                             for k,a,b in scenarios(p))
    def unit(row,lang):
        return dict(vector=vectors[row[0]],words=len(row[0].split()),terms=tokens(row[0],lang))
    return prepared(all_cases,unit,pairs)


def prepared(all_cases,unit,pairs):
    records=[]
    for key,a,b in all_cases:
        base,feat=residual.features([unit(u,'ar') for u in a],[unit(u,'la') for u in b],pairs)
        good={(i,j) for i,u in enumerate(a) for j,v in enumerate(b) if u[1]&v[1]}
        records.append((key,[u[2] for u in a],[u[2] for u in b],good,set(),
                        components(good),base,feat))
    return records


def saffar_cases(source,cache,pairs):
    cases,audit=coverage.saffar(source)
    raw=(cache/'encoding.json').read_bytes()
    data=json.loads(raw)
    expected=list(dict.fromkeys(r for _,a,b in cases for u in a+b for r in coverage.regions(u[0])))
    if [r['source'] for r in data['pairs']['regions']['rows']]!=expected:
        raise ValueError('Changed region encoding sequence')
    vectors,va=load_vectors(cache,data,sha(raw))
    def unit(row,lang):
        rs=coverage.regions(row[0])
        return dict(vector=coverage.pooled(np.stack([vectors[r] for r in rs]),
                        [len(r.split()) for r in rs]),
                    words=len(row[0].split()),terms=tokens(row[0],lang))
    all_cases=[(k,sorted(a,key=lambda u:int(u[2].rsplit(':',1)[1])),
                  sorted(b,key=lambda u:int(u[2].rsplit(':',1)[1]))) for k,a,b in cases]
    return prepared(all_cases,unit,pairs),dict(audit,**va,regionInputSha256=sha(raw))


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('previous',type=Path)
    parser.add_argument('source',type=Path)
    parser.add_argument('saffar_cache',type=Path)
    parser.add_argument('development',type=Path)
    parser.add_argument('guards',type=Path)
    parser.add_argument('output',type=Path)
    args=parser.parse_args()
    devraw=args.development.read_bytes();dev=json.loads(devraw)
    guardraw=args.guards.read_bytes();guard=json.loads(guardraw)
    if (dev['identity']['scorerSha256']!=sha(Path(residual.__file__).read_bytes())
            or guard['developmentSha256']!=sha(devraw)):
        raise ValueError('Frozen CES identity differs')
    policies=dict(primary=dev['selected'],**{k:r['policy'] if r else None
                                            for k,r in guard['guards'].items()})
    train,train_sha=read_stage(args.previous/'train','train')
    citeddev,citeddev_sha=read_stage(args.previous/'development','development')
    lex,la=train_lexicon(train,text_fingerprints(citeddev))
    pairs=[(x,y) for x,y,*_ in lex.pairs]
    receipt=dict(cesDevelopmentSha256=sha(devraw),cesGuardSha256=sha(guardraw),
                 adapterSha256=sha(Path(__file__).read_bytes()),historicalTrainingSha256=train_sha,
                 historicalDevelopmentSha256=citeddev_sha,lexicon=la,policies=policies,
                 scope='Historical replay: no policy selection or reader promotion; within-roster components, not sure span gold.',
                 stages={})
    for stage in ('development','holdout','natural','confirmation','saffar'):
        if stage=='saffar':
            cases,audit=saffar_cases(args.source,args.saffar_cache,pairs)
        else:
            d,h=read_stage(args.previous/stage,stage)
            v,va=load_vectors(args.previous/stage,d,h)
            cases=cited_cases(d,stage,v,pairs)
            audit=dict(stage_audit(d,h),**va)
        scores={name:residual.evaluate(cases,p,True) for name,p in policies.items()}
        if stage!='saffar':
            prior=Path(__file__).resolve().parents[1]/'docs/benchmarks'/f'ari06-cited-semantic-{stage}.json'
            old=json.loads(prior.read_bytes())['cases']
            for name,view in scores.items():
                additions=[];overlap=[]
                for key,row in view['cases'].items():
                    previous={tuple(e) for e in old[key]['addedCorrect']}
                    for edge in row['addedCorrect']:
                        (overlap if tuple(edge) in previous else additions).append(dict(case=key,edge=edge))
                view['priorCitedCorrectOverlap']=overlap
                view['additionalCorrectOverPriorCitedRule']=additions
        receipt['stages'][stage]=dict(audit=audit,scores=scores)
        print(stage,{p:x['totals'] for p,x in scores.items()},flush=True)
    args.output.write_text(json.dumps(receipt,ensure_ascii=False,indent=2)+'\n')


if __name__=='__main__':
    main()
