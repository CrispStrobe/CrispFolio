"""Pin one reviewed Latin batch after checking its receipt and each public HF file."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import re

from integrate_lta_expansion import make_pins, remote, verify_payload
from mirror_medieval_texts import snapshot

HERE = Path(__file__).parent


def scta_pins(revision, receipt, raw, audit):
    data = json.loads(raw)
    if (not re.fullmatch('[a-f0-9]{40}', revision) or receipt != 'audit/' + snapshot(raw)
            or data['registry'] != audit):
        raise ValueError('Wrong revision, receipt or registry')
    remaining = {e['id'].lower(): e for e in audit['editions']}
    files = []
    for v in data['published']:
        key = v['reader_id'].removeprefix('scta.')
        e = remaining.pop(key, None)
        if not e or e['id'] in audit['holds'] or e['held']:
            raise ValueError('Duplicate or unapproved SCTA work')
        path = f"authors/{e['author_id']}/works/scta-{key}/scta-reading/la-tei.xml"
        if (v['reader_id'] != 'scta.' + key or v['path'] != path or v['source_url'] != e['url']
                or v['quality'] != 'reading-text-tei' or v['language'] != 'la'
                or v['tier'] != 'B' or v['licence'] != 'CC-BY-NC-SA-4.0'
                or v['components'] != v['total_components'] or v['components'] <= 0
                or e['coverage'] != {'https://creativecommons.org/licenses/by-nc-sa/4.0': v['components']}
                or v['bytes'] != e['bytes'] or v['sha256'] != e['sha256']):
            raise ValueError('SCTA coverage, licence or payload changed for ' + key)
        n = v['components']
        files.append(dict(id=v['reader_id'], language='la', author=e['author'], title=e['title'],
                          edition=f'SCTA reading text ({n}/{n} components)',
                          url='https://scta.info/resource/' + e['id'],
                          **{k: v[k] for k in ('licence', 'credit', 'notes', 'path', 'bytes', 'sha256')}))
    if remaining or not files:
        raise ValueError('Incomplete SCTA publication')
    return dict(revision=revision, receipt=receipt, files=files)


def integrate(name, revision, receipt):
    if not re.fullmatch('[a-f0-9]{40}', revision) or not re.fullmatch(
            r'audit/medieval_[a-f0-9]{64}\.json', receipt):
        raise ValueError('Supply a commit and immutable receipt path')
    audit = json.loads((HERE / f'medieval_{name}_monastic_audit.json').read_text())
    with remote(revision, receipt) as response:
        raw = response.read()
    build = make_pins if name == 'lta' else scta_pins
    pins = build(revision, receipt, raw, audit)
    with ThreadPoolExecutor(max_workers=3) as pool:
        list(pool.map(lambda row: verify_payload(revision, row), pins['files']))
    if name == 'scta':
        output = HERE / 'medieval_witness_published.json'
        batches = json.loads(output.read_text())
        if pins in batches:
            return
        ids = {w['id'] for batch in batches for w in batch['files']}
        if any(w['id'] in ids for w in pins['files']):
            raise ValueError('Conflicting SCTA reader IDs')
        pins = batches + [pins]
    else:
        output = HERE / 'medieval_lta_monastic_published.json'
    output.write_text(json.dumps(pins, ensure_ascii=False, indent=2) + '\n')


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('name', choices=['lta', 'scta'])
    p.add_argument('revision')
    p.add_argument('receipt')
    args = p.parse_args()
    integrate(args.name, args.revision, args.receipt)
