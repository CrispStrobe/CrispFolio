"""Publish the separately reviewed Textor second batch without changing its first receipt."""
import argparse
import gzip
import json
from pathlib import Path
import re
import time
import xml.etree.ElementTree as ET

from mirror_textor import inspect, string, NS, RIGHTS, LICENCE, sha, xml, read_remote
from mirror_medieval_priority import materialize, merge, publish
from mirror_medieval_texts import TABLES, jsonl, snapshot

HERE = Path(__file__).parent
REVIEW = HERE / 'medieval_textor_second_audit.json'
INITIAL = HERE / 'medieval_textor_audit.json'
KEY = 'castellano-venetiane-pacis'
PATH = 'authors/castellano-da-bassano/works/poema-venetiane-pacis/cesura-textor/la-tei.xml.gz'
READER = 'medieval-tei-research.textor-' + KEY


def checked_reading(data):
    e = inspect(KEY, data)
    if (e['rights_uri'] != RIGHTS or e['editors'] != ['Michele Vescovo']
            or e['doi'] != '10.5281/zenodo.25013504' or e['language_counts'] != {'la': 1}):
        raise ValueError('Wrong Castellano grant or identity')
    root = xml(data)
    texts = [t for t in root.iter(NS+'text') if t.get('type') == 'testo']
    text, = texts
    books = text.findall(NS+'body/'+NS+'div')
    if [b.get('n') for b in books] != ['I', 'II']:
        raise ValueError('Missing book')
    for book, size in zip(books, [717, 516]):
        lines = list(book.iter(NS+'l'))
        if (len(lines) != size or [l.get('n') for l in lines] != list(map(str, range(1, size+1)))
                or any(not string(l) for l in lines)):
            raise ValueError('Incomplete verse numbering')
    if len(list(text.iter(NS+'l'))) != 1233 or len(list(text.iter(NS+'pb'))) != 35:
        raise ValueError('Wrong verse or print-page count')
    if list(text.iter(NS+'note')) or list(text.iter(NS+'app')):
        raise ValueError('Unexpected notes/apparatus in reading')
    return e, root


def select(raw, review):
    old = next(e for e in json.loads(INITIAL.read_text())['editions'] if e['id'] == KEY)
    e, root = checked_reading(raw)
    if any(e[k] != old[k] for k in e) or old['source_sha256'] != review['source_sha256']:
        raise ValueError('Source no longer matches earlier audit')
    intro = ' '.join(string(t) for t in root.iter(NS+'text') if t.get('type') == 'pagina')
    if not all(s in intro for s in ('Giovanni Monticolo', '1900-1901', '485-519', 'prima versione digitale')):
        raise ValueError('Historical edition evidence changed')
    selected = ET.Element(NS+'teiCorpus', root.attrib)
    selected.append(root.find(NS+'teiHeader'))
    for c in root.findall(NS+'TEI'):
        t = c.find(NS+'text')
        if t is not None and t.get('type') == 'testo':
            selected.append(c)
    data = ET.tostring(selected, encoding='utf-8', xml_declaration=True)
    parsed, _ = checked_reading(data)
    if parsed['roles'] != {'testo': 1}:
        raise ValueError('Unwanted text tracks')
    compressed = gzip.compress(data, mtime=0)
    meta = dict(author_id='castellano-da-bassano', author='Castellano da Bassano',
                work='poema-venetiane-pacis', title=old['title'], source='cesura-textor',
                edition='CESURA Textor digital edition', year='2026',
                credit='Michele Vescovo (digital ed.); Giovanni Monticolo (1900–1901 base ed.); CESURA Textor, CC BY-NC-SA 4.0; https://doi.org/10.5281/zenodo.25013504',
                source_url=e['edition_url'], rights_uri=RIGHTS, rights_evidence=e['source_url'])
    notes = ('Both books, 1,233 numbered verses; historical Monticolo edition, 1900–1901, pp. 485–519; '
             'Textor revised the earlier digital reading. Original Latin track only; excludes introduction, '
             'metrical analysis and standOff. Digital edition licence retained; not a new critical edition. '
             'Structural checks, not independent token-level collation.')
    common, v, payload = materialize(meta, [(dict(variant='la-tei', format='xml.gz', url=e['source_url']), compressed)],
                                   'edition-tei', LICENCE, notes)[0]
    common[2]['collection'] = 'cesura-textor'
    v.update(tier='B', reader_id=READER, components=1, verses=1233,
             source_bytes=e['source_bytes'], source_sha256=e['source_sha256'],
             uncompressed_bytes=len(data), uncompressed_sha256=sha(data))
    return common, v, payload


