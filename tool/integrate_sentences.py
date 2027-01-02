"""Pin SCTA files after verifying the receipt, selected bytes and each TEI header."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
import re

from integrate_doctrina import credit_selection
from integrate_lta_expansion import remote
from mirror_medieval_followup import scta_sections
from mirror_medieval_texts import snapshot
from mirror_sentences import REGISTRY, NCSA

OUTPUT = REGISTRY.with_name('medieval_scta_sentences_published.json')


def pins(revision, receipt, raw, audit):
    data = json.loads(raw)
    if (not re.fullmatch('[a-f0-9]{40}', revision) or receipt != 'audit/'+snapshot(raw)
            or data['registry'] != audit):
        raise ValueError('Wrong revision or receipt')
    pending = {'scta.'+e['id'].lower():e for e in audit['editions']}
    files = []
    for v in data['published']:
        key = v['reader_id']
        e = pending.pop(key, None)
        if not e or e['id'] in audit['holds']:
            raise ValueError('Unapproved or duplicate selection')
        count = e['coverage'][NCSA]
        total = count + len(e['held'])
        prefix = 'selection_' if e['held'] else ''
        expected = f"authors/{e['author_id']}/works/scta-{e['id'].lower()}/scta-reading/la-tei.xml"
        if (v['path'] != expected or v['source_url'] != e['url'] or v['language'] != 'la'
                or v['quality'] != 'reading-text-tei' or v['tier'] != 'B'
                or v['licence'] != 'CC-BY-NC-SA-4.0' or v['components'] != count
                or v['total_components'] != total or count <= 0
                or any(v[k] != e[prefix+k] for k in ('bytes','sha256'))):
            raise ValueError('SCTA payload or licence mismatch '+key)
        title = e['title'] + (' (eligible components)' if e['held'] else '')
        files.append(dict(id=key, language='la', author=e['author'], title=title,
                          edition=f'SCTA reading text ({count}/{total} components)',
                          url='https://scta.info/resource/'+e['id'], components=count,
                          **{k:v[k] for k in ('credit','notes','path','sha256','bytes','licence')}))
    if pending or not files:
        raise ValueError('Incomplete publication')
    return dict(revision=revision, receipt=receipt, files=files)


def verify(row, data):
    credit_selection(row, data)
    groups, held = scta_sections(data)
    if held or set(groups) != {NCSA} or len(groups[NCSA]) != row['components']:
        raise ValueError('Restricted component or wrong coverage '+row['id'])


def integrate(revision, receipt):
    if not re.fullmatch('[a-f0-9]{40}', revision) or not re.fullmatch(
            r'audit/medieval_[a-f0-9]{64}\.json', receipt):
        raise ValueError('Expected immutable revision and receipt')
    with remote(revision, receipt) as response:
        batch = pins(revision, receipt, response.read(), json.loads(REGISTRY.read_text()))

    def check(row):
        with remote(revision, row['path']) as response:
            verify(row, response.read(row['bytes']+1))
        print('Verified', row['id'], flush=True)

    with ThreadPoolExecutor(max_workers=4) as pool:
        list(pool.map(check, batch['files']))
    OUTPUT.write_text(json.dumps(batch, indent=2, ensure_ascii=False)+'\n')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('revision')
    parser.add_argument('receipt')
    args = parser.parse_args()
    integrate(args.revision,args.receipt)
