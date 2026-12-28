#!/usr/bin/env python3
"""Active-source quarantine for two precisely identified historical VN holds.

Historical Git/HF audit receipts remain immutable. No history rewriting. This
tool never retrieves an upstream VN export or changes other editions. The HF
operation compares the exact known digest, uses an optimistic parent commit,
and removes only the two held variants and their otherwise unused sources.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path

HOLDS = {
    ('elementatio-theologica-proclus', 'grc'): (
        'proclus/elementatio-theologica-proclus/vetera-novis/grc-tei',
        'e5557ba3ed23191a2ef12b68ba4b96987f0ccf990cceaaa46caed298a4dbf297',
    ),
    ('proclus-in-platonis-cratylum', 'en'): (
        'proclus/proclus-in-platonis-cratylum/vetera-novis-paired-en/en-tei',
        '855e9b765b8652b04c691fba27f836db7c300a01bd5aae692cec25773510d583',
    ),
}


def held(row):
    return (row['slug'], row['language']) in HOLDS


def path_for(ident):
    author, work, source, variant = ident.split('/')
    return f'authors/{author}/works/{work}/{source}/{variant}.xml'


def remove_active(tables, manifest):
    """Fail closed on identity/digest mismatch; leave unrelated works untouched."""
    for ident, expected in HOLDS.values():
        variant = tables['variants'].get(ident)
        nested = manifest.get(ident)
        for obj in (variant, nested.get('variant') if nested else None):
            if obj is not None and (obj.get('sha256') != expected or obj.get('path') != path_for(ident)):
                raise ValueError(f'Legacy hold identity/digest changed: {ident}')
    for ident, _ in HOLDS.values():
        tables['variants'].pop(ident, None)
        manifest.pop(ident, None)
        source = ident.rsplit('/', 1)[0]
        if not any(k.startswith(source + '/') for k in tables['variants']):
            tables['sources'].pop(source, None)


def _publish_once():
    import os
    from huggingface_hub import HfApi, CommitOperationAdd, CommitOperationDelete, hf_hub_download
    from mirror_hq_etext import REPO, TABLES, load_jsonl, jsonl
    api = HfApi(token=os.environ['HF_TOKEN'])
    rev = api.repo_info(REPO, repo_type='dataset', revision='main').sha

    def read(path, revision=rev):
        return Path(hf_hub_download(REPO, path, repo_type='dataset', revision=revision, token=api.token)).read_bytes()

    existing = set(api.list_repo_files(REPO, repo_type='dataset', revision=rev))
    tables = {t: load_jsonl(read('catalog/' + t + '.jsonl')) for t in TABLES}
    manifest = load_jsonl(read('manifest.jsonl'))
    ops = []
    removed = []
    for ident, expected in HOLDS.values():
        path = path_for(ident)
        if path in existing:
            if hashlib.sha256(read(path)).hexdigest() != expected:
                raise ValueError('Refusing to delete changed source: ' + path)
            ops.append(CommitOperationDelete(path_in_repo=path))
            removed.append(path)
    remove_active(tables, manifest)
    new = {f'catalog/{t}.jsonl': jsonl(tables[t]) for t in ('sources', 'variants')}
    new['manifest.jsonl'] = jsonl(manifest)
    updates = {p: b for p, b in new.items() if b != read(p)}
    ops.extend(CommitOperationAdd(path_in_repo=p, path_or_fileobj=b) for p, b in updates.items())
    if ops:
        receipt = json.dumps({'schema': 1, 'prior_revision': rev, 'holds': [
            {'id': ident, 'sha256': sha, 'path': path_for(ident)} for ident, sha in HOLDS.values()
        ], 'removed_paths': removed, 'policy': 'Active removal only; immutable historical receipts retained.'},
            indent=2).encode() + b'\n'
        audit = 'audit/vn-legacy-hold-' + hashlib.sha256(receipt).hexdigest() + '.json'
        ops.append(CommitOperationAdd(path_in_repo=audit, path_or_fileobj=receipt))
        rev = api.create_commit(repo_id=REPO, repo_type='dataset', revision='main', parent_commit=rev,
                                operations=ops, commit_message='Withhold two reviewed VN legacy source payloads').oid
        if read(audit, rev) != receipt:
            raise ValueError('Hold audit mismatch')
    paths = set(api.list_repo_files(REPO, repo_type='dataset', revision=rev))
    for ident, _ in HOLDS.values():
        if path_for(ident) in paths:
            raise ValueError('Held legacy payload still visible')
    for p, b in new.items():
        if read(p, rev) != b:
            raise ValueError('Hold catalogue readback mismatch: ' + p)
    print('Verified active VN quarantine at HF revision:', rev)

def publish():
    import time
    from huggingface_hub.errors import HfHubHTTPError
    for attempt in range(3):
        try:
            return _publish_once()
        except HfHubHTTPError as err:
            if attempt==2 or err.response is None or err.response.status_code not in (409,412):
                raise
            time.sleep(2**attempt)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--publish', action='store_true', required=True)
    parser.parse_args()
    publish()
