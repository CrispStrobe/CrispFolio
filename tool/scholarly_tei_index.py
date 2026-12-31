"""Index only a byte-verified scholarly release; do not resolve moving main."""
import json
from pathlib import Path
import re
import sys

ROOT=Path(__file__).resolve().parent.parent
sys.path.insert(0,str(ROOT/'tool'))
from mirror_scholarly_tei import record, sha, check
from arabic_coverage import entry, measure, encode

def registry(root=ROOT):
    raw=(root/'tool/scholarly_tei_works.json').read_bytes()
    pin=json.loads((root/'tool/scholarly_tei_revision.json').read_bytes())
    if pin['registry_sha256']!=sha(raw) or not re.fullmatch(r'[a-f0-9]{40}',pin['hf_revision']):
        raise ValueError('scholarly TEI pin mismatch')
    return json.loads(raw),pin

def records(root=ROOT):
    reg,pin=registry(root)
    seen=set()
    for spec in reg['works']:
        rec=record(spec)
        a,w,s,v=(rec[k] for k in ('authors','works','sources','variants'))
        ident=s['collection']+'.'+w['work']+'-'+v['language']
        if ident in seen or not re.fullmatch(r'[a-z0-9._-]+',ident):
            raise ValueError('duplicate or invalid scholarly reader ID')
        seen.add(ident)
        yield ident,a,w,s,v,pin['hf_revision']
    if len(seen)!=14:raise ValueError('incomplete scholarly release')

def rows(collection,root=ROOT):
    for ident,a,w,s,v,rev in records(root):
        if s['collection']!=collection:continue
        description=s['notes']
        if v['language']=='ar':
            cov=v['pointing']
            description+=f" Supplied marks: {cov['marked_words']}/{cov['arabic_words']} estimated words."
        cells=[ident,v['language'],max(1,round(v['bytes']/1000)),a['name'],w['title'],s['title'],
               '|'.join([v['path'],v['sha256'],rev]),v['licence'],v['credit'],'plain','','',
               'Marciana trilingual witnesses' if collection=='humarec' else 'CERES dialectical logic (2019)',description,v['source_url']]
        cells=[re.sub(r'[\s\x00-\x1f\x7f-\x9f\u202a-\u202e]+',' ',str(c)).strip() for c in cells]
        if "'''" in '\t'.join(cells):raise ValueError('unsafe Dart row')
        yield cells

def verified_coverage(snapshot,root=ROOT):
    reg,pin=registry(root)
    raw=(root/'tool/scholarly_tei_works.json').read_bytes()
    if (snapshot/'audit'/('scholarly-tei-'+sha(raw)+'.json')).read_bytes()!=raw:
        raise ValueError('scholarly HF audit mismatch')
    catalogue={x['id']:x for x in map(json.loads,(snapshot/'catalog/variants.jsonl').read_text().splitlines())}
    manifest={x['id']:x for x in map(json.loads,(snapshot/'manifest.jsonl').read_text().splitlines())}
    for ident,a,w,s,v,rev in records(root):
        if catalogue.get(v['id'])!=v or manifest.get(v['id'],{}).get('source')!=s:
            raise ValueError('scholarly HF catalogue mismatch '+ident)
        data=(snapshot/v['path']).read_bytes()
        check(data,v)
        if v['language']=='ar':yield entry(ident,v,measure(data,'txt',v['sha256']))

def update_coverage(snapshot,root=ROOT):
    index=root/'tool/arabic_coverage.jsonl'
    items={x['reader']:x for x in map(json.loads,index.read_text().splitlines())}
    fresh=list(verified_coverage(snapshot,root))
    for row in fresh:items[row['reader']]=row
    index.write_bytes(encode(items))
    return len(fresh)

if __name__=='__main__':
    if len(sys.argv)!=2:raise SystemExit('usage: scholarly_tei_index.py VERIFIED_HF_SNAPSHOT_DIRECTORY')
    print('Updated coverage for',update_coverage(Path(sys.argv[1])),'Arabic scholarly witnesses')