def stage(cache, dest):
    review = json.loads(REVIEW.read_text())
    row = select((cache/(KEY+'.xml')).read_bytes(), review)
    common,v,data = row
    if v['path'] != PATH or v['source_sha256'] != review['source_sha256']:
        raise ValueError('Wrong path/source identity')
    tables = {t:{} for t in TABLES}
    manifest = {}
    merge(tables,manifest,[row])
    receipt = json.dumps(dict(registry=review,published=[v]),indent=2,ensure_ascii=False).encode()
    receipt_path = 'audit/'+snapshot(receipt)
    files = {PATH:data,receipt_path:receipt,'catalog/textor-second-manifest.jsonl':jsonl(manifest)}
    files.update({f'catalog/textor-second-{t}.jsonl':jsonl(tables[t]) for t in TABLES})
    for path,raw in files.items():
        p=dest/path
        p.parent.mkdir(parents=True,exist_ok=True)
        p.write_bytes(raw)
    print(receipt_path, v['bytes'], v['sha256'])
    verify_files(lambda p:(dest/p).read_bytes(), receipt_path, staged=True)


def verify_files(read, receipt_path, staged=False):
    receipt_raw=read(receipt_path)
    receipt=json.loads(receipt_raw)
    review=json.loads(REVIEW.read_text())
    if receipt_path != 'audit/'+snapshot(receipt_raw) or receipt['registry'] != review:
        raise ValueError('Wrong second-batch receipt')
    v,=receipt['published']
    if (v['path']!=PATH or v['reader_id']!=READER or v['licence']!=LICENCE or v['tier']!='B'
            or v['source_sha256']!=review['source_sha256'] or v['verses']!=1233):
        raise ValueError('Wrong receipt identity')
    data=read(PATH)
    raw=gzip.decompress(data)
    if (len(data)!=v['bytes'] or sha(data)!=v['sha256'] or len(raw)!=v['uncompressed_bytes']
            or sha(raw)!=v['uncompressed_sha256']):
        raise ValueError('Textor second batch hash mismatch')
    e,_=checked_reading(raw)
    if e['roles'] != {'testo':1}:
        raise ValueError('Wrong reading scope')
    prefix='catalog/textor-second-' if staged else 'catalog/'
    def find(path,key):
        match=[r for r in map(json.loads,read(path).splitlines()) if r['id']==key]
        if len(match)!=1:
            raise ValueError('Catalogue record absent or ambiguous: '+key)
        return match[0]
    m=find('catalog/textor-second-manifest.jsonl' if staged else 'manifest.jsonl',v['id'])
    common=[m[t] for t in ('author','work','source')]
    for t,c in zip(TABLES,common):
        if c!=find(prefix+t+'.jsonl',c['id']):
            raise ValueError('Catalogue/manifest mismatch '+t)
    if v!=find(prefix+'variants.jsonl',v['id']) or m['variant']!={k:x for k,x in v.items() if k not in ('author','work','source')}:
        raise ValueError('Variant/manifest mismatch')
    pin=dict(id=READER,author=common[0]['name'],title=common[1]['title'],edition=common[2]['title'],
             url=e['edition_url'],**{k:v[k] for k in ('path','sha256','bytes','licence','tier','language','credit','notes','components','verses','uncompressed_bytes','uncompressed_sha256')})
    return (common,v,data),pin


def verify(revision, receipt):
    if not re.fullmatch('[0-9a-f]{40}',revision):
        raise ValueError('Expected immutable revision')
    _,pin=verify_files(lambda p:read_remote(revision,p),receipt)
    result=dict(revision=revision,receipt=receipt,files=[pin])
    print('TEXTOR_SECOND_PIN',json.dumps(result,ensure_ascii=False),flush=True)
    return result


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--cache',type=Path);p.add_argument('--stage',type=Path)
    p.add_argument('--publish-stage',type=Path);p.add_argument('--receipt');p.add_argument('--revision')
    a=p.parse_args()
    if a.cache and a.stage:
        stage(a.cache,a.stage)
    elif a.publish_stage and a.receipt:
        from huggingface_hub.utils import HfHubHTTPError
        row,_=verify_files(lambda p:(a.publish_stage/p).read_bytes(),a.receipt,staged=True)
        for i in range(3):
            try:
                revision=publish([row],REVIEW)
                break
            except HfHubHTTPError as exc:
                if i==2 or exc.response.status_code not in (409,412):
                    raise
                time.sleep(3*(i+1))
        verify(revision,a.receipt)
    elif a.revision and a.receipt:
        verify(a.revision,a.receipt)
    else:
        p.error('Choose cache + stage, publish-stage + receipt, or revision + receipt')
