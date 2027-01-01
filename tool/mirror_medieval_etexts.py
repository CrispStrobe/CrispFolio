#!/usr/bin/env python3
"""Edition-pinned openMGH and Salamanca TEI mirror. No OCR or scans."""
import argparse
import copy
import hashlib
import io
import json
import os
from pathlib import Path
import re
import zipfile
import xml.etree.ElementTree as ET

from mirror_medieval_texts import REPO, TABLES, fetch, jsonl, load_jsonl, snapshot

ROOT = Path(__file__).parent
REGISTRY = ROOT / 'medieval_etexts.json'
SAL_URL = 'https://www.salamanca.school/data/sal-tei-corpus.zip'
# Complete publisher editions that are absent from the bulk ZIP.
SAL_INDIVIDUAL = {'W0012', 'W0027'}
MGH_URL = 'https://data.mgh.de/openmgh/'
SAL_PROJECT_RIGHTS = 'https://www.salamanca.school/project.html'
BY = 'https://creativecommons.org/licenses/by/4.0'
NS = 'http://www.tei-c.org/ns/1.0'
XML = '{http://www.w3.org/XML/1998/namespace}'
ET.register_namespace('', NS)


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def norm(text):
    return ' '.join(text.split())


def clean(element):
    return norm(''.join(element.itertext())) if element is not None else ''


def parse(raw, provider):
    if re.search(rb'<!\s*(?:DOCTYPE|ENTITY)\b', raw, re.I):
        raise ValueError('DTD/entities not admitted')
    root = ET.fromstring(raw)
    if root.tag != '{' + NS + '}TEI' and not (
        provider == 'openmgh' and root.tag == '{' + NS + '}teiCorpus'
    ):
        raise ValueError('not TEI P5')
    header = root.find('{*}teiHeader')
    if header is None:
        raise ValueError('missing TEI header')
    licenses = header.findall('.//{*}licence')
    def permitted(e):
        target = (e.get('target') or '').replace('http://', 'https://', 1).rstrip('/')
        if target:
            return target == BY
        # Some official MGH corpus headers state the exact grant in prose.
        return provider == 'openmgh' and clean(e).startswith(
            'Distributed under the Creative Commons Attribution 4.0 International (CC BY 4.0) license.')
    # W0004 explicitly refers readers to the project website for digital
    # edition information. The project's CC BY 4.0 default applies if not
    # stated otherwise. Require the exact ID and no edition-specific notice.
    project_default = (
        provider == 'salamanca' and root.get(XML+'id') == 'W0004'
        and not root.findall('.//{*}availability')
        and not root.findall('.//{*}licence')
        and header.find('.//{*}publicationStmt/{*}publisher/{*}ref[@target="https://www.salamanca.school"]') is not None
        and any(clean(e) == 'https://id.salamanca.school/texts/W0004'
                for e in header.findall('.//{*}publicationStmt//{*}idno'))
    )
    if (not licenses and not project_default) or any(not permitted(e) for e in root.findall('.//{*}teiHeader//{*}licence')):
        raise ValueError('missing or non-CC-BY edition licence')
    return root, header


def archive_member(z, name):
    if not re.fullmatch(r'(?:W\d{4}|bsb\d{8})\.xml', name):
        raise ValueError('unexpected member')
    matches = [i for i in z.infolist() if i.filename == name]
    if len(matches) != 1 or matches[0].file_size > 120_000_000:
        raise ValueError('ambiguous or oversized member')
    return z.read(matches[0])


# The publisher's official volume list identifies these older corpus exports
# by exact archive URL; the corpus-level bibliographic fields are blank.
# Only these three known exports may use the external catalogue fallback.
MGH_CATALOGUE = {
    'bsb00066349': ('Die Urkunden Friedrichs II. Teil 2: Die Urkunden Friedrichs II. 1212-1217', 'MGH DD F II. 2', 255),
    'bsb00002026': ('Die Urkunden Friedrichs II. Teil 3: Die Urkunden Friedrichs II. 1218-1220', 'MGH DD F II. 3', 232),
    'bsb00002027': ('Die Urkunden Friedrichs II. Teil 4: Die Urkunden Friedrichs II. 1220-1222: Texte', 'MGH DD F II. 4,1', 273),
}
MGH_CATALOGUE_URL = 'https://www.mgh.de/mgh-digital/openmgh/verfuegbare-baende'


