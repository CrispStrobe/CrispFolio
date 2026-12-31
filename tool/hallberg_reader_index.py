"""Generate reader rows and exact app-compatible Arabic mark measurements.

Input must be an independently verified immutable HF receipt/revision, not
staging or a mutable URL. Coverage uses the existing NFC ArabicMetric method.
"""
import argparse
from concurrent.futures import ProcessPoolExecutor
import hashlib
import json
from pathlib import Path
import re

ROOT=Path(__file__).resolve().parents[1]
REGISTRY=ROOT/'tool/hallberg_scta_reader.json'
LICENCES={'CC-BY-4.0','CC-BY-SA-4.0','CC-BY-NC-4.0','CC-BY-NC-SA-4.0'}
BOOK=re.compile(r'/hindawi-hallberg-(\d{8})/ar-etext\.txt$')
def sha(b):return hashlib.sha256(b).hexdigest()

def reader_id(v):
    if (m:=BOOK.search(v['path'])):return 'hq-arabic.'+m[1]
    if v['source']=='scta-research-reading':return 'scta.research-'+v['work'].removeprefix('scta-')+'-'+v['language']
    raise ValueError('unsupported new variant '+v['id'])

def build_row(rec,revision):
    a,w,s,v=(rec[k] for k in ('authors','works','sources','variants'))
    ident=reader_id(v);lang=v['language']
    if v['licence'] not in LICENCES or v['tier']!=('A' if v['licence']=='CC-BY-4.0' else 'B'):raise ValueError('invalid reader rights')
    if not re.fullmatch(r'[0-9a-f]{40}',revision) or not re.fullmatch(r'[0-9a-f]{64}',v['sha256']) or v['bytes']<=0:raise ValueError('invalid pin')
    if not re.fullmatch(r'authors/[a-z0-9-]+/works/[a-z0-9-]+/[a-z0-9-]+/[a-z0-9-]+\.(txt|xml)',v['path']):raise ValueError('invalid path')
    if ident.startswith('hq-arabic.'):
        url='|'.join([v['path'],v['sha256'],revision]);edition='Hindawi / Arabic E-Book Corpus v1'
        if s.get('translation_status'):edition+=' · Modern Arabic translation'
        group=s.get('category','');kind='plain'
    else:
        url='|'.join([v['path'],revision,v['sha256']]);edition='SCTA reading text ('+str(v['components'])+'/'+str(v['total_components'])+' components)'
        group='';kind=''
    cells=[ident,lang,max(1,round(v['bytes']/1000)),a['name'],w['title'],edition,url,v['licence'],v['credit'],kind,'','',group,v['notes'],v['source_url']]
    cells=[re.sub(r'[\s\x00-\x1f\x7f-\x9f\u202a-\u202e]+',' ',str(c)).strip() for c in cells]
    if "'''" in '\t'.join(cells):raise ValueError('unsafe Dart row')
    return cells

def rows(collection,root=ROOT):
    seen=set()
    for filename in ('hallberg_scta_reader.json','hallberg_mixed_reader.json'):
        reg=root/'tool'/filename
        if not reg.is_file():continue
        data=json.loads(reg.read_bytes());rev=data['revision']
        for rec in data['records']:
            row=build_row(rec,rev)
            if row[0] in seen:raise ValueError('duplicate verified reader')
            seen.add(row[0])
            if row[0].startswith(collection+'.'):yield row

def coverage_one(snapshot,rec):
    from arabic_coverage import measure, entry
    v=rec['variants'];raw=(snapshot/v['path']).read_bytes()
    if sha(raw)!=v['sha256'] or len(raw)!=v['bytes']:raise ValueError('edition bytes changed')
    return entry(reader_id(v),v,measure(raw,v['format'],v['sha256']))

def coverage_group(snapshot,records):
    return [coverage_one(snapshot,r) for r in records]

def coverage(snapshot,records,workers=6):
    records=[r for r in records if r['variants']['language']=='ar']
    with ProcessPoolExecutor(max_workers=workers) as p:
        futures=[p.submit(coverage_group,snapshot,records[i::workers]) for i in range(workers)]
        return sorted([row for f in futures for row in f.result()],key=lambda x:x['reader'])

