#!/usr/bin/env python3
"""One free runner, exact reviewed source pins, resumable immutable HF batches."""
import argparse, concurrent.futures, json, os, re, time
from pathlib import Path
from dcgas_full import BASE, HEADER, PINS, HF_BASE, EXTRA, PATTERN, scan, base_catalog, rawjson, sha
from mirror_hq_etext import TABLES, REPO, load_jsonl, jsonl
from mirror_dcgas_arabic import merge
from mirror_medieval_texts import fetch
from publish_hallberg_scta import expected, verify_objects


def acquire(folder):
    from huggingface_hub import hf_hub_download
    headers=json.loads(HEADER.read_bytes());pins=PINS.read_bytes();pin_data=json.loads(pins);base=folder/'baseline';base.mkdir(parents=True,exist_ok=True)
    for t in ('authors','works','variants'):
        p=base/(t+'.jsonl')
        if not p.exists():p.write_bytes(Path(hf_hub_download(REPO,'catalog/'+t+'.jsonl',repo_type='dataset',revision=HF_BASE)).read_bytes())
    cache=folder/'source';cache.mkdir(exist_ok=True)
    selected=[h['name'] for h in headers['records'] if not h['existing_variant'] and (h['status'].startswith('candidate') or h['name'] in EXTRA)]
    def get(name):
        if not PATTERN.fullmatch(name):raise ValueError('unsupported file '+name)
        p=cache/name
        if not p.exists():p.write_bytes(fetch(BASE+name,'www.graeco-arabic-studies.org'))
    with concurrent.futures.ThreadPoolExecutor(max_workers=5) as pool:list(pool.map(get,selected))
    output=folder/'staged';audit,observed=scan(headers,cache,base_catalog(base),output)
    if observed!={k:v for k,v in pin_data.items() if k!='audit_sha256'}:raise ValueError('reviewed DCGAS pins changed; re-audit required')
    audit_raw=rawjson(audit)
    # Audit pin is supplied explicitly by the local full-source review.
    if sha(audit_raw)!=pin_data['audit_sha256']:raise ValueError('audit changed')
    return output,audit,audit_raw,sha(pins)


def publish(output,audit,audit_raw,release_id):
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    from huggingface_hub.errors import HfHubHTTPError
    api=HfApi(token=os.environ['HF_TOKEN'])
    def remote(path,rev):return Path(hf_hub_download(REPO,path,repo_type='dataset',revision=rev,token=api.token)).read_bytes()
    def retry(err,attempt):
        if attempt==8 or err.response is None or err.response.status_code not in (409,412):raise err
        time.sleep(min(60,5*2**attempt))
    records=audit['records'];published=[];receipts=[]
    for start in range(0,len(records),70):
        batch=records[start:start+70];number=start//70+1
        receipt=rawjson({'schema':1,'release_id':release_id,'records':batch});receipt_path=f'audit/dcgas-full-batch-{release_id}-{number}-{sha(receipt)}.json'
        for attempt in range(9):
            rev=api.repo_info(REPO,repo_type='dataset',revision='main').sha
            tables={t:load_jsonl(remote('catalog/'+t+'.jsonl',rev)) for t in TABLES};manifest=load_jsonl(remote('manifest.jsonl',rev));existing=set(api.list_repo_files(REPO,repo_type='dataset',revision=rev));payloads={};pins={}
            dcgas={v['source']:v for v in tables['variants'].values() if v['source'].startswith('dcgas-2025-')}
            for r in batch:
                v=r['variants'];path=v['path'];data=(output/path).read_bytes()
                if (len(data),sha(data))!=(v['bytes'],v['sha256']):raise ValueError('staged payload changed')
                if v['source'] in dcgas and dcgas[v['source']]!=v:raise ValueError('concurrent DCGAS identity collision: '+v['source'])
                if path in existing:
                    if tables['variants'].get(v['id'])!=v:raise ValueError('existing payload not exactly catalogued: '+path)
                else:payloads[path]=data
                pins[path]=expected(data)
                if 'original_path' in v:
                    orig=v['original_path'];b=(output/orig).read_bytes()
                    if (len(b),sha(b))!=(v['original_bytes'],v['original_sha256']):raise ValueError('original evidence changed')
                    if orig not in existing:payloads[orig]=b
                    pins[orig]=expected(b)
            merge(tables,manifest,batch)
            if receipt_path in existing:
                if remote(receipt_path,rev)!=receipt:raise ValueError('immutable batch receipt collision')
            else:payloads[receipt_path]=receipt
            if payloads:
                for t in TABLES:payloads['catalog/'+t+'.jsonl']=jsonl(tables[t])
                payloads['manifest.jsonl']=jsonl(manifest)
                try:
                    rev=api.create_commit(repo_id=REPO,repo_type='dataset',revision='main',parent_commit=rev,operations=[CommitOperationAdd(path_in_repo=p,path_or_fileobj=b) for p,b in payloads.items()],commit_message=f'DCGAS full scholarly TEI batch {number}/{(len(records)+69)//70}').oid
                except HfHubHTTPError as err:retry(err,attempt);continue
                for p,b in payloads.items():
                    if p.startswith(('audit/','catalog/')) or p=='manifest.jsonl':
                        if remote(p,rev)!=b:raise ValueError('readback mismatch: '+p)
            verify_objects(api,rev,pins)
            published.extend(batch);receipts.append({'path':receipt_path,'sha256':sha(receipt)})
            print('Verified batch',number,rev,len(batch),flush=True);break
    full_path=f'audit/dcgas-full-audit-{sha(audit_raw)}.json'; coverage=''.join(json.dumps(r,sort_keys=True)+'\n' for r in audit['coverage']).encode();coverage_path=f'audit/dcgas-full-coverage-{sha(coverage)}.jsonl';final_path=f'audit/dcgas-full-publication-{release_id}.json'
    final=rawjson({'schema':1,'release_id':release_id,'audit':full_path,'coverage':coverage_path,'batch_receipts':receipts,'count':len(published),'records':published})
    extras={full_path:audit_raw,coverage_path:coverage,final_path:final}
    for attempt in range(9):
        rev=api.repo_info(REPO,repo_type='dataset',revision='main').sha;existing=set(api.list_repo_files(REPO,repo_type='dataset',revision=rev));ops=[]
        for path,data in extras.items():
            if path in existing:
                if remote(path,rev)!=data:raise ValueError('immutable final evidence collision')
            else:ops.append(CommitOperationAdd(path_in_repo=path,path_or_fileobj=data))
        try:
            if ops:rev=api.create_commit(repo_id=REPO,repo_type='dataset',revision='main',parent_commit=rev,operations=ops,commit_message='DCGAS full release audit and coverage').oid
            break
        except HfHubHTTPError as err:retry(err,attempt)
    for p,b in extras.items():
        if remote(p,rev)!=b:raise ValueError('final evidence changed')
    verify_objects(api,rev,{r['variants']['path']:expected((output/r['variants']['path']).read_bytes()) for r in published})
    catalogue=load_jsonl(remote('catalog/variants.jsonl',rev))
    if any(catalogue.get(r['variants']['id'])!=r['variants'] for r in published):raise ValueError('final catalogue mismatch')
    print('Verified final DCGAS revision',rev,'receipt',final_path,'count',len(published),flush=True)

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('folder',type=Path);a=p.parse_args();a.folder.mkdir(parents=True,exist_ok=True)
    output,audit,audit_raw,release_id=acquire(a.folder);publish(output,audit,audit_raw,release_id)
