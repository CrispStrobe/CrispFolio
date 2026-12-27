"""Resume only unindexed Reichenau records, never republish an existing pair."""
import json
from pathlib import Path
import re
from mirror_medieval_followup import REGISTRY, HELD, reichenau, verify_batch, REPO


def pending(registry, published, existing):
    indexed = {v['id'].removeprefix('medieval-ocr.blb-') for b in published for v in b['files'] if v['id'].startswith('medieval-ocr.blb-')}
    found = {}
    for path in existing:
        m = re.search(r'/blb-(\d+)/[^/]+-(ocr\.txt|alto\.xml)$', path)
        if m:
            found.setdefault(m[1],set()).add(m[2])
    for item in registry['blb']['candidates']:
        ident = item['source'][4:]
        if ident in indexed: continue
        if found.get(ident):
            print('Existing unindexed BLB; verify receipt without upload',ident,sorted(found[ident]),flush=True)
            continue
        yield item


def main():
    from huggingface_hub import HfApi
    registry=json.loads(REGISTRY.read_text())
    published=json.loads(REGISTRY.with_name('medieval_witness_published.json').read_text())
    existing=HfApi().list_repo_files(REPO,repo_type='dataset')
    rows=[]; size=0
    for item in pending(registry,published,existing):
        try: new=reichenau(item)
        except HELD as exc:
            print('Held BLB',item['source'],str(exc),flush=True); continue
        amount=sum(v['bytes'] for _,v,_ in new)
        if rows and (size+amount>200_000_000 or len(rows)>=12):
            verify_batch(rows); rows=[]; size=0
        rows.extend(new); size+=amount
        print('Acquired BLB',item['source'],amount,flush=True)
    if rows: verify_batch(rows)


if __name__=='__main__': main()
