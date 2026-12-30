"""Pin separately licensed Hallberg translations after exact remote readback."""
import argparse,json,hashlib
from pathlib import Path
from hallberg_reader_index import build_row,reader_id
ROOT=Path(__file__).resolve().parents[1]

def materialize(receipt,revision,catalogue,root=ROOT):
    raw=receipt.read_bytes();data=json.loads(raw);variants={r['id']:r for r in map(json.loads,catalogue.read_text().splitlines())};counts={r['reader']:r for r in data['coverage']};selected=[];cv=[];seen=set()
    for rec in data['records']:
        v=rec['variants'];row=build_row(rec,revision);rid=reader_id(v)
        if variants.get(v['id'])!=v or rid in seen:raise ValueError('mixed remote variant mismatch')
        seen.add(rid);c=counts[rid]
        if (c['sha256'],c['path'],c['licence_tier'])!=(v['sha256'],v['path'],v['tier']):raise ValueError('mixed coverage source mismatch')
        cv.append(c);selected.append({k:{x:r[x] for x in keys if x in r} for k,keys in {'authors':('name',),'works':('title',),'sources':('translation_status','category'),'variants':('id','work','source','path','sha256','bytes','language','licence','tier','credit','source_url','notes')}.items() for r in [rec[k]]})
    (root/'tool/hallberg_mixed_reader.json').write_text(json.dumps({'schema':1,'revision':revision,'receipt_sha256':hashlib.sha256(raw).hexdigest(),'records':selected},ensure_ascii=False,separators=(',',':'))+'\n',encoding='utf-8')
    (root/'tool/hallberg_mixed_coverage.jsonl').write_text(''.join(json.dumps(r,sort_keys=True)+'\n' for r in sorted(cv,key=lambda r:r['reader'])),encoding='utf-8')
    return len(selected)

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('receipt',type=Path);p.add_argument('revision');p.add_argument('catalogue',type=Path);p.add_argument('--root',type=Path,default=ROOT);a=p.parse_args();print('Reader rows:',materialize(a.receipt,a.revision,a.catalogue,a.root))