def edition(provider, id, raw):
    root, h = parse(raw, provider)
    pub = h.find('.//{*}publicationStmt')
    text = root.find('{*}text')
    if (text is None and root.tag != '{' + NS + '}teiCorpus') or not root.findall('.//{*}body'):
        raise ValueError('no text body')
    if provider == 'salamanca':
        if root.get(XML+'id') != id:
            raise ValueError('Salamanca identity mismatch')
        status = h.find('.//{*}revisionDesc')
        if status is None or status.get('status') not in ('g_enriched_approved', 'h_revised'):
            raise ValueError('edition not approved/revised')
        ed = clean(h.find('.//{*}editionStmt/{*}edition'))
        if not ed.startswith('Complete digitized edition'):
            raise ValueError('not declared complete')
        title = clean(h.find('.//{*}titleStmt/{*}title[@type="short"]'))
        author = clean(h.find('.//{*}titleStmt/{*}author'))
        main_languages = {e.get('ident') for e in h.findall('.//{*}langUsage/{*}language') if e.get('n') == 'main'}
        declared = text.get(XML+'lang')
        language = next(iter(main_languages)) if len(main_languages) == 1 else 'mul'
        if declared != language:
            language = 'mul'
        credit = 'The School of Salamanca, Akademie der Wissenschaften und der Literatur Mainz; CC BY 4.0'
        url = f'https://id.salamanca.school/texts/{id}'
        year = h.find('.//{*}sourceDesc//{*}imprint/{*}date')
        year = (year.get('when') or clean(year)) if year is not None else ''
        name = f'{id.lower()}'
        parts = text.findall('{*}group/{*}text')
        if not parts:
            parts = [text]
    elif provider == 'openmgh':
        bsb_id = pub.findtext('{*}idno[@type="BSB"]')
        title = clean(h.find('.//{*}sourceDesc//{*}titleStmt/{*}title'))
        ed = clean(h.find('.//{*}publicationStmt/{*}idno[@type="MGH"]'))
        if bsb_id != id:
            expected = MGH_CATALOGUE.get(id)
            publishers = {clean(p) for p in pub.findall('{*}publisher')}
            if (not expected or bsb_id or title or ed or root.tag != '{' + NS + '}teiCorpus'
                    or publishers != {'Monumenta Germaniae Historica (MGH)', 'Bavarian State Library (BSB), München'}
                    or len(root.findall('{*}TEI')) != expected[2]):
                raise ValueError('MGH identity mismatch')
            title, ed, _ = expected
        author = ''  # mixed authorship in source volumes; curated externally
        language = ''
        credit = 'Monumenta Germaniae Historica (MGH) and Bayerische Staatsbibliothek (BSB); CC BY 4.0'
        url = f'https://data.mgh.de/openmgh/{id}.zip'
        year = clean(h.find('.//{*}sourceDesc//{*}publicationStmt/{*}date'))
        name = id
        parts = [text if text is not None else root]
    else:
        raise ValueError('unknown provider')
    if not title or not ed:
        raise ValueError('missing bibliographic metadata')
    return dict(provider=provider, id=id, title=title, author=author, language=language, edition=ed,
                year=year, source_url=url, credit=credit, licence='CC-BY-4.0',
                rights_uri=BY, quality='approved-transcription' if provider == 'salamanca' else 'edition-tei',
                original_bytes=len(raw), original_sha256=sha(raw)), root, parts


def part_bytes(root, part, parts, raw):
    if len(parts) == 1:
        return raw
    # Keep one full printed volume plus the original edition header. No changes
    # to the text/choices/notes: only the enclosing group and sibling volumes are removed.
    node = ET.Element(root.tag, root.attrib)
    node.append(copy.deepcopy(root.find('{*}teiHeader')))
    node.append(part)
    return ET.tostring(node, encoding='utf-8', xml_declaration=True)


