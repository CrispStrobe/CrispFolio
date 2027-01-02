"""Frozen complementary-coverage transfer to later Mesue aphorisms.

Two edition witnesses, including Giles of Santarem, absent from lexical
training and development. Gold is a content-checked structural proxy.
No policy selection takes place here.
"""
import argparse
import json
from pathlib import Path
import random
import xml.etree.ElementTree as ET

import numpy as np

import benchmark_complementary_coverage as coverage
from benchmark_cited_semantic import (load_vectors, read_stage, sha,
                                     text_fingerprints, train_lexicon)
from benchmark_tatoeba_retrieval import json_bytes
from mirror_alcorpus import reading_text
from semantic_lexical_corroboration import tokens

# Checked against the actual procedure/topic of each paragraph, independent
# of model outputs. In witness B, the equal-medicines aphorism is absent
# (empty p45). In A, p58 is empty; p59 still translates Arabic p59.
MAPPING = {
    'a': [(i,i-1 if i<=58 else i) for i in range(46,63)],
    'b': [(i,i-2) for i in range(46,63) if i!=47],
}


def roster(source):
    meta=json.loads((coverage.ROOT/'alcorpus_works.json').read_bytes())
    pins=[]
    def read(name):
        item=next(w for w in meta['works'] if w['id']==name)
        raw=(source/(name+'.xml')).read_bytes()
        if sha(raw)!=item['sha256'] or len(raw)!=item['bytes'] or item['licence']!='CC-BY-SA-4.0':
            raise ValueError('Wrong edition '+name)
        root=ET.fromstring(raw)
        pins.append(dict(id=name,sha256=item['sha256'],bytes=item['bytes'],
                         path=item['path'],licence=item['licence']))
        return [' '.join(reading_text(p).split()) for p in root.findall('.//{*}body//{*}p')]
    ar=read('alcorpus-mesue-aph.ar')
    cases=[]
    def make(text, refs, name):
        if not text:
            raise ValueError('Empty passage in candidate roster')
        return (text, frozenset('mesue:'+str(i) for i in refs), name)
    a=[make(ar[i],[i],'ar:'+str(i)) for i in range(46,63)]
    for witness,mapping in MAPPING.items():
        la=read('alcorpus-mesue-aph-'+witness+'.la')
        if la[58 if witness=='a' else 45]:
            raise ValueError('Expected empty paragraph')
        b=[make(la[j],[i],witness+':'+str(j)) for i,j in mapping]
        # Fixed adjacent three-unit groups; shared Arabic refs are evaluator
        # labels only, not features. No groups cross the actual omission.
        def merge(side):
            result=list(side[:2 if witness=='a' or side is a else 1])
            remaining=side[len(result):]
            for k in range(0,len(remaining),3):
                g=remaining[k:k+3]
                ids=frozenset.union(*(u[1] for u in g))
                result.append((' '.join(u[0] for u in g),ids,'+'.join(u[2] for u in g)))
            return result
        ca,cb=merge(a),merge(b)
        for name,x,y in [('natural',a,b),('synthetic-omissions',[u for i,u in enumerate(a) if i%4],b),
                         ('merge-ar',ca,b),('merge-la',a,cb),
                         ('merge-ar-missing-coarse',ca[1:],b),('merge-la-missing-coarse',a,cb[1:]),
                         ('disjoint',a[:4],b[-5:])]:
            x,y=list(x),list(y)
            random.Random('aphorisms:'+name+':ar').shuffle(x)
            random.Random('aphorisms:'+name+':la').shuffle(y)
            cases.append((witness+'/'+name,x,y))
    return cases,dict(revision=meta['revision'],inputs=pins,translators=['anonymous','Giles of Santarém'],
                      gold='content-checked paragraph proxy; synthetic merges separately labeled',
                      sourceParagraphs=[46,62],priorWideTransferSourceEnd=45)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action',choices=('prepare','score'))
    parser.add_argument('previous',type=Path)
    parser.add_argument('source',type=Path)
    parser.add_argument('output',type=Path)
    parser.add_argument('frozen',type=Path)
    args=parser.parse_args()
    frozen_raw=args.frozen.read_bytes()
    frozen=json.loads(frozen_raw)
    if frozen['identity']['scorerSha256']!=sha(Path(coverage.__file__).read_bytes()):
        raise ValueError('Frozen scorer identity differs')
    cases,audit=roster(args.source)
    strings=list(dict.fromkeys(r for _,a,b in cases for u in a+b for r in coverage.regions(u[0])))
    raw=json_bytes(dict(pairs={'regions':dict(rows=[dict(source=s,target=s) for s in strings])}))
    args.output.mkdir(parents=True,exist_ok=True)
    path=args.output/'encoding.json'
    if args.action=='prepare':
        path.write_bytes(raw)
        print(len(strings),'region vectors',sha(raw))
        return
    if path.read_bytes()!=raw:
        raise ValueError('Region sequence differs')
    train,train_sha=read_stage(args.previous/'train','train')
    dev,dev_sha=read_stage(args.previous/'development','development')
    lex,la=train_lexicon(train,text_fingerprints(dev))
    if (train_sha,dev_sha,la)!=(frozen['identity']['trainSha256'],
            frozen['identity']['developmentSha256'],frozen['identity']['lexicon']):
        raise ValueError('Frozen training identity differs')
    texts={'pairs':{'qualification':{'rows':[dict(source=u[0],target=u[0])
                                        for _,a,b in cases for u in a+b]}}}
    if text_fingerprints(texts)&(text_fingerprints(train)|text_fingerprints(dev)):
        raise ValueError('Text leakage')
    vectors,va=load_vectors(args.output,json.loads(raw),sha(raw))
    def unit(row,lang):
        text=row[0]
        rs=coverage.regions(text)
        v=np.stack([vectors[r] for r in rs])
        return dict(vector=coverage.pooled(v,[len(r.split()) for r in rs]),
                    regions=v,terms=tokens(text,lang),
                    regionTerms=[tokens(r,lang) for r in rs])
    pairs=[(a,b) for a,b,*_ in lex.pairs]
    records=[]
    for key,a,b in cases:
        base,groups=coverage.features([unit(u,'ar') for u in a],
                                     [unit(u,'la') for u in b],pairs)
        gold={(i,j) for i,u in enumerate(a) for j,v in enumerate(b) if u[1]&v[1]}
        records.append((key,a,b,gold,base,groups))
    result=dict(identity=frozen['identity'],audit=dict(audit,regionInputSha256=sha(raw),
            regionVectors=va,wholeVector='word-weighted region pool',
            adapterSha256=sha(Path(__file__).read_bytes())),frozenSha256=sha(frozen_raw),
            selected=frozen['selected'],diagnostic=frozen['diagnostic'],
            result=coverage.evaluate(records,frozen['selected']),
            sameModelDiagnostic=coverage.evaluate(records,frozen['diagnostic']))
    (args.output/'receipt.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
    print(result['result']['totals'],result['sameModelDiagnostic']['totals'])


if __name__=='__main__':
    main()
