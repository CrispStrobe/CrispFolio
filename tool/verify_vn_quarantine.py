#!/usr/bin/env python3
"""Verify the pinned VN quarantine without retrieving any held TEI.

    python tool/verify_vn_quarantine.py --online --cache /tmp/vn-audit
    python tool/verify_vn_quarantine.py --cache /tmp/vn-audit

The first command fills missing metadata with public GET requests. The second
is strictly offline. Neither mode publishes anything or reads a moving branch.
"""
from __future__ import annotations

import argparse
import hashlib
import json
from pathlib import Path
import urllib.request

from vn_legacy_holds import HOLDS, path_for

REPO = 'cstr/crispfolio-sources'
EXPOSURE = Path(__file__).with_name('vn_legacy_exposure.json')
TABLES = {'sources': 'catalog/sources.jsonl', 'variants': 'catalog/variants.jsonl',
          'manifest': 'manifest.jsonl'}
LISTING, HISTORY = 'hf-files.json', 'hf-history.json'
# SHA-256 over sorted (path, blob ID, byte size, optional LFS SHA-256) tuples.
# Pin both complete inventories to detect even matching truncations of a cache.
INVENTORIES = {
    '53879f98fbbf37d88e2d05e9874eb2b66d1fc68d': '5c4e074bcbbfb0e4182b019b753c60ef4618f47764f2a8ed111d9d591f358711',
    'd1ef189a2ae83bb7ec3fbb96f3214461e62f191e': 'd8a5777a07c33288788d27f98f2c4a524dfc1d7c44ac27402acf0801f7291c44',
}


def require(condition, message):
    if not condition:
        raise ValueError(message)


def receipt(prior):
    holds = [{'id': i, 'sha256': sha, 'path': path_for(i)} for i, sha in HOLDS.values()]
    data = json.dumps({'schema': 1, 'prior_revision': prior, 'holds': holds,
                       'removed_paths': [h['path'] for h in holds],
                       'policy': 'Active removal only; immutable historical receipts retained.'},
                      indent=2).encode() + b'\n'
    return 'audit/vn-legacy-hold-' + hashlib.sha256(data).hexdigest() + '.json', data


def reader(cache, online):
    prior, held = INVENTORIES
    audit, _ = receipt(prior)
    urls = {(held, HISTORY): f'https://huggingface.co/api/datasets/{REPO}/commits/{held}?limit=2'}
    for rev in INVENTORIES:
        urls[rev, LISTING] = f'https://huggingface.co/api/datasets/{REPO}/revision/{rev}?blobs=true'
        for path in [*TABLES.values(), *([audit] if rev == held else [])]:
            urls[rev, path] = f'https://huggingface.co/datasets/{REPO}/resolve/{rev}/{path}'

    def read(rev, path):
        # Even cached reads must be one of these ten metadata requests.
        require((rev, path) in urls, 'unexpected revision or path')
        local = cache / rev / path if cache is not None else None
        if local is not None and local.is_file():
            return local.read_bytes()
        if not online:
            raise FileNotFoundError(f'Missing offline metadata {rev}/{path}')
        with urllib.request.urlopen(urls[rev, path], timeout=120) as response:
            data = response.read(20_000_001)
        require(len(data) <= 20_000_000, 'unexpected metadata size')
        if local is not None:
            local.parent.mkdir(exist_ok=True, parents=True)
            with local.open('xb') as stream:
                stream.write(data)
        return data

    return read


def inventory(data, rev):
    info = json.loads(data)
    require(info['id'] == REPO and info['sha'] == rev, 'wrong HF snapshot')
    rows = info['siblings']
    items = {x['rfilename']: (x['blobId'], x['size'], x.get('lfs', {}).get('sha256')) for x in rows}
    require(len(items) == len(rows), 'duplicate repository path')
    compact = json.dumps(sorted((k, *v) for k, v in items.items()), separators=(',', ':')).encode()
    require(hashlib.sha256(compact).hexdigest() == INVENTORIES[rev], 'repository inventory drift')
    return items


