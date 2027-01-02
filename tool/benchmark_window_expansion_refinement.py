"""Post-CES development refinement, frozen before viewing verse transfer scores.

The first CES transfer exposed wrong inside-pool additions and lost correct
raw vetoes. Treat all ten CES works as development. Keep only the already
accepted outside-pool additions (post-collision, no rematching); require BOTH
low independent cosine and high deficit for a weak-parent veto. Test only the
pre-frozen refined policy on the separately pinned numbered verse references.
"""
import argparse
from itertools import product
import json
from pathlib import Path

from benchmark_ces_lexical_residual import require
from benchmark_alibi_semantic_residual import MODEL_PINS, digest
from benchmark_alibi_leaf_corroboration import MINILM_PINS
from benchmark_semantic_window_expansion import development_receipt_digest, ces_records, fixed_plans, prepare, frozen_policies, totals, additions
from benchmark_verse_window_expansion import read_edition, excerpt, WORKS, GREEK, REVISION

GRID=tuple(product((.15,.20,.25,.30,.35,.40),(.10,.15,.20,.25,.30,.40)))


def filtered(cs,vp,ap):
    out=[]
    for c in cs:
        v=[] if vp is None else [f for f in c['veto'] if not f['e5Order'] and not f['miniOrder'] and f['mini']<vp[0] and f['md']>vp[1]]
        # Apply outside flag only AFTER original admission and collision
        # abstention, never reopen an inside-pool collision or old endpoint.
        a=[f for f in additions(c['adds'],ap) if f['outside']]
        out.append(dict(c,veto=v,adds=a))
    return out


def report(cs,vp,ap,detail=False):
    v=None if vp is None else ('neither',*vp)
    return totals(filtered(cs,vp,ap),v,ap,detail)


def select(cs,ap):
    rows=[dict(policy=p,totals=report(cs,p,ap)) for p in GRID]
    safe=[r for r in rows if r['totals']['safe'] and r['totals']['removedWrong']]
    return max(safe,key=lambda r:(r['totals']['uniqueRejectedWrong'],r['totals']['removedWrong'],-r['policy'][0],r['policy'][1]))['policy'] if safe else None,rows


def verse_records(source):
    greek,gpin=read_edition(source,GREEK);records={};plan=[];extra=[];pins={GREEK:gpin}
    for w,(book,*spans) in WORKS.items():
        text,pin=read_edition(source,w);pins[w]=pin;pair={}
        for lo,hi in spans:pair[f'{w}:{book}:{lo}-{hi}']=excerpt(greek,text,book,lo,hi,{GREEK:gpin,w:pin})
        records.update(pair);pp,ee=fixed_plans(pair);plan.extend(pp);extra.extend(ee)
    return records,plan,extra,pins


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('stage',choices=('development','qualification'))
    for k in ('source','alibi','e5','minilm','cache','guard','rescue','parent','ces'):p.add_argument(k,type=Path)
    p.add_argument('--threads',type=int,default=4);p.add_argument('--frozen',type=Path);a=p.parse_args();gp,rp,gs,rs=frozen_policies(a)
    parent=a.parent.read_bytes();ces=a.ces.read_bytes();f=json.loads(parent);q=json.loads(ces)
    require(f['stage']=='development' and q['stage']=='qualification' and q['frozenSha256']==development_receipt_digest(parent) and f['guardSha256']==gs and f['rescueSha256']==rs and f['e5Pins']==MODEL_PINS and f['minilmPins']==MINILM_PINS and f['developmentGrid']=='flanking','Wrong original freezes')
    ap=f['selected']['addition'];require(ap is not None,'No original expansion');audit={};grid=None;freeze=None
    if a.stage=='development':
        cs=[];pins={};coverage={}
        for stage,receipt in [('development',f),('qualification',q)]:
            r=ces_records(a.source,stage);pp,ee=fixed_plans(r);cases,_,aud=prepare(r,pp,ee,a,gp,rp);require(json.loads(json.dumps(totals(cases,f['selected']['veto'],ap,True)))==receipt['report'],'Original result did not reproduce');cs.extend(cases);audit[stage]=aud;pins.update({w:x['pins'] for w,x in r.items()});coverage.update({w:x['counts'] for w,x in r.items()})
        vp,grid=select(cs,ap)
    else:
        require(a.frozen is not None,'Freeze refined development before qualification');raw=a.frozen.read_bytes();t=json.loads(raw);require(t['stage']=='development' and t['parentSha256']==development_receipt_digest(parent) and t['cesSha256']==digest(ces) and t['additionPolicy']==ap,'Refinement receipt mismatch');vp=t['vetoPolicy'];freeze=digest(raw);r,pp,ee,pins=verse_records(a.source);cs,_,audit=prepare(r,pp,ee,a,gp,rp);coverage={w:x['counts'] for w,x in r.items()}
    print(json.dumps(dict(stage=a.stage,parentSha256=development_receipt_digest(parent),cesSha256=digest(ces),frozenSha256=freeze,guardSha256=gs,rescueSha256=rs,sourcePins=pins,coverage=coverage,reference='CES complete human groups' if a.stage=='development' else 'numbered verse reference, missing variant unknown',sourceRevision=REVISION if a.stage=='qualification' else f['sourceRevision'],additionPolicy=ap,additionRestriction='post-collision outside original pool only',vetoPolicy=vp,vetoRestriction='neither ordered parent, low MiniLM AND high deficit',grid=grid,encodings=audit,report=report(cs,vp,ap,True),additionOnly=report(cs,None,ap,True),readerPromotion=False),indent=2))


if __name__=='__main__':main()