def variants(meta, root, parts, raw):
    base = f"authors/{meta['author_id']}/works/{meta['provider']}-{meta['id'].lower()}/{meta['provider']}"
    files = []
    if len(parts) > 1:
        files.append((dict(variant='source-tei', path=base+'/source-tei.xml',
                           language=meta['language'], readable=False, bytes=len(raw), sha256=sha(raw)), raw))
    for i, part in enumerate(parts, 1):
        if not part.findall('.//{*}body'):
            raise ValueError('part lacks body')
        data = part_bytes(root, part, parts, raw)
        suffix = f'-v{i:02d}' if len(parts) > 1 else ''
        v = meta['language'] + '-tei' + suffix
        files.append((dict(variant=v,path=f'{base}/{v}.xml',language=meta['language'],readable=True,
                           volume=part.get('n') or str(i) if len(parts)>1 else '',
                           bytes=len(data),sha256=sha(data)),data))
    return files


def verify(meta, raw):
    live, root, parts = edition(meta['provider'], meta['id'], raw)
    # MGH authors and main languages are manually reviewed; do not infer them.
    for k in ('provider','id','title','edition','year','source_url','credit','licence','rights_uri',
              'quality','original_bytes','original_sha256'):
        if live[k] != meta[k]:
            raise ValueError('edition changed: '+meta['id']+' '+k)
    if live['provider']=='salamanca' and (live['author'] != meta['author'] or
                                           live['language'] != meta['language']):
        raise ValueError('author or language changed')
    if not re.fullmatch(r'[a-z0-9-]+',meta['author_id']) or meta['language'] not in ('la','es','pt','de','mul'):
        raise ValueError('bad catalogue metadata')
    files = variants(meta, root, parts, raw)
    if [v for v,_ in files] != meta['variants']:
        raise ValueError('variant changed: '+meta['id'])
    return files


def append_catalog(tables, manifest, meta):
    a=meta['author_id']; w=meta['provider']+'-'+meta['id'].lower(); s=meta['provider']
    wid=f'{a}/{w}'; sid=f'{wid}/{s}'
    ar=dict(id=a,name=meta['author'],works_path=f'authors/{a}/works')
    wr=dict(id=wid,author=a,work=w,title=meta['title'],directory=f'authors/{a}/works/{w}')
    sr=dict(id=sid,author=a,work=w,source=s,title=meta['edition'],year=meta['year'],
            publisher=meta['credit'].split(';')[0],licence=meta['licence'],credit=meta['credit'],
            url=meta['source_url'],collection=s,quality=meta['quality'],
            rights=dict(uri=meta['rights_uri'],evidence=meta['source_url']))
    if meta['id'] == 'W0004' and meta['provider'] == 'salamanca':
        sr['rights']['evidence'] = SAL_PROJECT_RIGHTS
    if meta['id'] in MGH_CATALOGUE and meta['provider'] == 'openmgh':
        sr['identity_evidence'] = MGH_CATALOGUE_URL
    for t,r in [('authors',ar),('works',wr),('sources',sr)]:
        old=tables[t].setdefault(r['id'],r)
        if t != 'authors' and old != r:
            raise ValueError('catalogue conflict: '+r['id'])
    for v in meta['variants']:
        key=f"{sid}/{v['variant']}"
        vr=dict(id=key,author=a,work=w,source=s,variant=v['variant'],path=v['path'],
                language=v['language'],format='xml',licence=meta['licence'],credit=meta['credit'],
                bytes=v['bytes'],sha256=v['sha256'],quality=meta['quality'],source_url=meta['source_url'],
                notes=('Extracted printed volume; original TEI also mirrored.' if v.get('volume') else 'Original TEI.'))
        nested=dict(id=key,author=tables['authors'][a],work=wr,source=sr,
                    variant={k:x for k,x in vr.items() if k not in ('author','work','source')})
        for table,r in [(tables['variants'],vr),(manifest,nested)]:
            if table.setdefault(key,r)!=r:
                raise ValueError('catalogue conflict: '+key)


