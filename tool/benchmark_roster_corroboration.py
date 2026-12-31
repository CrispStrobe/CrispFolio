"""Replay previously inspected pooled receipts, never a fresh qualification."""
import argparse
import hashlib
import json
from pathlib import Path
from semantic_roster_corroboration import View, stable_additions

PROFILES = ('full','partial','short','span')
PINNED = {
    'development': '0aa2a29066f8a4ff66443a88f4878b27725464b8',
    'qualification': '9fa55c6ca1f10ce4487aaf6d4ee98a497c3155fc',
}


def replay(root):
    result={'schema':'ari06-roster-stability-replay-v1','readerPromotion':False,
        'scope':'Retrospective on both previously examined pooled receipts; not new qualification.',
        'rule':'Unanimous newly proposed edge in every eligible distinct recomputation, at least two other rosters; preserve exact baseline.',
        'inputs':{},'panels':{}}
    for panel, pin in PINNED.items():
        raw=(root/f'pooled-retrieval-{panel}.json').read_bytes()
        if hashlib.sha1(f'blob {len(raw)}\0'.encode()+raw).hexdigest()!=pin:
            raise ValueError('Unexpected pooled receipt')
        data=json.loads(raw); result['inputs'][panel]=hashlib.sha256(raw).hexdigest()
        result['panels'][panel]={}
        for profile in PROFILES:
            groups={}
            for name,c in data['profiles'][profile]['cases'].items():
                groups.setdefault(name.rsplit('/',1)[0],{})[name]=View(tuple(c['source']),tuple(c['target']),
                    frozenset(map(tuple,c['baselinePairs'])),frozenset(map(tuple,c['pairs'])))
            summary=dict(cases=0,gold=0,baselineCorrect=0,baselineWrong=0,correct=0,wrong=0,gainedCorrect=0,newWrong=0,lostCorrect=0)
            rows={}
            for views in groups.values():
                for name, edges in stable_additions(views).items():
                    v=views[name]; gold={(x,x) for x in set(v.source)&set(v.target)}
                    m=dict(cases=1,gold=len(gold),baselineCorrect=len(v.baseline&gold),baselineWrong=len(v.baseline-gold),
                        correct=len(edges&gold),wrong=len(edges-gold),gainedCorrect=len((edges-v.baseline)&gold),
                        newWrong=len((edges-v.baseline)-gold),lostCorrect=len((v.baseline-edges)&gold))
                    for k,n in m.items():summary[k]+=n
                    rows[name]=dict(additions=[list(x) for x in sorted(edges-v.baseline)],**m)
            result['panels'][panel][profile]=dict(summary=summary,cases=rows,
                exactSafe=summary['newWrong']==summary['lostCorrect']==0,
                positiveRecall=summary['gainedCorrect']>0)
    return result


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('receipts',type=Path)
    print(json.dumps(replay(p.parse_args().receipts),indent=1,sort_keys=True))
