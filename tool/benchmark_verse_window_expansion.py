"""Frozen CES window expansion on independent numbered Greek verse editions.

This is verse-reference compatibility, not bilingual word gold or a claim that
these translators used the same reconstructed Greek edition. Absent/missing
verse variants are unreviewable, not natural omissions. Same-edition decoy
excerpts have disjoint reference ranges. No source text/vectors redistributed.
"""
import argparse
import csv
from hashlib import sha1
from io import StringIO
import json
from pathlib import Path

from benchmark_ces_lexical_residual import require
from benchmark_alibi_semantic_residual import MODEL_PINS, digest
from benchmark_alibi_leaf_corroboration import MINILM_PINS
from benchmark_semantic_window_expansion import development_receipt_digest, record, fixed_plans, prepare, frozen_policies, totals

REVISION='59b18c5af5845728c275d5b7178ad0d024172b1f'
GREEK='StatResGNT'
# Source repo labels the Greek edition CC BY 4.0 and each target Public Domain.
PINS={
 'StatResGNT':('74ef371856d6adaed034423d3452f9ec777fcb4f','841cbc58df4a04542f7b06cd635e1690595f26bb94c65708d6646e70bc6a5d61'),
 'VulgClementine':('0f68afa73f6e89c49dd111d88d02a40bbe272a1a','f6f9bc40f30bcb4f592de92907183dd8b446c6c8d703e0931fecaa82fd570d5c'),
 'Anderson':('0edbb33659757d49b1aa0f75f8bd28f7996ad90d','b68d106126b8b7f43c0b32b9c7ac7878286f1766432560616e664ca65deb32eb'),
 'Haweis':('a07b0a430df951f80af8df41e34b39b5a4eb56fb','d571ab7018fc6a90ff1850c2ba2e7fefc459ca4c3d51544514532ad71576c594'),
 'FreOltramare1874':('dd2acc71ac5e29c47d52db89dc2b144ffd5cff1b','430484aa064e3634919b9f42b6423efcd2138e1167547dbc03c7d74fc9af26a3'),
 'GreVamvas':('9425a0f5690df8a9d9a8301c0a3326ef3dbbee2e','acb7906d4b447577a4ebdf19f443653da991ea379555e5a046a2b6bd2fafc11b'),
}
WORKS={
 'VulgClementine':('Mark',(1,3),(6,7)),
 'Anderson':('John',(2,4),(6,7)),
 'Haweis':('Luke',(2,4),(8,9)),
 'FreOltramare1874':('Matthew',(5,7),(9,10)),
 'GreVamvas':('Acts',(1,3),(5,6)),
}
PERIOD=4


def read_edition(root,edition,pins=PINS):
    p=root/'formats'/'csv'/(edition+'.csv');raw=p.read_bytes();blob=sha1(b'blob '+str(len(raw)).encode()+b'\0'+raw).hexdigest();sha=digest(raw)
    require((blob,sha)==pins[edition],'Changed verse edition '+edition)
    rows=csv.DictReader(StringIO(raw.decode('utf-8-sig'),newline=''));require(rows.fieldnames==['Book','Chapter','Verse','Text'],'Unexpected CSV schema')
    texts={};seen=set()
    for r in rows:
        k=(r['Book'],int(r['Chapter']),int(r['Verse']));require(k not in seen,'Duplicate verse ID');seen.add(k)
        t=' '.join(r['Text'].split())
        if t:texts[k]=t
    return texts,dict(gitBlob=blob,sha256=sha,bytes=len(raw),file='formats/csv/'+edition+'.csv')


def excerpt(a,b,book,lo,hi,pins):
    d=[{k:v for k,v in x.items() if k[0]==book and lo<=k[1]<=hi} for x in (a,b)]
    ids=[{k:i for i,k in enumerate(sorted(x))} for x in d];groups=[];unknown=[set(),set()]
    for k in sorted(set(d[0])|set(d[1])):
        g=tuple((ids[i][k],) if k in ids[i] else () for i in (0,1));groups.append(g)
        if not all(g):
            for i,s in enumerate(g):unknown[i].update(s)
    require(all(d),'Empty verse excerpt')
    return record([[x[k] for k in sorted(x)] for x in d],groups,pins,PERIOD,unknown)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    for k in ('source','alibi','e5','minilm','cache','guard','rescue','frozen'):p.add_argument(k,type=Path)
    p.add_argument('--threads',type=int,default=4);a=p.parse_args();gp,rp,gs,rs=frozen_policies(a)
    raw=a.frozen.read_bytes();f=json.loads(raw);require(f['stage']=='development' and f['guardSha256']==gs and f['rescueSha256']==rs and f['e5Pins']==MODEL_PINS and f['minilmPins']==MINILM_PINS,'Wrong frozen receipt')
    v,add=f['selected']['veto'],f['selected']['addition'];conservative=f['conservative'];greek,gpin=read_edition(a.source,GREEK);records={};plan=[];extra=[];pins={GREEK:gpin}
    for w,(book,*spans) in WORKS.items():
        text,pin=read_edition(a.source,w);pins[w]=pin;pair={}
        for lo,hi in spans:pair[f'{w}:{book}:{lo}-{hi}']=excerpt(greek,text,book,lo,hi,{GREEK:gpin,w:pin})
        records.update(pair);pp,ee=fixed_plans(pair);plan.extend(pp);extra.extend(ee)
    cs,_,audit=prepare(records,plan,extra,a,gp,rp)
    print(json.dumps(dict(stage='qualification',sourceRevision=REVISION,sourcePins=pins,sourceLicense='StatResGNT CC BY 4.0; target edition metadata Public Domain',reference='same book/chapter/verse number; variant absence unknown, not sure translation or word gold',coverage={w:r['counts'] for w,r in records.items()},samplePeriod=PERIOD,guardSha256=gs,rescueSha256=rs,frozenSha256=development_receipt_digest(raw),e5Pins=MODEL_PINS,minilmPins=MINILM_PINS,selected=f['selected'],conservative=conservative,encodings=audit,report=totals(cs,v,add,True),conservativeReport=totals(cs,conservative['veto'],conservative['addition'],True),readerPromotion=False),indent=2))


if __name__=='__main__':main()