def acquire(registry, output, cached=None):
    rows=registry['editions']
    sal = None
    if any(m['provider'] == 'salamanca' and m['id'] not in SAL_INDIVIDUAL for m in rows):
        sal=zipfile.ZipFile(cached/'sal.zip' if cached else io.BytesIO(fetch(SAL_URL,'salamanca.school')))
    for meta in rows:
        id=meta['id']
        if meta['provider']=='salamanca':
            if id in SAL_INDIVIDUAL:
                url = f'https://www.salamanca.school/data/{id}/{id}.xml'
                raw = (cached / f'{id}.xml').read_bytes() if cached else fetch(url, 'salamanca.school')
            else:
                raw=archive_member(sal,id+'.xml')
        else:
            if not re.fullmatch(r'bsb\d{8}',id):
                raise ValueError('invalid MGH ID')
            with zipfile.ZipFile(cached/'mghz'/f'{id}.zip' if cached else io.BytesIO(fetch(MGH_URL+id+'.zip','mgh.de'))) as z:
                raw=archive_member(z,id+'.xml')
        for v,data in verify(meta,raw):
            dest=output/v['path']; dest.parent.mkdir(parents=True,exist_ok=True)
            dest.write_bytes(data)
        print('Verified',meta['provider'],id,flush=True)
    if sal is not None:
        sal.close()


def publish(registry, output):
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    api=HfApi(token=os.environ['HF_TOKEN'])
    # Use one parent-guarded commit for data, catalogue and audit; never replace an existing payload.
    rev=api.repo_info(REPO,repo_type='dataset').sha
    existing=set(api.list_repo_files(REPO,repo_type='dataset',revision=rev))
    def remote(path,revision=rev):
        return Path(hf_hub_download(REPO,path,repo_type='dataset',revision=revision,token=api.token))
    tables={t:load_jsonl(remote(f'catalog/{t}.jsonl').read_bytes()) for t in TABLES}
    manifest=load_jsonl(remote('manifest.jsonl').read_bytes())
    ops=[]; verification={}
    for meta in registry['editions']:
        append_catalog(tables,manifest,meta)
        for v in meta['variants']:
            path=v['path']; local=output/path; verification[path]=v['sha256']
            if path in existing:
                if sha(remote(path).read_bytes()) != v['sha256']:
                    raise ValueError('refusing existing payload overwrite: '+path)
            else:
                ops.append(CommitOperationAdd(path_in_repo=path,path_or_fileobj=str(local)))
    audit=REGISTRY.read_bytes()
    catalogs={f'catalog/{t}.jsonl':jsonl(tables[t]) for t in TABLES}
    catalogs['manifest.jsonl']=jsonl(manifest)
    catalogs['audit/'+snapshot(audit)]=audit
    for path,data in catalogs.items():
        verification[path]=sha(data)
        if path not in existing or remote(path).read_bytes()!=data:
            ops.append(CommitOperationAdd(path_in_repo=path,path_or_fileobj=data))
    if ops:
        rev=api.create_commit(repo_id=REPO,repo_type='dataset',operations=ops,
                              revision='main',parent_commit=rev,
                              commit_message='Add verified openMGH and Salamanca TEI editions').oid
    for path,expected in verification.items():
        if sha(remote(path,rev).read_bytes())!=expected:
            raise ValueError('HF verification failed: '+path)
    print('Verified HF revision:',rev,flush=True)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output',type=Path,required=True)
    parser.add_argument('--cached',type=Path)
    parser.add_argument('--publish',action='store_true')
    parser.add_argument('--only', nargs='+', help='Publish only specified registered edition IDs')
    args=parser.parse_args()
    registry=json.loads(REGISTRY.read_text())
    if args.only:
        requested = set(args.only)
        registry['editions'] = [m for m in registry['editions'] if m['id'] in requested]
        if {m['id'] for m in registry['editions']} != requested:
            parser.error('unknown edition ID')
    acquire(registry,args.output,args.cached)
    if args.publish:
        publish(registry,args.output)


if __name__=='__main__':
    main()
