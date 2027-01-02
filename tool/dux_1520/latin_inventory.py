"""Inventory prebuilt dataset packs, retaining only line-annotated Latin sources."""
import argparse
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
import gzip
import hashlib
import json
from pathlib import Path
import struct
import time

REPO = 'cstr/crispfolio-sources'
REVISION = '27e11985c6dd7381510782d708ed2dae0f9ffc4e'


def print_packs():
    register = json.loads((Path(__file__).resolve().parents[1] /
                           'dux_witnesses_published.json').read_bytes())
    return {entry['pack_path']: entry for entry in register['witnesses'] if entry['kind'] == 'print'}


def classify(stream):
    if stream.read(8) != b'FOLIO1\n\n':
        return 'not-text-pack'
    size, = struct.unpack('<I', stream.read(4))
    header = json.loads(stream.read(size))
    if header['info']['language'] != 'la':
        return 'other-language'
    offset, length = header['sections'].get('annotations', [0, 0])
    if not length:
        return 'no-annotations'
    stream.seek(((12 + size + 3) & ~3) + offset)
    annotations = stream.read(length)
    if b'"line"' not in annotations:
        return 'no-lines'
    if any(a['t'] == 'line' and a.get('d', {}).get('region') == 'MainZone'
           for a in json.loads(annotations)):
        return 'candidate'
    return 'no-main-lines'


def inspect(item):
    from huggingface_hub import hf_hub_download
    result = {'path': item.path}
    for attempt in range(3):
        try:
            src = Path(hf_hub_download(REPO, item.path, repo_type='dataset',
                                       revision=REVISION, token=False))
            with src.open('rb') as f:
                digest = hashlib.file_digest(f, 'sha256').hexdigest()
            if item.lfs and digest != item.lfs.sha256:
                raise ValueError('Pack checksum mismatch')
            with (gzip.open if item.path.endswith('.gz') else open)(src, 'rb') as f:
                status = classify(f)
            if status == 'candidate':
                dest = Path('candidates') / item.path
                dest.parent.mkdir(parents=True, exist_ok=True)
                dest.write_bytes(src.read_bytes())
            return dict(result, status=status, sha256=digest)
        except Exception as exc:
            if attempt == 2:
                return dict(result, status='failed', reason=type(exc).__name__)
            time.sleep(20 * (attempt + 1))


def main():
    from huggingface_hub import HfApi
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--scope', choices=('catalogue', 'dux-1520'), default='catalogue')
    args = parser.parse_args()
    expected = print_packs() if args.scope == 'dux-1520' else None
    files = [f for f in HfApi(token=False).list_repo_tree(REPO, path_in_repo='packs',
             recursive=True, revision=REVISION, repo_type='dataset')
             if f.path.endswith(('.folio', '.folio.gz')) and (expected is None or f.path in expected)]
    if not files or (expected is not None and {f.path for f in files} != expected.keys()):
        raise ValueError('Missing source packs in the pinned snapshot')
    print('Snapshot', REVISION, len(files), 'files', flush=True)
    records = []
    with ThreadPoolExecutor(max_workers=3) as pool:
        for record in pool.map(inspect, files):
            records.append(record)
            if len(records) % 100 == 0 or record['status'] in ('candidate', 'failed'):
                print(len(records), record['path'], record['status'], flush=True)
    counts = Counter(r['status'] for r in records)
    print('Inventory', counts)
    Path('inventory.json').write_text(json.dumps(dict(
        revision=REVISION, scope=args.scope, counts=counts, files=records)))
    if counts['failed']:
        raise RuntimeError('Incomplete inventory')


if __name__ == '__main__':
    main()
