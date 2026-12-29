"""Verify exact SCTA publication receipt, catalogue, manifest and payloads."""
import argparse
import hashlib
import io
import xml.etree.ElementTree as ET
import json
import re

from audit_scta_remaining import grant
from integrate_lta_expansion import remote
from mirror_doctrina import GRANTS
from mirror_medieval_priority import NS
from mirror_medieval_texts import snapshot
from mirror_scta_remaining import REGISTRY

OUTPUT = REGISTRY.with_name('medieval_scta_remaining_published.json')


def pins(revision, receipt, raw, audit):
    data = json.loads(raw)
    if (not re.fullmatch('[a-f0-9]{40}', revision) or receipt != 'audit/'+snapshot(raw)
            or data['registry'] != audit):
        raise ValueError('Wrong revision or receipt')
    expected = {}
    for e in audit['editions']:
        parts = e.get('parts', [])
        if 'error' not in e and sum(p['components'] for p in parts)+len(e['held']) != e['total']:
            raise ValueError('Incomplete component accounting '+e['id'])
        for p in parts:
            if p['id'] in expected:
                raise ValueError('Duplicate audited reader ID')
            expected[p['id']] = (e,p)
    files = []
    for v in data['published']:
        key = v['reader_id']
        if key not in expected:
            raise ValueError('Unexpected or duplicate SCTA selection')
        e,p = expected.pop(key)
        if (v['source_url'] != e['url'] or v['quality'] != 'reading-text-tei'
                or v['format'] != 'xml' or v.get('total_components', v['components'] if key in audit.get('reuse_ids', []) else None) != e['total']
                or any(v[k] != p[k] for k in ('path','sha256','bytes','licence','tier','language','components'))):
            raise ValueError('SCTA metadata changed '+key)
        files.append(dict(id=key, language=v['language'], author=e['author'], title=e['title'],
                          edition=p['edition'], url='https://scta.info/resource/'+e['id'],
                          components=v['components'], tier=v['tier'],
                          licence='LicenseRef-Public-Domain' if v['licence']=='public_domain' else v['licence'],
                          **{k:v[k] for k in ('credit','notes','path','sha256','bytes')}))
    if expected or not files:
        raise ValueError('Incomplete SCTA publication')
    return dict(revision=revision, receipt=receipt, files=files)


def verify(row, data):
    if len(data) != row['bytes'] or hashlib.sha256(data).hexdigest() != row['sha256']:
        raise ValueError('SCTA payload mismatch: ' + row['id'])
    if re.search(rb'<!\s*(?:DOCTYPE|ENTITY)\b', data, re.I):
        raise ValueError('Unsafe XML declaration')
    raw_licence = 'public_domain' if row['licence']=='LicenseRef-Public-Domain' else row['licence']
    permitted = next(k for k,(licence,tier,_) in GRANTS.items()
                     if (licence,tier)==(raw_licence,row['tier']))
    # Bound memory by one component, even for the 842-document Suárez corpus.
    names = set()
    depth = count = 0
    for event, node in ET.iterparse(io.BytesIO(data), events=('start', 'end')):
        if event == 'start':
            depth += 1
            if depth == 1 and node.tag != NS+'teiCorpus':
                raise ValueError('Expected SCTA corpus ' + row['id'])
            continue
        if node.tag == NS+'titleStmt':
            for target in (NS+'editor', NS+'respStmt/'+NS+'name'):
                for editor in node.findall(target):
                    name = ' '.join(''.join(editor.itertext()).split())
                    if name:
                        names.add(name)
        if depth == 2:
            if node.tag != NS+'TEI' or grant(node) != permitted:
                raise ValueError('Restricted component ' + row['id'])
            count += 1
            node.clear()
        depth -= 1
    if not count or count != row['components']:
        raise ValueError('Wrong coverage ' + row['id'])
    if names:
        row['credit'] += ' Contributors: ' + ', '.join(sorted(names)) + '.'


def check_index(revision, receipt):
    expected = {v['path']:v for v in receipt['published']}
    for path in ('catalog/variants.jsonl','manifest.jsonl'):
        found = set()
        with remote(revision,path) as stream:
            for line in stream:
                item = json.loads(line)
                if path == 'manifest.jsonl':
                    item = item.get('variant', {})
                key = item.get('path')
                if key not in expected:
                    continue
                if key in found or any(item.get(k)!=expected[key].get(k) for k in
                                       ('sha256','bytes','licence','tier','reader_id','components','language')):
                    raise ValueError('Wrong metadata in '+path+': '+key)
                found.add(key)
        if found != set(expected):
            raise ValueError('Missing SCTA paths in '+path)
        print('Verified',path,len(found),flush=True)


def integrate(revision, receipt):
    if not re.fullmatch('[a-f0-9]{40}', revision) or not re.fullmatch(r'audit/medieval_[a-f0-9]{64}\.json', receipt):
        raise ValueError('Expected immutable revision and receipt')
    with remote(revision,receipt) as response:
        raw = response.read()
    batch = pins(revision,receipt,raw,json.loads(REGISTRY.read_text()))
    check_index(revision,json.loads(raw))
    # Sequential parsing bounds memory for large scholastic corpora.
    for row in batch['files']:
        with remote(revision,row['path']) as response:
            verify(row,response.read(row['bytes']+1))
        print('Verified',row['id'],flush=True)
    OUTPUT.write_text(json.dumps(batch,indent=2,ensure_ascii=False)+'\n')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('revision')
    parser.add_argument('receipt')
    args = parser.parse_args()
    integrate(args.revision,args.receipt)
