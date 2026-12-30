#!/usr/bin/env python3
"""Independent immutable HF readback verifier and fail-closed Early Modern Philosophy (TCP) index."""
from __future__ import annotations

import argparse
import json
import re
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))

from early_modern_tcp import PIN, REGISTRY
from licence_tiers import tier
from reformed_library import catalog_record, sha256_bytes

HF_BASE = 'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
REV = re.compile(r'[a-f0-9]{40}\Z')
SHA = re.compile(r'[a-f0-9]{64}\Z')

RELEASE_FILES = (
    'early_modern_tcp_release.json',
    'early_modern_tcp_wave2_release.json',
    'early_modern_tcp_wave3_release.json',
)


def releases(root: Path = ROOT) -> list[tuple[Path, bytes, str]]:
    out: list[tuple[Path, bytes, str]] = []
    for name in RELEASE_FILES:
        path = root / name
        if path.is_file():
            raw = path.read_bytes()
            out.append((path, raw, sha256_bytes(raw)))
    return out


def pins(root: Path = ROOT) -> dict[str, str]:
    file = root / PIN.name
    if not file.exists():
        return {}
    obj = json.loads(file.read_bytes())
    if obj.get('schema') != 1:
        raise ValueError('unsupported Early Modern TCP publication pin')
    out: dict[str, str] = {}
    for entry in obj['releases']:
        h = entry['registry_sha256']
        rev = entry['hf_revision']
        if not SHA.fullmatch(h) or not REV.fullmatch(rev) or h in out:
            raise ValueError('invalid or duplicate Early Modern TCP publication pin')
        out[h] = rev
    return out


def verify(raw_registry: bytes, read) -> int:
    reg = json.loads(raw_registry)
    h = sha256_bytes(raw_registry)
    audit_prefix = reg.get('audit_prefix') or 'early-modern-tcp'
    if read(f'audit/{audit_prefix}-{h}.json') != raw_registry:
        raise ValueError('Early Modern TCP release audit differs')
    indexes = {}
    for table in ('authors', 'works', 'sources', 'variants', 'manifest'):
        path = 'manifest.jsonl' if table == 'manifest' else f'catalog/{table}.jsonl'
        values = [json.loads(line) for line in read(path).splitlines() if line.strip()]
        idx = {r['id']: r for r in values}
        if len(idx) != len(values):
            raise ValueError(f'duplicate catalog identity in {table}')
        indexes[table] = idx
    seen = set()
    for row in reg['works']:
        rec = catalog_record(row)
        v = rec['variants']
        ident = v['id']
        if ident in seen:
            raise ValueError('duplicate Early Modern TCP witness: ' + ident)
        seen.add(ident)
        author = indexes['authors'].get(rec['authors']['id'])
        work = indexes['works'].get(rec['works']['id'])
        if author is None or work is None or work.get('author') != rec['authors']['id']:
            raise ValueError('catalog parent missing: ' + ident)
        s = rec['sources']
        expected = {
            'id': ident,
            'author': author,
            'work': work,
            'source': s,
            'variant': {k: x for k, x in v.items() if k not in ('author', 'work', 'source')},
        }
        if indexes['sources'].get(s['id']) != s or indexes['variants'].get(ident) != v or indexes['manifest'].get(ident) != expected:
            raise ValueError('Early Modern TCP catalogue/manifest mismatch: ' + ident)
        data = read(v['path'])
        if len(data) != v['bytes'] or sha256_bytes(data) != v['sha256']:
            raise ValueError('Early Modern TCP raw TEI mismatch: ' + ident)
    return len(seen)


def clean_cells(cells: list) -> list[str]:
    return [re.sub(r'[\s\x00-\x1f\x7f-\x9f\u202a-\u202e]+', ' ', str(c)).strip() for c in cells]


def rows(collection: str = 'early-modern-tcp', root: Path = ROOT) -> list[list[str]]:
    if collection not in ('early-modern-tcp', 'creeds-and-councils'):
        raise ValueError('unknown collection: ' + collection)
    pinned = pins(root)
    if not pinned:
        return []
    out: list[list[str]] = []
    seen: set[str] = set()
    for _, raw, digest in releases(root):
        rev = pinned.get(digest)
        if not rev:
            continue
        reg = json.loads(raw)
        for row in reg['works']:
            row_col = row.get('collection', 'early-modern-tcp')
            if row_col != collection:
                continue
            if tier(row['licence']) != 'A':
                raise ValueError(f'{collection} must be strictly Tier A: ' + row['slug'])
            if collection == 'early-modern-tcp' and row['licence'] != 'CC0-1.0':
                raise ValueError('early-modern-tcp must be strictly CC0-1.0: ' + row['slug'])
            rec = catalog_record(row)
            v = rec['variants']
            s = rec['sources']
            wid = f"{collection}.{row['slug']}"
            if wid in seen:
                raise ValueError(f'duplicate {collection} work id: ' + wid)
            seen.add(wid)
            out.append(clean_cells([
                wid,
                v['language'],
                max(1, round(v['bytes'] / 1000)),
                row['author'],
                row['title'],
                row['edition'],
                '|'.join((v['path'], rev, v['sha256'])),
                v['licence'],
                v['credit'],
                'plain',
                '',
                '',
                row.get('group', 'Early Modern Philosophy'),
                f"{s['notes']} {v['sections']} sections, {v['words']:,} words.",
                row['source_page'],
            ]))
    return out


def verify_remote(registry_path: Path, revision: str, pin_path: Path) -> int:
    if not REV.fullmatch(revision):
        raise ValueError('expected full 40-char HF commit SHA')
    raw = registry_path.read_bytes()
    h = sha256_bytes(raw)
    opener = urllib.request.build_opener()
    opener.addheaders = [('User-Agent', 'CrispFolio/1.0 (https://github.com/CrispStrobe/CrispFolio)')]

    def read(path: str) -> bytes:
        with opener.open(HF_BASE + revision + '/' + path, timeout=120) as resp:
            return resp.read()

    count = verify(raw, read)
    existing: list[dict] = []
    if pin_path.exists():
        doc = json.loads(pin_path.read_bytes())
        existing = [e for e in doc.get('releases', []) if e.get('registry_sha256') != h]
    existing.append({'registry_sha256': h, 'hf_revision': revision})
    pin_path.write_text(json.dumps({'schema': 1, 'releases': existing}, indent=2) + '\n', encoding='utf-8')
    return count


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--registry', type=Path, default=REGISTRY)
    ap.add_argument('--revision', required=True)
    ap.add_argument('--pin', type=Path, default=PIN)
    args = ap.parse_args()
    count = verify_remote(args.registry, args.revision, args.pin)
    print(f'Independently verified {count} Early Modern TCP witnesses at {args.revision}')
    return 0


if __name__ == '__main__':
    raise SystemExit(main())
