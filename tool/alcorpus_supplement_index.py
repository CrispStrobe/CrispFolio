"""Reader index for the seven hash-verified optional DCGAS witnesses."""
import hashlib
import json
from pathlib import Path
import re
from alcorpus_supplement import REGISTRY, LICENCE, SPECS

REVISION='28097b188caa1bbda270974d8320280b7fda93f0'
AUDIT_SHA256='3591136cebd50fa454dc52e4f0f6fb0d9ab7cce31cea2b9050d775cd5f2f6c09'
AUDIT='audit/alcorpus-supplement-'+AUDIT_SHA256+'.json'


def rows(registry=REGISTRY):
    raw=registry.read_bytes()
    if hashlib.sha256(raw).hexdigest()!=AUDIT_SHA256:raise ValueError('unverified supplement audit')
    data=json.loads(raw)
    if (data['licence'],data['tier'],len(data['records']))!=(LICENCE,'B',7):raise ValueError('supplement rights/count mismatch')
    seen=set()
    for rec in data['records']:
        v,s,w,a=(rec[k] for k in ('variants','sources','works','authors'))
        name=v['source_url'].rsplit('/',1)[-1]
        ident='dcgas.'+s['source'];lang=v['language']
        if (name not in SPECS or ident in seen or lang not in ('ar','grc') or
            (v['licence'],s['licence'],v['tier'],s['tier'])!=(LICENCE,LICENCE,'B','B') or
            not re.fullmatch(r'[0-9a-f]{64}',v['sha256']) or v['bytes']<=0 or
            not re.fullmatch(r'authors/[a-z0-9-]+/[a-z0-9-]+/dcgas-2025-[a-z0-9-]+/'+lang+r'-tei\.xml',v['path'])):
            raise ValueError('invalid supplement reader '+ident)
        seen.add(ident)
        label='Greek original' if lang=='grc' else 'Arabic translation'
        cells=[ident,lang,max(1,round(v['bytes']/1000)),a['name'],w['title']+' ('+label+')',
               'DCGAS scholarly TEI (2025) · '+s['bibliography'],
               '|'.join([v['path'],v['sha256'],REVISION]),LICENCE,v['credit'],
               'plain','','','Graeco-Arabic editions',v['notes'],v['source_url']]
        cells=[re.sub(r'[\s\x00-\x1f\x7f-\x9f\u202a-\u202e]+',' ',str(c)).strip() for c in cells]
        if "'''" in '\t'.join(cells):raise ValueError('unsafe Dart row')
        yield cells


if __name__=='__main__':
    for row in rows():print('\t'.join(row))
