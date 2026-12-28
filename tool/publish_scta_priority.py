#!/usr/bin/env python3
"""Publish precisely reviewed SCTA reading texts and immutable TEI excerpts.

No download-disabled API calls: separately distributed TEI comes from explicitly
licensed, commit-pinned source files. A corpus licence is not an override for a
conflicting component grant. No folio images are fetched.
"""
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import re
import time
import urllib.request
import urllib.error

from mirror_medieval_followup import scta, scta_sections, BYSA, NCSA, SCTA_POLICY, NS, ET
from mirror_medieval_priority import publish, sha, xml, checked_tei, materialize
from mirror_medieval_texts import REPO, snapshot
import hammer_correspondence as hammer

REGISTRY = Path(__file__).with_name('scta_priority_audit.json')
PINS = Path(__file__).with_name('medieval_witness_published.json')
HAMMER_PINS = Path(__file__).with_name('hammer_expansion_published.json')
SOURCE_RELEASE = '370b483a8b3824bf7b934e87dacffa3dff50b2a0'


def read(url):
    for attempt in range(3):
        try:
            with urllib.request.urlopen(url, timeout=180) as r:
                return r.read()
        except (urllib.error.URLError, TimeoutError) as e:
            if attempt==2 or isinstance(e,urllib.error.HTTPError) and e.code not in (429,500,502,503,504):
                raise
            time.sleep(2**attempt)


def source_url(meta, item):
    if not re.fullmatch(r'[0-9a-f]{40}', meta['commit']) or not re.fullmatch(r'[A-Za-z0-9-]+', meta['id']):
        raise ValueError('not an immutable SCTA source')
    if not re.fullmatch(r'[A-Za-z0-9_-]+/[A-Za-z0-9_-]+\.xml', item['path']):
        raise ValueError('unexpected source component')
    return f"https://raw.githubusercontent.com/scta-texts/{meta['id']}/{meta['commit']}/{item['path']}"


def contributed(meta, cached=None):
    """Assemble original headers and reading order, retaining every component ID."""
    def component(item):
        url = source_url(meta, item)
        raw = (cached/meta['id']/item['path']).read_bytes() if cached else read(url)
        root = checked_tei(raw, meta['grant'], item)
        if root.tag != NS+'TEI' or len(root.findall(NS+'teiHeader')) != 1:
            raise ValueError('unexpected component structure')
        actual = [' '.join(x.itertext()).strip() for x in root.findall('.//'+NS+'titleStmt/'+NS+'author')]
        if actual != item['authors']:
            raise ValueError('author changed')
        return root
    with ThreadPoolExecutor(max_workers=4) as pool:
        docs = list(pool.map(component, meta['files']))
    corpus = ET.Element(NS+'teiCorpus')
    corpus.extend(docs)
    raw = ET.tostring(corpus, encoding='utf-8', xml_declaration=True)
    checked_tei(raw, meta['grant'])
    licence = {NCSA:'CC-BY-NC-SA-4.0',BYSA:'CC-BY-SA-4.0'}[meta['grant']]
    source = f"scta-source-{meta['commit'][:12]}"
    project = f"https://github.com/scta-texts/{meta['id']}/tree/{meta['commit']}"
    credit = f"SCTA / LombardPress; {meta['credit']}; {licence}; {project}"
    title = meta['title']
    edition = meta['edition']
    item = dict(author_id=meta['author_id'], author=meta['author'], work='scta-'+meta['id'].lower(),
                source=source, title=title, edition=edition, year='', credit=credit, source_url=project,
                rights_uri=meta['grant']+'/', rights_evidence=project)
    rows = materialize(item, [(dict(variant=meta['language']+'-tei', format='xml', url=project), raw)],
                       meta['quality'], licence, meta['notes'])
    rows[0][1].update(language=meta['language'], tier='B', reader_id='scta.'+meta['id'].lower(),
                      components=len(docs), total_components=len(docs))
    return rows


