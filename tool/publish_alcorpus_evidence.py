#!/usr/bin/env python3
"""Publish exact reviewed Tier B evidence and cleared TEI with existing HF secret.
No data is bundled with application code; stage the base64 evidence only on
the publication branch. All shared catalogue updates use guarded parents."""
import argparse
import base64
import hashlib
import io
import json
import os
from pathlib import Path, PurePosixPath
import time
import zipfile
from alcorpus_supplement import acquire, BASE, SPECS, REGISTRY
from mirror_medieval_texts import fetch
from mirror_dcgas_arabic import publish
from mirror_hq_etext import REPO

EVIDENCE_SHA='5eb28751abf7dd2bfe1aae17bc6c727cea5a5dc7bcea202ec79b8e001c3d7954'
EVIDENCE_PATH='audit/alcorpus-evidence-'+EVIDENCE_SHA+'.zip'
def sha(data):return hashlib.sha256(data).hexdigest()

def validate_evidence(raw):
    if sha(raw)!=EVIDENCE_SHA:raise ValueError('reviewed evidence digest mismatch')
    with zipfile.ZipFile(io.BytesIO(raw)) as z:
        if len(set(z.namelist()))!=len(z.namelist()) or sum(i.file_size for i in z.infolist())>32_000_000:raise ValueError('unsafe evidence archive')
        manifest=json.loads(z.read('manifest.json'))
        if (manifest['licence'],manifest['tier'])!=('CC-BY-SA-4.0','B'):raise ValueError('wrong evidence rights')
        if set(z.namelist())!=set(manifest['files'])|{'manifest.json'}:raise ValueError('manifest incomplete')
        for path,wanted in manifest['files'].items():
            if PurePosixPath(path).is_absolute() or '..' in PurePosixPath(path).parts or sha(z.read(path))!=wanted:raise ValueError('invalid evidence member')
    return raw

def publish_evidence(raw):
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    from huggingface_hub.errors import HfHubHTTPError
    api=HfApi(token=os.environ['HF_TOKEN'])
    def remote(rev):return Path(hf_hub_download(REPO,EVIDENCE_PATH,repo_type='dataset',revision=rev,token=api.token)).read_bytes()
    for attempt in range(3):
        rev=api.repo_info(REPO,repo_type='dataset',revision='main').sha
        if EVIDENCE_PATH in api.list_repo_files(REPO,repo_type='dataset',revision=rev):
            if sha(remote(rev))!=EVIDENCE_SHA:raise ValueError('immutable evidence collision')
            break
        try:
            rev=api.create_commit(repo_id=REPO,repo_type='dataset',revision='main',parent_commit=rev,operations=[CommitOperationAdd(path_in_repo=EVIDENCE_PATH,path_or_fileobj=raw)],commit_message='ALCorpus reviewed Tier B catalogue and alignment candidate evidence').oid
            break
        except HfHubHTTPError as err:
            if attempt==2 or err.response is None or err.response.status_code not in (409,412) or api.repo_info(REPO,repo_type='dataset',revision='main').sha==rev:raise
            time.sleep(2**attempt)
    if sha(remote(rev))!=EVIDENCE_SHA:raise ValueError('remote evidence mismatch')
    print('Verified evidence revision:',rev,flush=True)

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('evidence_base64',type=Path);p.add_argument('output',type=Path);a=p.parse_args()
    evidence=validate_evidence(base64.b64decode(a.evidence_base64.read_bytes().strip(),validate=True))
    cache=a.output/'cache';cache.mkdir(parents=True,exist_ok=True)
    for name in sorted(SPECS):(cache/name).write_bytes(fetch(BASE+name,'www.graeco-arabic-studies.org'))
    reg=acquire(cache,a.output);raw=(json.dumps(reg,ensure_ascii=False,indent=2,sort_keys=True)+'\n').encode()
    if raw!=REGISTRY.read_bytes():raise ValueError('source metadata or payload changed since review')
    publish(a.output,reg['records'],raw,audit_prefix='alcorpus-supplement',message='Seven ALCorpus related DCGAS Greek and Arabic Tier B editions')
    publish_evidence(evidence)
if __name__=='__main__':main()
