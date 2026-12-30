"""Prequalification robustness guards drawn only from the frozen dev grid."""
import argparse
import json
from pathlib import Path

import benchmark_natural_residual as benchmark
from benchmark_cited_semantic import sha


def freeze(development):
    raw=development.read_bytes()
    dev=json.loads(raw)
    if dev['identity']['scorerSha256']!=sha(Path(benchmark.__file__).read_bytes()):
        raise ValueError('Frozen scorer mismatch')
    grid=[r for r in dev['grid'] if benchmark.safe(r['totals']) and r['totals']['gainedCorrect']>0]
    # Tie-break on stricter absolute and contrast floors, not test results.
    variants={
        'stricterResidualLexical':[r for r in grid if r['policy']['evidence']=='both'
            and r['policy']['rawFloor']>=.80 and r['policy']['gain']>=.005
            and r['policy']['pooledGap']>=.015],
        'twoBracketLexical':[r for r in grid if r['policy']['brackets']==2
            and r['policy']['evidence']=='lexical'],
    }
    selected={}
    for name,rows in variants.items():
        selected[name]=max(rows,key=lambda r:(r['totals']['gainedGroups'],
            r['totals']['gainedCorrect'],r['policy']['rawFloor'],
            r['policy']['gain'],r['policy']['pooledGap'])) if rows else None
    return dict(developmentSha256=sha(raw),adapterSha256=sha(Path(__file__).read_bytes()),
                identity=dev['identity'],guards=selected)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action',choices=('freeze','score'))
    parser.add_argument('development',type=Path)
    parser.add_argument('frozen',type=Path)
    parser.add_argument('--stage',choices=('fresh','replay'))
    parser.add_argument('--source',type=Path)
    parser.add_argument('--pins',type=Path)
    parser.add_argument('--output',type=Path)
    args=parser.parse_args()
    expected=freeze(args.development)
    if args.action=='freeze':
        if args.frozen.exists():
            raise ValueError('Guard receipt already exists; do not overwrite')
        args.frozen.write_text(json.dumps(expected,ensure_ascii=False,indent=2)+'\n')
        print(expected['guards'])
        return
    frozen_raw=args.frozen.read_bytes()
    if json.loads(frozen_raw)!=expected:
        raise ValueError('Guard identity mismatch')
    pins=json.loads(args.pins.read_bytes())
    dev=benchmark.load_stage(args.source,pins,'development')
    lex,la=benchmark.train(dev)
    if la!=expected['identity']['lexicon']:
        raise ValueError('Training lexicon mismatch')
    works=benchmark.load_stage(args.source,pins,args.stage)
    cases,audit=benchmark.score(works,args.output,lex)
    results={}
    dev_text={benchmark.fingerprint(t) for w in dev.values() for d in w['docs'] for t in d}
    for name,row in expected['guards'].items():
        result=benchmark.evaluate(cases,row['policy'] if row else None,True)
        total=0
        for case in result['cases'].values():
            repeated=sum(benchmark.fingerprint(works[wa]['docs'][0][i]) in dev_text or
                       benchmark.fingerprint(works[wb]['docs'][1][j]) in dev_text
                       for (wa,i),(wb,j) in case['addedCorrect'])
            case['gainedWithDevelopmentTextRepeat']=repeated
            total+=repeated
        result['totals']['gainedWithDevelopmentTextRepeat']=total
        results[name]=result
    receipt=dict(guardSha256=sha(frozen_raw),audit=audit,results=results)
    (args.output/'guard-receipt.json').write_text(json.dumps(receipt,ensure_ascii=False,indent=2)+'\n')
    print(args.stage,{name:row['totals'] for name,row in results.items()})


if __name__=='__main__':
    main()
