#!/usr/bin/env python3
"""Independent immutable HF readback verifier and fail-closed Reformed library reader index.

Supports multiple immutable release manifests (Wave 1: tool/reformed_library_release.json,
Wave 2: tool/reformed_library_wave2_release.json, etc.). No release pin in
tool/reformed_library_revision.json means that release emits zero work offers.
Only verify_remote() creates or updates tool/reformed_library_revision.json after
verifying every TEI payload, catalog record, manifest entry, and audit receipt at the
committed HF revision.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent
sys.path.insert(0, str(ROOT))

from licence_tiers import tier
from reformed_library import PIN, REGISTRY, catalog_record, sha256_bytes

HF_BASE = 'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
REV = re.compile(r'[a-f0-9]{40}\Z')
SHA = re.compile(r'[a-f0-9]{64}\Z')

RELEASE_FILES = (
    'reformed_library_release.json',
    'reformed_library_wave2_release.json',
    'reformed_library_wave3_release.json',
    'reformed_library_wave4_release.json',
)

KIND_GROUP = {
    'rbo-pdf': 'Reformed Books Online exclusives',
    'eebo-tcp': 'Early Modern Reformed & Puritan (EEBO-TCP)',
    'evans-tcp': 'Colonial American & 18th-Century Reformed (Evans-TCP)',
    'ecco-tcp': '18th-Century Reformed & Dissenting (ECCO-TCP)',
    'biblia-americana': 'Cotton Mather · Biblia Americana',
}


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
        raise ValueError('unsupported Reformed library publication pin')
    out: dict[str, str] = {}
    for entry in obj['releases']:
        h = entry['registry_sha256']
        rev = entry['hf_revision']
        if not SHA.fullmatch(h) or not REV.fullmatch(rev) or h in out:
            raise ValueError('invalid or duplicate Reformed library publication pin')
        out[h] = rev
    return out


def verify(raw_registry: bytes, read) -> int:
    reg = json.loads(raw_registry)
    h = sha256_bytes(raw_registry)
    audit_prefix = reg.get('audit_prefix') or 'reformed-library'
    if not re.fullmatch(r'[a-z0-9-]+', audit_prefix):
        raise ValueError('invalid audit_prefix')
    if read(f'audit/{audit_prefix}-{h}.json') != raw_registry:
        raise ValueError('Reformed library release audit differs')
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
            raise ValueError('duplicate Reformed library witness: ' + ident)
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
            raise ValueError('Reformed library catalogue/manifest mismatch: ' + ident)
        data = read(v['path'])
        if len(data) != v['bytes'] or sha256_bytes(data) != v['sha256']:
            raise ValueError('Reformed library raw TEI mismatch: ' + ident)
    return len(seen)


def clean_cells(cells: list) -> list[str]:
    return [re.sub(r'[\s\x00-\x1f\x7f-\x9f\u202a-\u202e]+', ' ', str(c)).strip() for c in cells]


def rows(collection: str, root: Path = ROOT):
    if collection not in ('reformed-library-a', 'reformed-library-b'):
        raise ValueError('unknown collection: ' + collection)
    p = pins(root)
    rels = releases(root)
    known = {h for _, _, h in rels}
    if set(p) - known:
        raise ValueError('Reformed library pin has no matching reviewed registry')
    seen_ids: set[str] = set()
    for _, raw, h in rels:
        rev = p.get(h)
        if rev is None:
            continue
        reg = json.loads(raw)
        for row in reg['works']:
            rec = catalog_record(row)
            v = rec['variants']
            s = rec['sources']
            if s['collection'] != collection:
                continue
            if collection == 'reformed-library-a' and tier(v['licence']) != 'A':
                raise ValueError('non-Tier A work in Tier A collection: ' + row['slug'])
            if collection == 'reformed-library-b' and tier(v['licence']) != 'B':
                raise ValueError('non-Tier B work in Tier B collection: ' + row['slug'])
            work_id = f"{collection}.{row['slug']}"
            if work_id in seen_ids:
                raise ValueError('duplicate Reformed library work id across releases: ' + work_id)
            seen_ids.add(work_id)
            cells = [
                work_id,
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
                KIND_GROUP.get(row['source_kind'], 'Reformed library'),
                f"{s['notes']} {v['sections']} sections, {v['words']:,} words.",
                row['source_page'],
            ]
            yield clean_cells(cells)


def verify_remote(registry: Path, rev: str, root: Path = ROOT) -> None:
    if not REV.fullmatch(rev):
        raise ValueError('an immutable 40-hex HF commit revision is required')
    raw = registry.read_bytes()
    h = sha256_bytes(raw)
    known = {rh for _, _, rh in releases(root)}
    if h not in known:
        raise ValueError('unknown reviewed Reformed library release: ' + str(registry))

    def read_at(path: str) -> bytes:
        url = f'{HF_BASE}{rev}/{path}'
        req = urllib.request.Request(url, headers={'User-Agent': 'CrispFolio independent Reformed verifier/1.0'})
        with urllib.request.urlopen(req, timeout=120) as resp:
            return resp.read()

    count = verify(raw, read_at)
    existing = pins(root)
    if h in existing and existing[h] != rev:
        raise ValueError('refusing to alter existing immutable pin')
    existing[h] = rev
    pin = root / PIN.name
    tmp = pin.with_suffix('.tmp')
    tmp.write_text(
        json.dumps(
            {'schema': 1, 'releases': [{'registry_sha256': k, 'hf_revision': v} for k, v in sorted(existing.items())]},
            indent=2,
        ) + '\n',
        encoding='utf-8',
    )
    tmp.replace(pin)
    print(f'Independently verified {count} Reformed library witnesses at {rev}')


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--registry', type=Path, default=REGISTRY)
    ap.add_argument('--revision', required=True)
    args = ap.parse_args()
    verify_remote(args.registry, args.revision)
