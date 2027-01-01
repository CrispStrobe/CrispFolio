"""Publish immutable pilot derivatives and audit data, never overwrite the originals."""
import hashlib
import json
from pathlib import Path
import os
import sys
import gzip
import time

from latin_inventory import REPO, REVISION, print_packs


def digest(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


def main():
    report = json.loads(Path('inventory.json').read_bytes())
    if report['revision'] != REVISION or report['counts'].get('failed'):
        raise ValueError('Snapshot audit incomplete')
    registered = print_packs()
    if report['scope'] == 'dux-1520':
        audited = {item['path']: item['sha256'] for item in report['files'] if item['status'] == 'candidate'}
        if audited != {path: item['pack_sha256'] for path, item in registered.items()}:
            raise ValueError('Dux snapshot audit incomplete')
    elif report['scope'] != 'catalogue':
        raise ValueError('Unknown snapshot audit scope')
    root = Path('readings')
    maps = json.loads((root / 'boundaries.json').read_bytes())
    prints = {w['id']: w for w in registered.values()}
    files = [Path('inventory.json'), root / 'boundaries.json', Path('docs/DUX_READING_V2.md'),
             Path('docs/benchmarks/dux-1520-i30-print.tei.xml')]
    companion_count = 0
    for item in maps:
        if item['id'] not in prints:
            continue
        w = prints.pop(item['id'])
        if digest(Path('candidates') / w['pack_path']) != w['pack_sha256']:
            raise ValueError('Dux source revision mismatch')
        if item['licence'] != w['licence'] or len(item['boundaries']) != w['passages']:
            raise ValueError('Dux metadata mismatch')
        files.append(root / (item['reading'] + '.folio.gz'))
        companion_count += 1
        with gzip.open(files[-1], 'rb') as f:
            if f.read(8) != b'FOLIO1\n\n':
                raise ValueError('Not a pack')
    if prints or companion_count != 4:
        raise ValueError('Expected exactly four print companions')
    prefix = 'audit/dux-reading-v2/' + os.environ['GITHUB_SHA']
    if sys.argv[1:] == ['--check']:
        print('Ready to stage', len(files), 'files and', len(maps), 'boundary maps')
        return
    if sys.argv[1:] != ['--publish'] or os.environ.get('GITHUB_REF') != 'refs/heads/main':
        raise ValueError('Publish only on main')
    from huggingface_hub import CommitOperationAdd, HfApi, hf_hub_download
    from huggingface_hub.errors import HfHubHTTPError
    api = HfApi()
    paths = [prefix + '/' + p.name for p in files]
    for attempt in range(5):
        parent = api.dataset_info(REPO).sha
        present = [api.file_exists(REPO, path, repo_type='dataset', revision=parent) for path in paths]
        if all(present):
            revision = parent
            break
        if any(present):
            raise ValueError('Incomplete existing release')
        ops = [CommitOperationAdd(path_in_repo=path, path_or_fileobj=str(p))
               for path, p in zip(paths, files, strict=True)]
        try:
            revision = api.create_commit(
                repo_id=REPO, repo_type='dataset', parent_commit=parent, operations=ops,
                commit_message='Add experimental Latin OCR maps and four Dux readings',
            ).oid
            break
        except HfHubHTTPError as err:
            if attempt == 4 or err.response is None or err.response.status_code not in (409, 412):
                raise
            time.sleep(5 * (2 ** attempt))
    print('Dataset revision', revision, flush=True)
    for p in files:
        fetched = hf_hub_download(REPO, prefix + '/' + p.name, repo_type='dataset',
                                  revision=revision, force_download=True)
        if digest(fetched) != digest(p):
            raise ValueError('Readback mismatch: ' + p.name)
    print('Verified', len(files), 'files in', prefix)


if __name__ == '__main__':
    main()
