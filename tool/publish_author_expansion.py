#!/usr/bin/env python3
"""One leased, text-only publication for Graz letters and Chartres/Anselm LTA."""
from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from pathlib import Path
import re
import tempfile
import time
import urllib.request

import hammer_correspondence as hammer
from mirror_lta_expansion import rows_from
from mirror_medieval_priority import publish
from mirror_medieval_texts import REPO, snapshot

CHARTRES=Path(__file__).with_name('medieval_lta_chartres_audit.json')
PIN=Path(__file__).with_name('author_expansion_published.json')


def registry():
    return dict(hammer=json.loads(hammer.REGISTRY.read_text()), chartres=json.loads(CHARTRES.read_text()))


def download(url):
    if not url.startswith(('https://gams.uni-graz.at/o:hpe.letter.', 'https://lta.bbaw.de/text/xml/',
                           f'https://huggingface.co/datasets/{REPO}/resolve/')):
        raise ValueError('unexpected source URL')
    with urllib.request.urlopen(url,timeout=180) as r:
        return r.read()


def acquire(audit, cached=None):
    h=[e for e in audit['hammer']['editions'] if e['decision']=='publish-tier-b']
    c=[e for e in audit['chartres']['editions'] if e['decision']=='publish-tier-b']
    if len(h)!=25 or len(c)!=17:
        raise ValueError('unexpected reviewed scope')
    def letter(e):
        if e['download_url'] != hammer.BASE+'o:hpe.letter.'+e['id']+'/TEI_SOURCE':
            raise ValueError('unexpected letter source')
        raw=(cached/f'letter-{e["id"]}.xml').read_bytes() if cached else download(e['download_url'])
        return hammer.records(e,raw)
    with ThreadPoolExecutor(max_workers=3) as executor:
        letters=list(executor.map(letter,h))
    latin=list(rows_from(audit['chartres'],cached))
    for common,v,_ in latin:
        # Distinguish the source attribution from modern authorship consensus.
        if v['source_url'].endswith('/70585_188_4491'):
            note=' Attribution of De sex principiis to Gilbert of Poitiers is disputed.'
            v['notes']+=note
            common[2]['notes']+=note
    rows=letters+latin
    if len({v['path'] for _,v,_ in rows})!=42:
        raise ValueError('duplicate payload paths')
    return rows


def pin(revision, receipt_path, audit, rows):
    if not re.fullmatch(r'[0-9a-f]{40}',revision) or not re.fullmatch(r'audit/medieval_[0-9a-f]{64}\.json',receipt_path):
        raise ValueError('immutable revision and receipt required')
    def remote(path):
        return download(f'https://huggingface.co/datasets/{REPO}/resolve/{revision}/{path}')
    raw=remote(receipt_path)
    if receipt_path!='audit/'+snapshot(raw):
        raise ValueError('receipt digest mismatch')
    receipt=json.loads(raw)
    if receipt != dict(registry=audit,published=[v for _,v,_ in rows]):
        raise ValueError('receipt does not agree with audited batch')
    def check(row):
        common,v,_=row
        data=remote(v['path'])
        if len(data)!=v['bytes'] or hashlib.sha256(data).hexdigest()!=v['sha256']:
            raise ValueError('remote payload mismatch: '+v['path'])
        print('Independently verified',v['path'],flush=True)
        return dict(v,reader_author=common[0]['name'],reader_title=common[1]['title'],
                    reader_edition=common[2]['title'],reader_source=common[2]['url'])
    with ThreadPoolExecutor(max_workers=4) as executor:
        files=list(executor.map(check,rows))
    return dict(revision=revision,receipt=receipt_path,files=files)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--cached',type=Path)
    p.add_argument('--publish',action='store_true')
    p.add_argument('--revision')
    p.add_argument('--receipt')
    args=p.parse_args()
    audit=registry();rows=acquire(audit,args.cached)
    print('Validated',len(rows),'text-only payloads',flush=True)
    if args.publish:
        from huggingface_hub.utils import HfHubHTTPError
        with tempfile.TemporaryDirectory() as tmp:
            f=Path(tmp)/'registry.json';f.write_text(json.dumps(audit,ensure_ascii=False))
            for i in range(3):
                try:
                    revision=publish(rows,f)
                    break
                except HfHubHTTPError as exc:
                    if i==2 or exc.response.status_code not in (409,412):
                        raise
                    time.sleep(3*(i+1))
        receipt=json.dumps(dict(registry=audit,published=[v for _,v,_ in rows]),ensure_ascii=False,indent=2).encode()
        receipt_path='audit/'+snapshot(receipt)
        result=pin(revision,receipt_path,audit,rows)
        PIN.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
        print('Independent verification passed',len(result['files']),revision,receipt_path,flush=True)
    elif args.revision:
        result=pin(args.revision,args.receipt,audit,rows)
        PIN.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')

if __name__=='__main__':
    main()