def check_blob(data, expected):
    oid, size, lfs = expected
    require(len(data) == size, 'metadata size mismatch')
    if lfs:
        require(hashlib.sha256(data).hexdigest() == lfs, 'LFS metadata mismatch')
    else:
        blob = f'blob {size}\0'.encode() + data
        require(hashlib.sha1(blob).hexdigest() == oid, 'Git metadata mismatch')


def check_files(before, after, targets, audit):
    removed = {x['path'] for x in targets.values()}
    require(before.keys() - after.keys() == removed, 'unexpected deleted paths')
    require(after.keys() - before.keys() == {audit}, 'unexpected added paths')
    changed = {k for k in before.keys() & after.keys() if before[k] != after[k]}
    require(changed == set(TABLES.values()), 'unexpected modified paths')
    for ident, record in targets.items():
        path = path_for(ident)
        require(record['path'] == path and before[path] == (record['git_oid'], record['bytes'], None),
                'held object identity mismatch')
        require(before[path] not in after.values(), 'held object survives at another path')


def check_rows(table, before, after, targets):
    """Independently subtract exact rows. Preserve every other byte, including order."""
    hashes = dict(HOLDS.values())
    sources = {i.rsplit('/', 1)[0] for i in targets}
    removed = sources if table == 'sources' else set(targets)
    kept = bytearray()
    seen = set()
    for line in before.splitlines(keepends=True):
        row = json.loads(line)
        ident = row['id']
        require(ident not in seen, 'duplicate catalogue identity')
        seen.add(ident)
        if ident not in removed:
            if table != 'sources':
                require(ident.rsplit('/', 1)[0] not in sources, 'source has a surviving variant')
            kept.extend(line)
        elif table != 'sources':
            obj = row['variant'] if table == 'manifest' else row
            require(obj['id'] == ident and obj['path'] == path_for(ident)
                    and obj['sha256'] == hashes[ident] and obj['bytes'] == targets[ident]['bytes'],
                    'held variant mismatch')
    require(removed <= seen, 'missing parent rows')
    require(kept == after, f'unexpected {table} diff')
    return [len(seen), len(seen - removed)]


def verify(read):
    exposure = json.loads(EXPOSURE.read_bytes())
    q = exposure['quarantine']
    prior, held = q['prior_revision'], q['hf_revision']
    require((prior, held) == tuple(INVENTORIES), 'unrecognized quarantine revision pair')
    targets = {r['id']: r for r in exposure['records']}
    require(len(targets) == len(exposure['records']) and set(targets) == set(dict(HOLDS.values())),
            'unexpected quarantine identities')
    audit, expected = receipt(prior)
    require(q['audit'] == audit, 'incorrect audit path')
    history = json.loads(read(held, HISTORY))
    require([c['id'] for c in history[:2]] == [held, prior], 'unexpected HF revision history')
    before, after = (inventory(read(rev, LISTING), rev) for rev in (prior, held))
    check_files(before, after, targets, audit)
    data = read(held, audit)
    require(data == expected, 'audit receipt mismatch')
    check_blob(data, after[audit])
    counts = {}
    for table, path in TABLES.items():
        old, new = read(prior, path), read(held, path)
        check_blob(old, before[path])
        check_blob(new, after[path])
        counts[table] = check_rows(table, old, new, targets)
    require(counts == q['counts_before_after'], 'recorded catalogue counts differ')
    return {'verified_revision': held, 'prior_revision': prior, 'audit': audit,
            'file_counts': [len(before), len(after)], 'counts_before_after': counts}


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--cache', type=Path, help='Metadata cache, organized by immutable revision')
    parser.add_argument('--online', action='store_true', help='Allow public HF metadata GETs')
    args = parser.parse_args()
    if not args.cache and not args.online:
        parser.error('specify --cache for offline verification or --online to allow public reads')
    print(json.dumps(verify(reader(args.cache, args.online)), indent=2))
