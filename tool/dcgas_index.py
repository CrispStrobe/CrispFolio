"""Generate reader entries for the verified, immutable DCGAS Tier B release."""
import hashlib
import json
from pathlib import Path
import re
import sys

from mirror_dcgas_arabic import record, metadata
from arabic_coverage import entry, measure, encode

ROOT = Path(__file__).resolve().parent.parent
REVISION = '7780b56659e0eac7a17d02d2bcab84089e188b96'
AUDIT_SHA256 = 'fb03ccd3470301df500c3b0a358e2e9249497dbc8bdd63ab2154dd4c8eac8b5f'
AUDIT = f'audit/dcgas-arabic-{AUDIT_SHA256}.json'
LICENCE = 'CC-BY-SA-4.0'


def records(root=ROOT):
    raw = (root / 'tool/dcgas_arabic_works.json').read_bytes()
    if hashlib.sha256(raw).hexdigest() != AUDIT_SHA256:
        raise ValueError('DCGAS registry no longer matches verified HF audit')
    registry = json.loads(raw)
    if registry['licence'] != LICENCE or registry['tier'] != 'B':
        raise ValueError('invalid DCGAS rights')
    seen = set()
    for spec in registry['works']:
        rec = record(spec)
        a, w, s, v = (rec[k] for k in ('authors', 'works', 'sources', 'variants'))
        ident = 'dcgas.' + s['source']
        if (ident in seen or s['tier'] != 'B' or v['tier'] != 'B'
                or v['licence'] != LICENCE or s['licence'] != LICENCE
                or v['format'] != 'xml' or v['language'] != 'ar'
                or not re.fullmatch(r'[0-9a-f]{64}', v['sha256'])
                or not re.fullmatch(r'authors/[a-z0-9-]+/works/[a-z0-9-]+/dcgas-2025-[a-z0-9-]+/ar-tei\.xml', v['path'])):
            raise ValueError('invalid or duplicate DCGAS entry ' + ident)
        seen.add(ident)
        yield ident, a, w, s, v
    if len(seen) != 15:
        raise ValueError('incomplete DCGAS release')


def rows(root=ROOT):
    for ident, a, w, s, v in records(root):
        coverage = v['coverage']
        description = (f"{s['notes']} Supplied marks: {coverage['marked_words']}/"
                       f"{coverage['arabic_words']} estimated Arabic words.")
        cells = [ident, 'ar', max(1, round(v['bytes']/1000)), a['name'], s['title'],
                 'DCGAS scholarly TEI (2025) · ' + w['title'],
                 '|'.join([v['path'], v['sha256'], REVISION]), LICENCE, v['credit'],
                 'plain', '', '', 'Graeco-Arabic editions', description, v['source_url']]
        cells = [re.sub(r'[\s\x00-\x1f\x7f-\x9f\u202a-\u202e]+', ' ', str(c)).strip() for c in cells]
        if "'''" in '\t'.join(cells):
            raise ValueError('unsafe Dart row')
        yield cells
    from alcorpus_supplement_index import rows as supplement_rows
    yield from supplement_rows()
    from dcgas_full_reader import rows as full_rows
    yield from full_rows(root)


def verified_coverage(snapshot, root=ROOT):
    raw = (snapshot / AUDIT).read_bytes()
    if hashlib.sha256(raw).hexdigest() != AUDIT_SHA256:
        raise ValueError('DCGAS HF audit digest mismatch')
    catalogue = {r['id']: r for r in map(json.loads, (snapshot/'catalog/variants.jsonl').read_text().splitlines())}
    manifest = {r['id']: r for r in map(json.loads, (snapshot/'manifest.jsonl').read_text().splitlines())}
    specs = json.loads(raw)['works']
    for spec, (ident, a, w, s, v) in zip(specs, records(root), strict=True):
        if catalogue.get(v['id']) != v or manifest.get(v['id'], {}).get('source') != s:
            raise ValueError('DCGAS catalogue mismatch ' + ident)
        data = (snapshot / v['path']).read_bytes()
        if len(data) != v['bytes']:
            raise ValueError('DCGAS byte length mismatch ' + ident)
        if metadata(spec['metadata']['name'], data) != spec['metadata']:
            raise ValueError('DCGAS source metadata mismatch ' + ident)
        # The reader uses NFC and a slightly different Arabic alphabet than
        # the publication estimate. Preserve both metrics, not invented parity.
        counts = measure(data, 'xml', v['sha256'])
        yield entry(ident, v, counts)


def update_coverage(snapshot, root=ROOT):
    index = root / 'tool/arabic_coverage.jsonl'
    items = {x['reader']: x for x in map(json.loads, index.read_text().splitlines())}
    fresh = list(verified_coverage(snapshot, root))
    for row in fresh:
        items[row['reader']] = row
    index.write_bytes(encode(items))
    return len(fresh)


if __name__ == '__main__':
    if len(sys.argv) != 2:
        raise SystemExit('usage: dcgas_index.py VERIFIED_HF_SNAPSHOT_DIRECTORY')
    print('Updated coverage for', update_coverage(Path(sys.argv[1])), 'DCGAS editions')
