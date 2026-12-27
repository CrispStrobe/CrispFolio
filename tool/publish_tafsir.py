"""Publish an approved audit under a lease, then verify with independent public downloads."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import os
from pathlib import Path
import re

from licence_tiers import tier, tier_index
from mirror_arabic_vocalized import ID, TABLES, TARGET, jsonl, load_jsonl, merge, sha
from mirror_tafsir import A, B, fetch


def checked(raw, read):
    doc = json.loads(raw)
    if doc['held'] or not doc['items']:
        raise ValueError('incomplete acquisition')
    records = []
    for item in doc['items']:
        record = item['record']
        v = record['variants']
        a, w, s = (v[k] for k in ('author','work','source'))
        root = f'authors/{a}/works/{w}/{s}/'
        original = 'original.json' if s == 'tafsir-center' else 'original.txt'
        licence = {'tafsir-center': A, 'openiti-tafsir': B}.get(s)
        if (not licence or not all(ID.fullmatch(x) for x in (a,w,s)) or
                v['id'] != f'{a}/{w}/{s}/ar' or v['path'] != root+'ar.csv' or
                v['licence'] != licence or record['sources']['licence'] != licence or
                v['licence_tier'] != tier(licence) or v['store_eligible'] is not (licence == A) or
                set(item['files']) != {root+x for x in ('ar.csv', original, 'LICENCE.txt','attribution.json')} or
                item['files'][v['path']] != v['sha256'] or item['files'][root+original] != v['source_sha256']):
            raise ValueError('invalid witness '+v['id'])
        for path, digest in item['files'].items():
            if sha(read(path)) != digest:
                raise ValueError('checksum mismatch '+path)
        records.append(record)
    if len({r['variants']['id'] for r in records}) != len(records):
        raise ValueError('duplicate witnesses')
    return records


def catalogs(read):
    return ({t: load_jsonl(read(f'catalog/{t}.jsonl')) for t in TABLES},
            load_jsonl(read('manifest.jsonl')))


def publish(folder, audit, raw):
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    records = checked(raw, lambda p: (folder/p).read_bytes())
    api = HfApi(token=os.environ['HF_TOKEN'])
    base = api.repo_info(TARGET, repo_type='dataset', revision='main').sha
    existing = set(api.list_repo_files(TARGET, repo_type='dataset', revision=base))

    def remote(path):
        return Path(hf_hub_download(TARGET, path, repo_type='dataset', revision=base)).read_bytes()

    tables, manifest = catalogs(remote)
    merge(tables, manifest, records)
    snapshot = tier_index(manifest)
    updates = {f'catalog/{t}.jsonl': jsonl(tables[t]) for t in TABLES}
    updates['manifest.jsonl'] = jsonl(manifest)
    immutable = {audit: raw, f'audit/licence-tiers-{sha(snapshot)[:16]}.jsonl': snapshot}
    for item in json.loads(raw)['items']:
        for path in item['files']:
            immutable[path] = str(folder/path)
    for path, data in immutable.items():
        if path in existing:
            if remote(path) != (Path(data).read_bytes() if isinstance(data,str) else data):
                raise ValueError('payload collision '+path)
        else:
            updates[path] = data
    ops = [CommitOperationAdd(path_in_repo=p, path_or_fileobj=d) for p,d in updates.items()]
    rev = api.create_commit(repo_id=TARGET, repo_type='dataset', revision='main',
                            parent_commit=base, operations=ops,
                            commit_message='Arabic tafsīr and Qurʾānic studies with provenance and gaps').oid
    print('Published', rev, sha(snapshot), flush=True)
    (folder/'revision').write_text(rev)


def verify(rev, audit, raw, folder):
    if not re.fullmatch('[a-f0-9]{40}', rev):
        raise ValueError('immutable revision required')

    def remote(p):
        return fetch(f'https://huggingface.co/datasets/{TARGET}/resolve/{rev}/{p}')

    if remote(audit) != raw:
        raise ValueError('audit mismatch')
    records = checked(raw, lambda p: (folder/p).read_bytes())
    files = {k:v for i in json.loads(raw)['items'] for k,v in i['files'].items()}

    def check(p):
        if sha(remote(p)) != files[p]:
            raise ValueError('readback mismatch '+p)

    with ThreadPoolExecutor(4) as pool:
        list(pool.map(check,files))
    tables, manifest = catalogs(remote)
    expected = {}
    copies = {t: dict(rows) for t,rows in tables.items()}
    merge(copies, expected, records)
    if copies != tables or any(manifest.get(k) != x for k,x in expected.items()):
        raise ValueError('catalog or manifest mismatch')
    snapshot = tier_index(manifest)
    check_path = f'audit/licence-tiers-{sha(snapshot)[:16]}.jsonl'
    if remote(check_path) != snapshot:
        raise ValueError('tier mismatch')
    print('Verified', rev, len(files), sha(raw), sha(snapshot), flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('mode', choices=['publish','verify'])
    parser.add_argument('folder', type=Path)
    parser.add_argument('digest')
    args = parser.parse_args()
    raw = (args.folder/'audit.json').read_bytes()
    if sha(raw) != args.digest:
        raise ValueError('unreviewed audit '+sha(raw))
    name = f'audit/tafsir-{sha(raw)[:16]}.json'
    if args.mode == 'publish':
        publish(args.folder, name, raw)
    else:
        verify((args.folder/'revision').read_text().strip(), name, raw, args.folder)