def acquire(audit, cached=None):
    allowlist = {w['id'] for w in json.loads(REGISTRY.with_name('scta_works.json').read_text())['works']
                 if not w.get('excluded_reason')}
    rows = []
    for m in audit['reading']:
        if m['url'] != f"https://scta.info/api/corpus/v1/texts/{m['id']}?format=xml":
            raise ValueError('incorrect SCTA API source')
        raw=(cached/(m['id']+'.xml')).read_bytes() if cached else read(m['url'])
        rows.extend(scta(m,raw,allowlist))
    for m in audit['contributed']:
        rows.extend(contributed(m,cached))
    def letter(e):
        if e['download_url'] != hammer.BASE+'o:hpe.letter.'+e['id']+'/TEI_SOURCE':
            raise ValueError('unexpected letter source')
        raw=(cached/f"letter-{e['id']}.xml").read_bytes() if cached else read(e['download_url'])
        common,v,raw=hammer.records(e,raw)
        v.update(reader_id='author-expansion.letter-'+e['id'],components=1)
        return common,v,raw
    with ThreadPoolExecutor(max_workers=4) as pool:
        rows.extend(pool.map(letter, [x for x in audit.get('hammer',{}).get('editions',[])
                                     if x['decision']=='publish-tier-b']))
    if len({v['path'] for _,v,_ in rows}) != len(rows):
        raise ValueError('duplicate payload')
    if len({v['reader_id'] for _,v,_ in rows}) != len(rows):
        raise ValueError('duplicate reader id')
    # Compare deterministic materialized bytes, including filtered corpora.
    actual = [{k:v[k] for k in ('path','sha256','bytes','reader_id','licence','tier','components')} for _,v,_ in rows]
    if 'payloads' in audit and actual != audit['payloads']:
        raise ValueError('derived payloads differ from review')
    return rows


def verify(revision, receipt_path, audit, rows):
    """Check receipt AND direct immutable download independently of HF client."""
    if not re.fullmatch(r'[0-9a-f]{40}',revision) or not re.fullmatch(r'audit/medieval_[0-9a-f]{64}\.json', receipt_path):
        raise ValueError('immutable revision and receipt required')
    def remote(path):
        return read(f'https://huggingface.co/datasets/{REPO}/resolve/{revision}/{path}')
    receipt = remote(receipt_path)
    if 'audit/'+snapshot(receipt) != receipt_path or json.loads(receipt) != dict(
        registry=audit,published=[v for _,v,_ in rows]):
        raise ValueError('receipt mismatch')
    def checked(row):
        common,v,_=row
        data=remote(v['path'])
        if len(data)!=v['bytes'] or sha(data)!=v['sha256']:
            raise ValueError('independent read-back mismatch '+v['path'])
        return dict(id=v['reader_id'],language=v['language'],author=common[0]['name'],title=common[1]['title'],
                    edition=common[2]['title'],licence=v['licence'],credit=v['credit'],url=common[2]['url'],
                    notes=v['notes'],path=v['path'],bytes=v['bytes'],sha256=v['sha256'])
    with ThreadPoolExecutor(max_workers=3) as pool:
        files=list(pool.map(checked,rows))
    return dict(revision=revision,receipt=receipt_path,files=files)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--cached',type=Path)
    parser.add_argument('--publish',action='store_true')
    parser.add_argument('--revision')
    parser.add_argument('--receipt')
    parser.add_argument('--integrate',action='store_true')
    parser.add_argument('--output',type=Path,help='optional local reader smoke-test payloads')
    args=parser.parse_args()
    audit=json.loads(REGISTRY.read_text())
    rows=acquire(audit,args.cached)
    print('Validated', len(rows),'Tier B texts',sum(v['components'] for _,v,_ in rows),'components',flush=True)
    if args.output:
        args.output.mkdir(parents=True,exist_ok=True)
        for _,v,raw in rows:
            (args.output/(v['reader_id']+'.xml')).write_bytes(raw)

    if args.publish:
        from huggingface_hub.utils import HfHubHTTPError
        for attempt in range(3):
            try:
                revision=publish(rows,REGISTRY)
                break
            except HfHubHTTPError as e:
                if attempt==2 or e.response.status_code not in (409,412):
                    raise
                time.sleep(3*(attempt+1))
        receipt=json.dumps(dict(registry=audit,published=[v for _,v,_ in rows]),ensure_ascii=False,indent=2).encode()
        receipt_path='audit/'+snapshot(receipt)
    elif args.revision:
        revision,receipt_path=args.revision,args.receipt
    else:
        return
    batch=verify(revision,receipt_path,audit,rows)
    print('Independent verification passed',len(batch['files']),revision,receipt_path,flush=True)
    if args.integrate:
        pins=json.loads(PINS.read_text())
        old={f['id'] for b in pins for f in b['files']}
        if old.intersection(f['id'] for f in batch['files']):
            raise ValueError('refusing to overwrite an existing verified reader pin')
        scholastic=[f for f in batch['files'] if f['id'].startswith('scta.')]
        letters=[f for f in batch['files'] if f['id'].startswith('author-expansion.letter-')]
        if HAMMER_PINS.exists():
            raise ValueError('refusing to alter existing Hammer expansion')
        PINS.write_text(json.dumps(pins+[dict(batch,files=scholastic)],ensure_ascii=False,indent=2)+'\n')
        HAMMER_PINS.write_text(json.dumps(dict(batch,files=letters),ensure_ascii=False,indent=2)+'\n')

if __name__=='__main__':
    main()
