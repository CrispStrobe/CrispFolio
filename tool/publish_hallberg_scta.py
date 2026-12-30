#!/usr/bin/env python3
"""Resume-safe free-runner publication of the reviewed Hallberg and SCTA batch.
Exact parent guards, immutable payloads, per-batch catalogue/manifest checks,
and HF object verification (LFS SHA-256 or Git blob SHA-1 + byte length).
"""
import argparse
from collections import Counter
import hashlib
import json
import os
from pathlib import Path
import time
from hallberg_bulk import BASE_REV, BOOK, scan, json_bytes, sha
from scta_research_expansion import retrieve, research
from mirror_hq_etext import TABLES, REPO, load_jsonl, jsonl

AUDIT_SHA='d52fb0ebcfd9033a9f5b5201026880cce16a481e3ad6a474a6e1104afa24a869'
AUDIT_PATH='audit/hallberg-v1-full-'+AUDIT_SHA+'.json'
SCTA_MANIFEST_SHA='eb98284d4b0fd9ead702707d2b7a92f1b22507ad940ac1a5aef7699ffd6119c3'
SCTA_AUDIT_PATH='research/scta-2026.10/summary.json'
SCTA_AUDIT_SHA='5dbc6335d0b28ebab68751fc1fc03da08b930fc07c98cdb45f05735fb867f09a'
RECEIPT='audit/hallberg-scta-publication-'+AUDIT_SHA+'.json'

def git_blob(data):return hashlib.sha1(b'blob '+str(len(data)).encode()+b'\0'+data).hexdigest()
def expected(data):return {'sha256':sha(data),'bytes':len(data),'git_sha1':git_blob(data)}

def merge(tables,manifest,rec):
    for t in TABLES:
        v=rec[t]
        prev=tables[t].setdefault(v['id'],v)
        if t in ('sources','variants') and prev!=v:raise ValueError('catalog collision '+v['id'])
    v=rec['variants'];nested=dict(id=v['id'],author=tables['authors'][rec['authors']['id']],work=tables['works'][rec['works']['id']],source=tables['sources'][rec['sources']['id']],variant={k:x for k,x in v.items() if k not in ('author','work','source')})
    if manifest.setdefault(v['id'],nested)!=nested:raise ValueError('manifest collision '+v['id'])

def verify_objects(api,revision,pins):
    # get_paths_info works for individual file paths without listing all repo
    # entries. HF exposes raw content hashes for LFS, Git blob IDs otherwise.
    paths=list(pins)
    for i in range(0,len(paths),100):
        infos=api.get_paths_info(REPO,paths[i:i+100],repo_type='dataset',revision=revision)
        found={x.path:x for x in infos}
        if set(found)!=set(paths[i:i+100]):raise ValueError('remote object missing')
        for path,x in found.items():
            p=pins[path]
            if x.size!=p['bytes']:raise ValueError('remote size mismatch '+path)
            lfs=getattr(x,'lfs',None)
            if lfs:
                if lfs.sha256!=p['sha256']:raise ValueError('LFS hash mismatch '+path)
            elif x.blob_id!=p['git_sha1']:raise ValueError('Git blob mismatch '+path)

