#!/usr/bin/env python3
"""Independent HF readback and fail-closed reader offers for non-VN replacements."""
import argparse
import json
from pathlib import Path
import re
import sys
import urllib.request

ROOT=Path(__file__).resolve().parent
sys.path.insert(0,str(ROOT))
from mirror_vn_replacements import record, sha, Q, PREFIX, REGISTRY
import xml.etree.ElementTree as ET

PIN=ROOT/'vn_replacements_revision.json'
REV=re.compile(r'[a-f0-9]{40}\Z')
BASE='https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'


def verify(raw,read):
    reg=json.loads(raw)
    if read('audit/'+PREFIX+'-'+sha(raw)+'.json')!=raw:
        raise ValueError('Replacement audit differs')
    indexes={}
    for table in ('authors','works','sources','variants','manifest'):
        path='manifest.jsonl' if table=='manifest' else 'catalog/'+table+'.jsonl'
        values=[json.loads(line) for line in read(path).splitlines() if line.strip()]
        index={v['id']:v for v in values}
        if len(index)!=len(values):raise ValueError('Duplicate catalogue keys in '+table)
        indexes[table]=index
    seen=set()
    for r in reg['works']:
        rec=record(r);v=rec['variants'];s=rec['sources'];ident=v['id']
        if ident in seen:raise ValueError('Duplicate registry witness')
        seen.add(ident)
        a=indexes['authors'].get(rec['authors']['id']);w=indexes['works'].get(rec['works']['id'])
        if a is None or w is None or w.get('author')!=rec['authors']['id']:raise ValueError('Catalogue parent missing')
        nested={'id':ident,'author':a,'work':w,'source':s,
                'variant':{k:x for k,x in v.items() if k not in ('author','work','source')}}
        if indexes['sources'].get(s['id'])!=s or indexes['variants'].get(ident)!=v or indexes['manifest'].get(ident)!=nested:
            raise ValueError('Catalogue/manifest mismatch '+ident)
        data=read(v['path'])
        if (len(data),sha(data))!=(v['bytes'],v['sha256']):raise ValueError('Raw replacement mismatch '+ident)
        root=ET.fromstring(data)
        if [len(d.findall(Q('p'))) for d in root.findall('.//'+Q('body')+'/'+Q('div'))]!=r['paragraph_counts']:
            raise ValueError('Replacement section coverage mismatch')
    return len(seen)


def rows(root=ROOT):
    raw=(root/REGISTRY.name).read_bytes()
    pin=root/PIN.name
    if not pin.exists():return
    p=json.loads(pin.read_bytes())
    if p.get('registry_sha256')!=sha(raw) or not REV.fullmatch(p.get('hf_revision','')):
        raise ValueError('Missing matching independent replacement pin')
    for r in json.loads(raw)['works']:
        v=record(r)['variants']
        if v['tier']!='A' or v['licence']!='LicenseRef-Public-Domain':
            raise ValueError('Uncleared replacement in Tier A collection')
        cells=['vn-independent-replacements.'+r['source_id'],v['language'],max(1,round(v['bytes']/1000)),
               r['author'],r['work_title'],r['title'],'|'.join((v['path'],p['hf_revision'],v['sha256'])),
               v['licence'],v['credit'],'plain','','','',r['scope'],r['source_url']]
        yield [re.sub(r'\s+',' ',str(c)).strip() for c in cells]


def verify_remote(rev,root=ROOT):
    if not REV.fullmatch(rev):raise ValueError('Immutable HF commit required')
    raw=(root/REGISTRY.name).read_bytes()
    def read(path):
        url=BASE+rev+'/'+path
        req=urllib.request.Request(url,headers={'User-Agent':'CrispFolio independent replacement verifier/1.0'})
        with urllib.request.urlopen(req,timeout=120) as res:return res.read()
    count=verify(raw,read)
    pin=root/PIN.name
    stamp={'registry_sha256':sha(raw),'hf_revision':rev,'verification':'Independent complete raw, audit, catalogue and manifest readback'}
    if pin.exists() and json.loads(pin.read_bytes())!=stamp:raise ValueError('Refusing to overwrite immutable pin')
    tmp=pin.with_suffix('.tmp');tmp.write_text(json.dumps(stamp,indent=2)+'\n');tmp.replace(pin)
    print('Independently verified',count,'historical witnesses at',rev)


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--revision',required=True);a=p.parse_args();verify_remote(a.revision)
