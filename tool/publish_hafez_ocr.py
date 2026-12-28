#!/usr/bin/env python3
"""Acquire independent Toronto Clarke OCR, verify exact files, optionally publish.

No Perseus text, markup or alignment is read. Keep raw OCR bytes unchanged.
"""
import argparse
import hashlib
import json
from pathlib import Path
import tempfile
import time
from urllib.request import urlopen

REGISTRY = Path(__file__).with_name('hafez_independent_ocr.json')
REPO = 'cstr/crispfolio-sources'
AUDIT = 'audit/hafez_independent_ocr.json'


def fetch(url):
    with urlopen(url, timeout=90) as response:
        return response.read()


def check_metadata(row, meta):
    md = meta['metadata']
    if (md.get('identifier') != row['id'] or md.get('date') != '1891'
        or md.get('volume') != str(row['volume'])
        or md.get('possible-copyright-status') != 'NOT_IN_COPYRIGHT'
        or md.get('contributor') != 'Robarts - University of Toronto'
        or md.get('rights') or md.get('licenseurl')
        or str(md.get('access-restricted-item', 'false')).lower() not in ('false', '0', 'none', '')):
        raise ValueError(f'Rights or edition changed: {row["id"]}')
    matches = [f for f in meta['files'] if f.get('name') == f'{row["id"]}_djvu.txt'
        and not f.get('private') and f.get('format') == 'DjVuTXT'
        and int(f['size']) == row['bytes'] and f.get('sha1') == row['sha1']]
    if len(matches) != 1:
        raise ValueError(f'OCR metadata changed: {row["id"]}')


def check_bytes(row, data):
    if (len(data) != row['bytes'] or hashlib.sha1(data).hexdigest() != row['sha1']
        or hashlib.sha256(data).hexdigest() != row['sha256']):
        raise ValueError(f'OCR bytes changed: {row["id"]}')
    data.decode('utf-8')


def acquire(output, *, local=None):
    registry = json.loads(REGISTRY.read_text())
    result = {}
    for row in registry['records']:
        check_metadata(row, json.loads(fetch(row['rightsEvidence'])))
        raw = (local / (row['id'] + '.txt')).read_bytes() if local else fetch(row['download'])
        check_bytes(row, raw)
        target = output / row['path']
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(raw)
        result[row['path']] = target
        print(f'Verified {row["path"]} {len(raw)} bytes SHA-256 {row["sha256"]}', flush=True)
    audit = output / AUDIT
    audit.parent.mkdir(parents=True, exist_ok=True)
    audit.write_bytes(REGISTRY.read_bytes())
    result[AUDIT] = audit
    return result


def publish(files):
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    from huggingface_hub.utils import HfHubHTTPError
    api = HfApi()
    def read_at(path, revision):
        return Path(hf_hub_download(REPO, path, repo_type='dataset', revision=revision)).read_bytes()
    for attempt in range(5):
        parent = api.repo_info(REPO, repo_type='dataset').sha
        operations = []
        for path, target in files.items():
            if api.file_exists(REPO, path, repo_type='dataset', revision=parent):
                if read_at(path, parent) != target.read_bytes():
                    raise ValueError(f'Refusing to overwrite differing existing data: {path}')
            else:
                operations.append(CommitOperationAdd(path_in_repo=path, path_or_fileobj=target))
        try:
            revision = (api.create_commit(REPO, repo_type='dataset', operations=operations,
                parent_commit=parent, commit_message='Add independently sourced Clarke 1891 OCR witnesses').oid
                if operations else parent)
            break
        except HfHubHTTPError as exc:
            if exc.response.status_code not in (409, 412) or attempt == 4:
                raise
            time.sleep(attempt + 1)
    for path, target in files.items():
        raw = read_at(path, revision)
        if raw != target.read_bytes():
            raise ValueError(f'Remote readback differs: {path}')
        print(f'Readback verified {path} {len(raw)}', flush=True)
    print(f'Verified HF revision: {revision}', flush=True)
    return revision


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--publish', action='store_true')
    parser.add_argument('--local', type=Path, help='Use previously acquired OCR, still check provider metadata')
    args = parser.parse_args()
    with tempfile.TemporaryDirectory() as folder:
        files = acquire(Path(folder), local=args.local)
        if args.publish:
            publish(files)
