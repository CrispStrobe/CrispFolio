"""Verify immutable Latin TEI receipts and every public payload before pinning."""
import argparse
import hashlib
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import re

from integrate_lta_expansion import make_pins, remote, verify_payload
from mirror_medieval_texts import snapshot
from mirror_medieval_priority import xml, NS

HERE = Path(__file__).parent


def scta_pins(revision, receipt, raw, audit):
    data = json.loads(raw)
    if (not re.fullmatch('[a-f0-9]{40}', revision) or receipt != 'audit/' + snapshot(raw)
            or data['registry'] != audit):
        raise ValueError('Wrong revision, receipt or registry')
    remaining = {p['id']: (e,p) for e in audit['editions'] for p in e['parts']}
    files = []
    for v in data['published']:
        key = v['reader_id']
        if key not in remaining:
            raise ValueError('Duplicate or unapproved SCTA selection')
        e,p = remaining.pop(key)
        if (v['source_url'] != e['url'] or v['quality'] != 'reading-text-tei'
                or v['language'] != 'la' or v['total_components'] != e['total']
                or any(v[k] != p[k] for k in ('path','sha256','bytes','licence','tier','components'))
                or sum(s['components'] for s in e['parts']) + len(e['held']) != e['total']):
            raise ValueError('SCTA coverage, licence or payload changed for ' + key)
        licence = 'LicenseRef-Public-Domain' if v['licence']=='public_domain' else v['licence']
        files.append(dict(id=key, language='la', author=e['author'], title=e['title'],
                          edition=p['edition'], licence=licence, url='https://scta.info/resource/'+e['id'],
                          **{k:v[k] for k in ('credit','notes','path','bytes','sha256')}))
    if remaining or not files:
        raise ValueError('Incomplete SCTA publication')
    return dict(revision=revision, receipt=receipt, files=files)


def credit_selection(row, data):
    if len(data) != row['bytes'] or hashlib.sha256(data).hexdigest() != row['sha256']:
        raise ValueError('SCTA payload mismatch: ' + row['id'])
    names = set()
    for stmt in xml(data).iter(NS+'titleStmt'):
        for target in (NS+'editor', NS+'respStmt/'+NS+'name'):
            for node in stmt.findall(target):
                name = ' '.join(''.join(node.itertext()).split())
                if name:
                    names.add(name)
    if names:
        row['credit'] += ' Contributors: ' + ', '.join(sorted(names)) + '.'


def integrate(name, revision, receipt):
    if not re.fullmatch('[a-f0-9]{40}', revision) or not re.fullmatch(
            r'audit/medieval_[a-f0-9]{64}\.json', receipt):
        raise ValueError('Supply a commit and immutable receipt path')
    prefix = f'medieval_{name}_doctrina_'
    audit = json.loads((HERE / (prefix+'audit.json')).read_text())
    with remote(revision, receipt) as response:
        raw = response.read()
    build = make_pins if name == 'lta' else scta_pins
    pins = build(revision, receipt, raw, audit)
    def verify(row):
        if name == 'lta':
            return verify_payload(revision, row)
        with remote(revision, row['path']) as response:
            credit_selection(row, response.read(row['bytes']+1))
        print('Verified', row['id'], row['bytes'], flush=True)

    with ThreadPoolExecutor(max_workers=5) as pool:
        list(pool.map(verify, pins['files']))
    (HERE / (prefix+'published.json')).write_text(json.dumps(pins, ensure_ascii=False, indent=2)+'\n')


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('name', choices=['lta','scta'])
    p.add_argument('revision')
    p.add_argument('receipt')
    args = p.parse_args()
    integrate(args.name, args.revision, args.receipt)