def materialize(receipt,revision,catalogue,coverage_file,root=ROOT):
    """Call only after independent exact-revision HF receipt/object readback."""
    raw=receipt.read_bytes();data=json.loads(raw);variants={r['id']:r for r in map(json.loads,catalogue.read_text().splitlines())}
    counts={r['reader']:r for r in map(json.loads,coverage_file.read_text().splitlines())}
    selected=[];selected_coverage=[];seen=set()
    for rec in data['records']:
        v=rec['variants'];row=build_row(rec,revision)
        if variants.get(v['id'])!=v:raise ValueError('verified catalog mismatch '+v['id'])
        if row[0] in seen:raise ValueError('duplicate verified reader ID')
        seen.add(row[0])
        if v['language']=='ar':
            cv=counts.get(row[0])
            if not cv or (cv['sha256'],cv['path'])!=(v['sha256'],v['path']):raise ValueError('coverage digest mismatch '+v['id'])
            selected_coverage.append(cv)
        # Keep only reader-relevant metadata, never a giant copy of the receipt.
        selected.append({k:{x:r[x] for x in keys if x in r} for k,keys in {
            'authors':('name',),'works':('title',),'sources':('translation_status','category'),
            'variants':('id','work','source','path','sha256','bytes','language','licence','tier','credit','source_url','notes','components','total_components')
        }.items() for r in [rec[k]]})
    registry={'schema':1,'revision':revision,'receipt_sha256':sha(raw),'records':selected}
    (root/'tool/hallberg_scta_reader.json').write_text(json.dumps(registry,ensure_ascii=False,separators=(',',':'))+'\n',encoding='utf-8')
    (root/'tool/hallberg_reader_coverage.jsonl').write_text(''.join(json.dumps(r,sort_keys=True)+'\n' for r in sorted(selected_coverage,key=lambda x:x['reader'])),encoding='utf-8')
    write_coverage_dart(root,selected_coverage)
    return len(selected)

def write_coverage_dart(root,counts):
    lines=['// Generated by tool/hallberg_reader_index.py. Do not edit.',
           'const hallbergArabicWordCounts = <String, (int, int)>{']
    for r in sorted(counts,key=lambda x:x['reader']):
        if r['words']:lines.append(f"  '{r['reader']}': ({r['marked_words']}, {r['words']}),")
    lines.extend(['};','','const hallbergArabicEvidence = <String, (int?, int?, int?, int?, String?, bool)>{'])
    for r in sorted(counts,key=lambda x:x['reader']):
        values=', '.join(str(r[k]) for k in ('letters','marked_letters','final_mark_words','every_letter_vowelled'))
        lines.append(f"  '{r['reader']}': ({values}, 'A', false),")
    lines.extend(['};',''])
    (root/'packages/folio_import/lib/src/hallberg_coverage.g.dart').write_text('\n'.join(lines),encoding='utf-8')


def main():
    import sys
    if len(sys.argv)>1 and sys.argv[1]=='materialize':
        p=argparse.ArgumentParser(description='Materialize independently verified immutable HF receipt');p.add_argument('receipt',type=Path);p.add_argument('revision');p.add_argument('catalogue',type=Path);p.add_argument('coverage',type=Path);p.add_argument('--root',type=Path,default=ROOT);a=p.parse_args(sys.argv[2:]);print('Reader rows:',materialize(a.receipt,a.revision,a.catalogue,a.coverage,a.root));return
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('audit',type=Path);p.add_argument('snapshot',type=Path);p.add_argument('output',type=Path);p.add_argument('--workers',type=int,default=6);a=p.parse_args()
    audit=json.loads(a.audit.read_bytes())
    # Local calculation is permitted on an audited staging snapshot. It is
    # not a reader pin until receipt validation selects the exact variants.
    records=[r['record'] for r in audit['records'] if r['status']=='eligible-new']
    counts=coverage(a.snapshot,records,a.workers);a.output.write_text(''.join(json.dumps(r,sort_keys=True)+'\n' for r in counts),encoding='utf-8')
    print('Measured',len(counts),'with reader metric',flush=True)
if __name__=='__main__':main()