def publish_batches(output,recs,extras):
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    from huggingface_hub.errors import HfHubHTTPError
    api=HfApi(token=os.environ['HF_TOKEN'])
    def remote(path,rev):return Path(hf_hub_download(REPO,path,repo_type='dataset',revision=rev,token=api.token)).read_bytes()
    # Highest source-supplied marked density first; all others follow. SCTA
    # records precede Hallberg and all chunks share one job.
    published=[];skipped=[]
    for start in range(0,len(recs),180):
        batch=recs[start:start+180]
        for attempt in range(5):
            rev=api.repo_info(REPO,repo_type='dataset',revision='main').sha
            tables={t:load_jsonl(remote('catalog/'+t+'.jsonl',rev)) for t in TABLES};manifest=load_jsonl(remote('manifest.jsonl',rev))
            by_book={m[1]:v for v in tables['variants'].values() if (m:=BOOK.search(v['path']))}
            paths={v['path']:v for v in tables['variants'].values()}
            new=[];omit=[];payloads={};pins={}
            for rec in batch:
                v=rec['variants'];path=v['path'];data=(output/path).read_bytes()
                if len(data)!=v['bytes'] or sha(data)!=v['sha256']:raise ValueError('local payload changed '+path)
                current=paths.get(path)
                book=BOOK.search(path)
                if book and book[1] in by_book:
                    other=by_book[book[1]]
                    if other['sha256']!=v['sha256'] or other['bytes']!=v['bytes']:raise ValueError('concurrent book collision '+book[1])
                    if other['id']==v['id'] and other==v:new.append(rec)
                    else:omit.append({'wanted':v['id'],'existing':other['id'],'path':other['path'],'sha256':other['sha256']})
                    pins[other['path']]=expected(data)
                    continue
                if current is not None:
                    if current!=v:raise ValueError('existing variant collision '+path)
                    new.append(rec);pins[path]=expected(data);continue
                merge(tables,manifest,rec);payloads[path]=data;pins[path]=expected(data);new.append(rec)
            if payloads:
                batch_raw=json_bytes({'schema':1,'audit_sha256':AUDIT_SHA,'records':new,'concurrent_equivalents':omit})
                batch_path='audit/hallberg-scta-batch-'+AUDIT_SHA+'-'+str(start//180+1)+'-'+sha(batch_raw)+'.json'
                payloads[batch_path]=batch_raw
                for t in TABLES:payloads['catalog/'+t+'.jsonl']=jsonl(tables[t])
                payloads['manifest.jsonl']=jsonl(manifest)
                try:
                    rev=api.create_commit(repo_id=REPO,repo_type='dataset',revision='main',parent_commit=rev,operations=[CommitOperationAdd(path_in_repo=p,path_or_fileobj=b) for p,b in payloads.items()],commit_message=f'Hallberg and SCTA reviewed e-texts batch {start//180+1}/{(len(recs)+179)//180}').oid
                except HfHubHTTPError as err:
                    if attempt==4 or err.response is None or err.response.status_code not in (409,412) or api.repo_info(REPO,repo_type='dataset',revision='main').sha==rev:raise
                    time.sleep(2**attempt);continue
                for path,data in payloads.items():
                    if path.startswith(('catalog/','audit/')) or path=='manifest.jsonl':
                        if sha(remote(path,rev))!=sha(data):raise ValueError('shared catalog readback mismatch '+path)
            verify_objects(api,rev,pins)
            published.extend(new);skipped.extend(omit)
            print('Verified batch',start//180+1,'revision',rev,'published/confirmed',len(new),'concurrent equivalents',len(omit),flush=True)
            break
    receipt={'schema':1,'hallberg_audit':AUDIT_PATH,'scta_audit':SCTA_AUDIT_PATH,'records':published,'concurrent_equivalents':skipped,'summary':{'count':len(published),'skipped_equivalent':len(skipped)}}
    extras=dict(extras);extras[RECEIPT]=json_bytes(receipt)
    for attempt in range(5):
        rev=api.repo_info(REPO,repo_type='dataset',revision='main').sha
        files=set(api.list_repo_files(REPO,repo_type='dataset',revision=rev));ops=[]
        for path,data in extras.items():
            if path in files:
                if remote(path,rev)!=data:raise ValueError('immutable evidence collision '+path)
                continue
            ops.append(CommitOperationAdd(path_in_repo=path,path_or_fileobj=data))
        try:
            if ops:rev=api.create_commit(repo_id=REPO,repo_type='dataset',revision='main',parent_commit=rev,operations=ops,commit_message='Hallberg full audit and SCTA research receipts').oid
            break
        except HfHubHTTPError as err:
            if attempt==4 or err.response is None or err.response.status_code not in (409,412) or api.repo_info(REPO,repo_type='dataset',revision='main').sha==rev:raise
            time.sleep(2**attempt)
    for path,b in extras.items():
        if sha(remote(path,rev))!=sha(b):raise ValueError('evidence readback mismatch '+path)
    # Verify all newly published/confirmed variants at the final immutable
    # release, not just at each batch commit.
    all_pins={r['variants']['path']:expected((output/r['variants']['path']).read_bytes()) for r in published}
    verify_objects(api,rev,all_pins)
    print('Verified final HF revision:',rev,'receipt',RECEIPT,'count',len(published),flush=True)

def restore(output,tables):
    # Per-batch receipts are atomic with the catalog edits and allow rebuild
    # even while the long publication job is still running.
    p=output/RECEIPT
    if p.exists():
        receipt=json.loads(p.read_bytes())
        audit=output/AUDIT_PATH
        if not audit.is_file() or sha(audit.read_bytes())!=AUDIT_SHA:raise ValueError('Hallberg audit mismatch')
        records=receipt['records']
    else:
        entries={}
        for batch in sorted((output/'audit').glob('hallberg-scta-batch-'+AUDIT_SHA+'-*.json')):
            raw=batch.read_bytes()
            if not batch.name.endswith('-'+sha(raw)+'.json'):raise ValueError('batch receipt digest mismatch')
            data=json.loads(raw)
            if data['audit_sha256']!=AUDIT_SHA:raise ValueError('batch audit mismatch')
            for rec in data['records']:
                key=rec['variants']['id']
                if entries.setdefault(key,rec)!=rec:raise ValueError('batch receipt conflict')
        records=list(entries.values())
    for rec in records:
        v=rec['variants'];data=(output/v['path']).read_bytes()
        if sha(data)!=v['sha256'] or len(data)!=v['bytes']:raise ValueError('staged payload changed '+v['path'])
        merge(tables,{},rec)
    return len(records)

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('folder',type=Path);a=p.parse_args()
    from huggingface_hub import hf_hub_download
    folder=a.folder;folder.mkdir(parents=True,exist_ok=True);base=folder/'baseline';base.mkdir(exist_ok=True)
    for name in ('authors','variants'):
        dest=base/(name+'.jsonl')
        if not dest.exists():dest.write_bytes(Path(hf_hub_download(REPO,'catalog/'+name+'.jsonl',repo_type='dataset',revision=BASE_REV)).read_bytes())
    out=folder/'staged';audit=scan(folder/'hallberg',out,base,workers=4);raw=json_bytes(audit)
    if sha(raw)!=AUDIT_SHA:raise ValueError('reviewed Hallberg audit changed: '+sha(raw))
    scta=folder/'scta';retrieve(scta)
    m=(scta/'manifest.json').read_bytes()
    if sha(m)!=SCTA_MANIFEST_SHA:raise ValueError('SCTA manifest changed')
    sc=research(scta,out,m)
    if sha((out/SCTA_AUDIT_PATH).read_bytes())!=SCTA_AUDIT_SHA:raise ValueError('reviewed SCTA audit changed')
    candidates=sorted((r for r in audit['records'] if r['status']=='eligible-new'),key=lambda r:(-r['pointing']['marked_words']/r['pointing']['arabic_words'],r['id']))
    recs=sc['records']+[r['record'] for r in candidates]
    extras={AUDIT_PATH:raw}
    for path in (out/'research'/'scta-2026.10').iterdir():extras[str(path.relative_to(out))]=path.read_bytes()
    publish_batches(out,recs,extras)
if __name__=='__main__':main()
