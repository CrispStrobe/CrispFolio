#!/usr/bin/env python3
"""Independent readback and Tier B Spanish Wikisource reader offers."""
import argparse
import json
from pathlib import Path
import re
import sys
import urllib.request
import xml.etree.ElementTree as ET

ROOT=Path(__file__).resolve().parent
sys.path.insert(0,str(ROOT))
from mirror_vn_spanish import REGISTRY, PREFIX, sha, Q, LICENCE, record
PIN=ROOT/'vn_spanish_revision.json'
BASE='https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
REV=re.compile(r'[a-f0-9]{40}\Z')


def verify(raw,read):
    reg=json.loads(raw)
    if read('audit/'+PREFIX+'-'+sha(raw)+'.json')!=raw:raise ValueError('Spanish audit differs')
    indexes={}
    for table in ('authors','works','sources','variants','manifest'):
        path='manifest.jsonl' if table=='manifest' else 'catalog/'+table+'.jsonl'
        values=[json.loads(line) for line in read(path).splitlines() if line.strip()]
        idx={r['id']:r for r in values}
        if len(idx)!=len(values):raise ValueError('Duplicate catalogue IDs')
        indexes[table]=idx
    seen=set()
    for r in reg['works']:
        rec=record(r);v=rec['variants'];s=rec['sources'];ident=v['id']
        a=indexes['authors'].get(rec['authors']['id']);w=indexes['works'].get(rec['works']['id'])
        if ident in seen or a is None or w is None or w.get('author')!=rec['authors']['id']:raise ValueError('Catalogue identity mismatch')
        seen.add(ident)
        nested=dict(id=ident,author=a,work=w,source=s,variant={k:x for k,x in v.items() if k not in ('author','work','source')})
        if indexes['sources'].get(s['id'])!=s or indexes['variants'].get(ident)!=v or indexes['manifest'].get(ident)!=nested:raise ValueError('Spanish catalogue/manifest mismatch')
        data=read(v['path'])
        if (len(data),sha(data))!=(v['bytes'],v['sha256']):raise ValueError('Spanish payload digest mismatch')
        root=ET.fromstring(data);divs=root.findall('.//'+Q('body')+'/'+Q('div'))
        if (len(divs),sum(len(d.findall(Q('p'))) for d in divs),len(root.findall('.//'+Q('note'))))!=(
            r['counts']['sections'],r['counts']['paragraphs'],r['counts']['notes']):raise ValueError('Spanish reading structure mismatch')
        if root.find('.//'+Q('licence')).text!=LICENCE:raise ValueError('Spanish licence mismatch')
    return len(seen)


def rows(root=ROOT):
    pin=root/PIN.name
    if not pin.exists():return
    raw=(root/REGISTRY.name).read_bytes();p=json.loads(pin.read_bytes())
    if p.get('registry_sha256')!=sha(raw) or not REV.fullmatch(p.get('hf_revision','')):raise ValueError('Missing matching Spanish witness pin')
    for r in json.loads(raw)['works']:
        v=record(r)['variants']
        if v['tier']!='B' or v['licence']!=LICENCE:raise ValueError('Spanish tier mismatch')
        cells=[PREFIX+'.'+r['slug'],'es',max(1,round(v['bytes']/1000)),'Plato',r['work_title'],r['title'],
               '|'.join((v['path'],p['hf_revision'],v['sha256'])),LICENCE,v['credit'],'plain','','','',r['scope'],r['source_url']]
        yield [re.sub(r'\s+',' ',str(c)).strip() for c in cells]


def verify_remote(rev,root=ROOT):
    if not REV.fullmatch(rev):raise ValueError('Immutable HF commit required')
    raw=(root/REGISTRY.name).read_bytes()
    def read(path):
        url=BASE+rev+'/'+path
        req=urllib.request.Request(url,headers={'User-Agent':'CrispFolio Spanish witness independent verifier/1.0'})
        with urllib.request.urlopen(req,timeout=120) as res:return res.read()
    count=verify(raw,read)
    stamp={'registry_sha256':sha(raw),'hf_revision':rev,'verification':'Independent complete raw, audit, catalogue and manifest readback'}
    pin=root/PIN.name
    if pin.exists() and json.loads(pin.read_bytes())!=stamp:raise ValueError('Refusing to overwrite immutable Spanish pin')
    tmp=pin.with_suffix('.tmp');tmp.write_text(json.dumps(stamp,indent=2)+'\n');tmp.replace(pin)
    print('Independently verified',count,'Spanish historical witnesses at',rev)


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--revision',required=True);a=p.parse_args();verify_remote(a.revision)
