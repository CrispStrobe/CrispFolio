"""Materialize DCGAS reader entries only from verified immutable receipts."""
import argparse,hashlib,json,re
from pathlib import Path
ROOT=Path(__file__).resolve().parents[1]
REG='tool/dcgas_full_reader.json'
LICENCES={'CC-BY-4.0':'A','CC-BY-SA-4.0':'B'}
def sha(raw):return hashlib.sha256(raw).hexdigest()
def reader_id(v):return 'dcgas.'+v['source']
def build_row(rec,revision):
    a,w,s,v=(rec[k] for k in ('authors','works','sources','variants'));ident=reader_id(v);lang=v['language']
    if v['tier']!=LICENCES.get(v['licence']) or s['licence']!=v['licence'] or s['tier']!=v['tier'] or lang not in ('ar','grc'):raise ValueError('DCGAS licence/language mismatch')
    if not re.fullmatch(r'[0-9a-f]{40}',revision) or not re.fullmatch(r'[0-9a-f]{64}',v['sha256']) or v['bytes']<=0:raise ValueError('invalid revision or digest')
    if not re.fullmatch(r'authors/[a-z0-9-]+/works/[a-z0-9-]+/'+re.escape(v['source'])+'/'+lang+r'-tei\.xml',v['path']):raise ValueError('invalid pinned DCGAS path')
    if not re.fullmatch(r'dcgas\.dcgas-2025-[a-z0-9-]+',ident):raise ValueError('invalid reader ID')
    rel=s['relationship'];label={'orig':'Original','transl':'Translation'}.get(rel,rel.replace('_',' ').capitalize())
    edition=f"{s['publisher']} ({s['year']}) · {label} · {s['title']} · {s['bibliography']}"
    cells=[ident,lang,max(1,round(v['bytes']/1000)),a['name'],w['title'],edition,'|'.join([v['path'],v['sha256'],revision]),v['licence'],v['credit'],'plain','','','Graeco-Arabic editions',v['notes'],v['source_url']]
    result=[re.sub(r'[\s\x00-\x1f\x7f-\x9f\u202a-\u202e]+',' ',str(c)).strip() for c in cells]
    if "'''" in '\t'.join(result):raise ValueError('unsafe Dart row')
    return result

def rows(root=ROOT):
    p=root/REG
    if not p.is_file():return
    reg=json.loads(p.read_bytes());seen=set()
    for r in reg['records']:
        row=build_row(r,reg['revision'])
        if row[0] in seen:raise ValueError('duplicate verified DCGAS ID')
        seen.add(row[0]);yield row

def materialize(receipt,revision,catalogue,coverage,root=ROOT):
    raw=receipt.read_bytes();data=json.loads(raw);variants={r['id']:r for r in map(json.loads,catalogue.read_text().splitlines())};counts={r['reader']:r for r in map(json.loads,coverage.read_text().splitlines())};selected=[];cv=[];seen=set()
    for rec in data['records']:
        v=rec['variants'];row=build_row(rec,revision)
        if variants.get(v['id'])!=v or row[0] in seen:raise ValueError('remote catalogue/ID mismatch')
        seen.add(row[0]);selected.append({k:{x:r[x] for x in keys if x in r} for k,keys in {'authors':('name',),'works':('title',),'sources':('publisher','year','relationship','title','bibliography','licence','tier'),'variants':('id','source','path','sha256','bytes','language','licence','tier','credit','source_url','notes')}.items() for r in [rec[k]]})
        if v['language']=='ar':
            c=counts[row[0]]
            if (c['sha256'],c['path'])!=(v['sha256'],v['path']):raise ValueError('coverage source mismatch')
            cv.append(c)
    (root/REG).write_text(json.dumps({'schema':1,'revision':revision,'receipt_sha256':sha(raw),'records':selected},ensure_ascii=False,separators=(',',':'))+'\n',encoding='utf-8')
    (root/'tool/dcgas_full_coverage.jsonl').write_text(''.join(json.dumps(r,sort_keys=True)+'\n' for r in sorted(cv,key=lambda r:r['reader'])),encoding='utf-8')
    return len(selected)

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('receipt',type=Path);p.add_argument('revision');p.add_argument('catalogue',type=Path);p.add_argument('coverage',type=Path);p.add_argument('--root',type=Path,default=ROOT);a=p.parse_args();print('Reader rows:',materialize(a.receipt,a.revision,a.catalogue,a.coverage,a.root))
