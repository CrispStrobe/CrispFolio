#!/usr/bin/env python3
"""Pin the verified, independently sourced Clarke witness files after publication.

Usage: python tool/register_hafez_ocr.py <verified-HF-revision> [--cache DIR]
The registry is left untouched until all downloads and hashes have been checked.
"""
import argparse
import json
from pathlib import Path
import re
import subprocess
import sys
import tempfile
from publish_hafez_ocr import REGISTRY, AUDIT, REPO, check_bytes, fetch

ROOT = Path(__file__).resolve().parent.parent
WORKS = ROOT / 'tool/persian_translations_works.json'
COLLECTIONS = ROOT / 'packages/folio_import/lib/src/collections.dart'


def entries(registry, revision):
    if not re.fullmatch(r'[a-f0-9]{40}', revision):
        raise ValueError('Require immutable HF Git revision')
    return [dict(id=f'persian-en.hafez-divan-clarke-ocr-{r["volume"]}', file=r['path'],
        author='Hafez', title=f'The Dīvān (Clarke, raw OCR vol. {r["volume"]})', of='Divan',
        translators=['Henry Wilberforce Clarke'], source=f'The Dīvān, Calcutta 1891, vol. {r["volume"]}; uncorrected original-print OCR',
        form='raw-ocr', revision=revision, sha256=r['sha256'], credit=r['credit'], source_url=r['source'])
        for r in registry['records']]


def with_entries(original, new):
    existing = {w['id']: w for w in json.loads(original)['works']}
    additions = []
    for w in new:
        if w['id'] in existing:
            if existing[w['id']] != w:
                raise ValueError(f'Existing work differs: {w["id"]}')
        else:
            additions.append(w)
    if not additions:
        return original
    end = original.rfind(']')
    prefix = original[:end].rstrip()
    suffix = original[end:]
    result = prefix + ',\n    ' + ',\n    '.join(json.dumps(w, ensure_ascii=False) for w in additions) + '\n ' + suffix
    assert len(json.loads(result)['works']) == len(existing) + len(additions)
    return result


def register(revision, cache):
    # Check the immutable revision contains the exact publication audit and both original OCR bytes.
    base = f'https://huggingface.co/datasets/{REPO}/resolve/'
    registry = json.loads(REGISTRY.read_bytes())
    new = entries(registry, revision)
    if fetch(f'{base}{revision}/{AUDIT}') != REGISTRY.read_bytes():
        raise ValueError('Publication audit differs')
    for r in registry['records']:
        raw = fetch(f'{base}{revision}/{r["path"]}')
        check_bytes(r, raw)
        target = cache / 'crispfolio-sources' / r['path']
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(raw)
    original = WORKS.read_text()
    updated = with_entries(original, new)
    current_pin = re.search(r"const _persianCommit = '([a-f0-9]{40})';", COLLECTIONS.read_text())[1]
    for w in json.loads(updated)['works']:
        if w.get('form') == 'raw-ocr':
            continue
        target = cache / 'crispfolio-sources' / w['file']
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(fetch(f'{base}{current_pin}/{w["file"]}'))
    WORKS.write_text(updated)
    try:
        subprocess.run([sys.executable, str(ROOT / 'tool/generate_works.py'), str(cache), 'persian-translations'], cwd=ROOT, check=True)
    except BaseException:
        WORKS.write_text(original)
        raise
    print(f'Published OCR variants verified and registered at {revision}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('revision')
    parser.add_argument('--cache', type=Path)
    args = parser.parse_args()
    if args.cache:
        register(args.revision, args.cache)
    else:
        with tempfile.TemporaryDirectory() as folder:
            register(args.revision, Path(folder))
