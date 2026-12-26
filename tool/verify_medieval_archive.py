"""Check an immutable public HF snapshot without a token or bulk image downloads."""
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
from pathlib import Path
import re
from urllib.request import urlopen

from medieval_acquire import REGISTRY, validate_registry
from mirror_medieval_texts import REPO, REGISTRY as SOURCES

INDEX = Path(__file__).with_name('medieval_hf_inventory.json')
PINS = Path(__file__).with_name('medieval_scan_pins.json')


def checked_batch(witness, digest, data):
    if hashlib.sha256(data).hexdigest() != digest:
        raise ValueError('audit digest mismatch')
    batch = json.loads(data)
    for field in ('id', 'provider', 'manifest', 'manifest_sha256', 'image_rights',
                  'canvases', 'credit', 'status'):
        if batch['witness'][field] != witness[field]:
            raise ValueError('changed witness ' + field)
    rows = batch['images']
    if not 1 <= len(rows) <= 50:
        raise ValueError('invalid batch length')
    for row in rows:
        number = row['index']
        expected = f"digitizations/mdz/{witness['id']}/{number:05d}.jpg"
        if (row['path'] != expected or row['credit'] != witness['credit']
                or row['rights_uri'] != witness['image_rights']
                or row['rights_evidence'] != witness['manifest']
                or not 1 <= number <= witness['canvases']):
            raise ValueError('wrong scan provenance ' + expected)
    return rows


def match_inventory(rows, files, pins):
    expected = {r['path']: r for r in rows}
    if (len(rows) != len(expected) or len(files) != len(rows)
            or set(expected) != {f['path'] for f in files}):
        raise ValueError('missing, extra or duplicated image')
    for f in files:
        row = expected[f['path']]
        if (not re.fullmatch('[a-f0-9]{64}', row['sha256'])
                or f['size'] != row['bytes'] or f['size'] <= 0
                or f['lfs']['oid'] != row['sha256'] or f['lfs']['size'] != f['size']):
            raise ValueError('size or SHA-256 mismatch ' + f['path'])
    by_name = {Path(r['path']).name: r['sha256'] for r in rows}
    for name, digest in pins.items():
        if by_name.get(name) != digest:
            raise ValueError('local scan pin mismatch ' + name)
    return sum(f['size'] for f in files)


def fetch(url):
    with urlopen(url, timeout=60) as response:
        return response.read(2_000_000)


def verify(index, read=fetch):
    # Only public receipt JSON and folder listings. Preserve the deterministic
    # order of validation even when the network returns groups out of order.
    with ThreadPoolExecutor(max_workers=4) as pool:
        return verify_groups(index, read, pool)


def verify_groups(index, read, pool):
    rev = index['revision']
    if not re.fullmatch('[a-f0-9]{40}', rev):
        raise ValueError('expected an immutable dataset revision')
    doc = json.loads(REGISTRY.read_bytes())
    validate_registry(doc)
    witnesses = {w['id']: w for w in doc['witnesses']}
    pins = json.loads(PINS.read_bytes())
    if set(pins) != set(index['audits']):
        raise ValueError('not all pinned codices have audits')
    groups = {}
    for key, digests in index['audits'].items():
        w = witnesses[key]
        if w['status'] != 'cleared' or w['provider'] != 'mdz':
            raise ValueError('uncleared codex')
        rows = []
        urls = []
        for digest in digests:
            if not re.fullmatch('[a-f0-9]{64}', digest):
                raise ValueError('invalid audit name')
            url = f'https://huggingface.co/datasets/{REPO}/resolve/{rev}/audit/medieval_{digest}.json'
            urls.append(url)
        for digest, data in zip(digests, pool.map(read, urls), strict=True):
            rows.extend(checked_batch(w, digest, data))
        if len(rows) != w['canvases']:
            raise ValueError('incomplete codex ' + key)
        groups['digitizations/mdz/' + key] = rows
    belgian = SOURCES.with_name('medieval_belgian_fragments.json').read_bytes()
    receipt = 'medieval_' + hashlib.sha256(belgian).hexdigest() + '.json'
    if read(f'https://huggingface.co/datasets/{REPO}/resolve/{rev}/audit/{receipt}') != belgian:
        raise ValueError('Belgian fragment audit mismatch')
    for row in json.loads(SOURCES.read_bytes())['images'] + json.loads(belgian)['images']:
        witness, = [w for w in witnesses.values() if w['manifest'] == row['rights_evidence']]
        if (witness['status'] != 'cleared' or witness['credit'] != row['credit']
                or witness['image_rights'] != row['rights_uri']
                or witness['manifest_sha256'] != row['manifest_sha256']):
            raise ValueError('fragment provenance mismatch')
        groups.setdefault(row['path'].rsplit('/', 1)[0], []).append(row)
    for w in witnesses.values():
        if 'archive_canvases' in w:
            folder = 'digitizations/fragmentarium/' + w['id']
            if [r['canvas'] for r in groups[folder]] != w['archive_canvases']:
                raise ValueError('wrong archive canvas order')
    count = size = 0
    def listing(folder):
        # All current folders fit one Hub tree response. Fail closed on truncation.
        url = f'https://huggingface.co/api/datasets/{REPO}/tree/{rev}/{folder}'
        return json.loads(read(url))

    for (folder, rows), files in zip(groups.items(), pool.map(listing, groups), strict=True):
        size += match_inventory(rows, files, pins.get(folder.split('/')[-1], {}))
        count += len(rows)
    return count, size


if __name__ == '__main__':
    print('Archived JPEGs and total bytes:', verify(json.loads(INDEX.read_bytes())))
