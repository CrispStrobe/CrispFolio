#!/usr/bin/env python3
"""Acquire reviewed Arabic DCGAS TEI witnesses, preserving original bytes.

This is a Tier B publication lane. Licences are individual TEI declarations,
not the site-wide notice. Source-supplied marks are evidence, not gold labels.
"""
import argparse
import hashlib
import json
import os
from pathlib import Path
import re
import time
import xml.etree.ElementTree as ET

from mirror_hq_etext import pointing, load_jsonl, jsonl, REPO, TABLES
from mirror_alcorpus import reading_text
from mirror_medieval_texts import fetch

REGISTRY = Path(__file__).with_name('dcgas_arabic_works.json')
BASE = 'https://www.graeco-arabic-studies.org/fileadmin/user_upload/xml_files/'
RIGHTS = 'https://creativecommons.org/licenses/by-sa/4.0/'
LICENCE = 'CC-BY-SA-4.0'
NS = '{http://www.tei-c.org/ns/1.0}'
PUBLISHER = 'A Digital Corpus for Graeco-Arabic Studies (DCGAS)'
XML_LANG = '{http://www.w3.org/XML/1998/namespace}lang'


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def txt(el):
    return ' '.join(''.join(el.itertext()).split()) if el is not None else ''


def metadata(name, raw):
    if not re.fullmatch(r'[a-z0-9_-]+\.xml', name) or len(raw)>8_000_000 or b'<!DOCTYPE' in raw.upper() or b'<!ENTITY' in raw.upper():
        raise ValueError('unsafe name/TEI: '+name)
    root = ET.fromstring(raw)
    if root.tag not in (NS+'TEI', 'TEI'):
        raise ValueError('not TEI: '+name)
    ns = NS if root.tag.startswith(NS) else ''
    header = root.find('./'+ns+'teiHeader')
    pub = header.find('.//'+ns+'publicationStmt') if header is not None else None
    if pub is None or txt(pub.find(ns+'distributor')) != PUBLISHER or txt(pub.find(ns+'date')) != '2025':
        raise ValueError('missing or changed individual publication statement: '+name)
    licences = pub.findall(ns+'availability/'+ns+'licence')
    if len(licences)!=1 or licences[0].get('target') != RIGHTS:
        raise ValueError('individual TEI rights not cleared: '+name)
    body = root.find('./'+ns+'text/'+ns+'body')
    title = header.find('.//'+ns+'titleStmt')
    source = header.find('.//'+ns+'sourceDesc')
    if body is None or title is None or source is None or not txt(source) or not txt(body):
        raise ValueError('incomplete TEI identity: '+name)
    titles = [{'lang':t.get(XML_LANG), 'title':txt(t)} for t in title.findall(ns+'title') if txt(t)]
    roles = []
    for r in header.findall('.//'+ns+'respStmt'):
        roles.append({'role':txt(r.find(ns+'resp')), 'names':[txt(n) for n in r if n.tag in (ns+'name',ns+'orgName')]})
    if not titles or not roles or not any(c['names'] for c in roles):
        raise ValueError('missing title or credit: '+name)
    stats = pointing(reading_text(body))
    if stats['arabic_words'] < 100:
        raise ValueError('no substantial Arabic body: '+name)
    return dict(name=name,bytes=len(raw),sha256=sha(raw),titles=titles,
                author=txt(title.find(NS+'author')),editor=txt(title.find(NS+'editor')),
                bibliography=txt(source),contributors=roles,
                editorial=txt(header.find('.//'+NS+'editorialDecl')),
                licence=LICENCE,rights=RIGHTS,tier='B',coverage=stats)


def record(row):
    a,w,s=(row[k] for k in ('author_id','work_id','source_id'))
    if not all(re.fullmatch(r'[a-z0-9][a-z0-9-]*',v) for v in (a,w,s)):
        raise ValueError('invalid catalog key')
    m=row['metadata'];sid=f'{a}/{w}/{s}';vid='ar-tei';path=f'authors/{a}/works/{w}/{s}/{vid}.xml'
    credit=PUBLISHER+' (2025); '+m['bibliography']+'; '+'; '.join(c['role']+': '+', '.join(c['names']) for c in m['contributors'])+'; '+RIGHTS
    url=BASE+m['name'];notes=row['scope']+' Original TEI bytes; vocalization may have been deliberately removed. Optional Tier B, never fit/calibration gold.'
    source=dict(id=sid,author=a,work=w,source=s,title=row['title'],publisher=PUBLISHER,year='2025',licence=LICENCE,tier='B',credit=credit,url=url,
                collection='dcgas-arabic',quality='scholarly-tei',rights={'uri':RIGHTS,'evidence':'Individual TEI publicationStmt/availability/licence'},
                bibliography=m['bibliography'],contributors=m['contributors'],editorial=m['editorial'],alternate_titles=m['titles'],notes=notes)
    variant=dict(id=f'{sid}/{vid}',author=a,work=w,source=s,variant=vid,path=path,language='ar',format='xml',licence=LICENCE,tier='B',credit=credit,
                 bytes=m['bytes'],sha256=m['sha256'],quality='scholarly-tei',source_url=url,coverage=m['coverage'],notes=notes)
    return dict(authors=dict(id=a,name=row['author_name'],works_path=f'authors/{a}/works'),works=dict(id=f'{a}/{w}',author=a,work=w,title=row['work_title'],directory=f'authors/{a}/works/{w}'),sources=source,variants=variant)


def acquire(registry,output,cache=None):
    rows=[];names=set();paths=set()
    for row in registry['works']:
        pin=row['metadata'];name=pin['name']
        if name in names or not re.fullmatch(r'[a-z0-9_-]+\.xml',name):raise ValueError('invalid or duplicate member')
        names.add(name)
        raw=(cache/name).read_bytes() if cache and (cache/name).exists() else fetch(BASE+name,'www.graeco-arabic-studies.org')
        if len(raw)!=pin['bytes'] or sha(raw)!=pin['sha256'] or metadata(name,raw)!=pin:
            raise ValueError('TEI checksum or metadata changed: '+name)
        rec=record(row);path=rec['variants']['path']
        if path in paths:raise ValueError('duplicate output path')
        paths.add(path);dest=output/path;dest.parent.mkdir(parents=True,exist_ok=True)
        if dest.exists() and dest.read_bytes()!=raw:raise ValueError('refusing existing local payload overwrite')
        dest.write_bytes(raw);rows.append(rec)
    return rows


def merge(tables,manifest,rows):
    for rec in rows:
        for table in TABLES:
            v=rec[table];prev=tables[table].setdefault(v['id'],v)
            if table in ('sources','variants') and prev!=v:raise ValueError('catalog collision: '+v['id'])
        v=rec['variants'];nested=dict(id=v['id'],author=tables['authors'][rec['authors']['id']],work=tables['works'][rec['works']['id']],source=tables['sources'][rec['sources']['id']],variant={k:x for k,x in v.items() if k not in ('author','work','source')})
        if manifest.setdefault(v['id'],nested)!=nested:raise ValueError('manifest collision: '+v['id'])



def restore(output, tables, registry=REGISTRY):
    """Retain the verified immutable DCGAS release on a catalog rebuild.

    An entirely absent release is allowed before publication. Partial data,
    missing audit evidence, changed metadata or corrupted bytes fail closed.
    Never read the network or silently rewrite a payload here.
    """
    raw = registry.read_bytes()
    reg = json.loads(raw)
    expected = [record(row) for row in reg['works']]
    paths = [output / row['variants']['path'] for row in expected]
    audits = list((output / 'audit').glob('dcgas-arabic-*.json'))
    previous = output / 'catalog' / 'variants.jsonl'
    previously_indexed = False
    if not audits and previous.is_file():
        ids = {row['variants']['id'] for row in expected}
        with previous.open(encoding='utf-8') as stream:
            previously_indexed = any(json.loads(line)['id'] in ids for line in stream if line.strip())
    if not audits and not any(p.exists() for p in paths) and not previously_indexed:
        return 0
    if len(audits) != 1 or audits[0].name != 'dcgas-arabic-' + sha(raw) + '.json' or audits[0].read_bytes() != raw:
        raise ValueError('missing or changed DCGAS release audit')
    for row, path in zip(reg['works'], paths):
        pin = row['metadata']
        if not path.is_file():
            raise ValueError('missing DCGAS staged payload: ' + str(path))
        data = path.read_bytes()
        if len(data) != pin['bytes'] or sha(data) != pin['sha256'] or metadata(pin['name'], data) != pin:
            raise ValueError('DCGAS staged payload mismatch: ' + str(path))
    merge(tables, {}, expected)
    return len(expected)


def publish(output,rows,audit,*,audit_prefix='dcgas-arabic',message='DCGAS 2025 Arabic scholarly TEI (Tier B)'):
    if not re.fullmatch(r'[a-z0-9-]+',audit_prefix):raise ValueError('invalid audit prefix')
    from huggingface_hub import HfApi, CommitOperationAdd, hf_hub_download
    from huggingface_hub.errors import HfHubHTTPError
    api=HfApi(token=os.environ['HF_TOKEN'])
    def remote(path,rev):return Path(hf_hub_download(REPO,path,repo_type='dataset',revision=rev,token=api.token)).read_bytes()
    for attempt in range(3):
        rev=api.repo_info(REPO,repo_type='dataset',revision='main').sha
        existing=set(api.list_repo_files(REPO,repo_type='dataset',revision=rev))
        tables={t:load_jsonl(remote('catalog/'+t+'.jsonl',rev)) for t in TABLES}
        manifest=load_jsonl(remote('manifest.jsonl',rev));merge(tables,manifest,rows)
        payloads={f'catalog/{t}.jsonl':jsonl(tables[t]) for t in TABLES};payloads['manifest.jsonl']=jsonl(manifest)
        payloads['audit/'+audit_prefix+'-'+sha(audit)+'.json']=audit
        for row in rows:
            v=row['variants'];data=(output/v['path']).read_bytes()
            if len(data)!=v['bytes'] or sha(data)!=v['sha256']:raise ValueError('local payload changed')
            payloads[v['path']]=data
        ops=[]
        for path,data in payloads.items():
            if path in existing:
                if remote(path,rev)==data:continue
                if path.startswith(('authors/','audit/')):raise ValueError('immutable remote collision: '+path)
            ops.append(CommitOperationAdd(path_in_repo=path,path_or_fileobj=data))
        try:
            if ops:rev=api.create_commit(repo_id=REPO,repo_type='dataset',revision='main',parent_commit=rev,operations=ops,commit_message=message).oid
            break
        except HfHubHTTPError as err:
            if attempt==2 or err.response is None or err.response.status_code not in (409,412) or api.repo_info(REPO,repo_type='dataset',revision='main').sha==rev:raise
            time.sleep(2**attempt)
    for path,data in payloads.items():
        if sha(remote(path,rev))!=sha(data):raise ValueError('remote readback mismatch: '+path)
    print('Verified HF revision:',rev,flush=True)


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--output',type=Path,required=True);p.add_argument('--cache',type=Path);p.add_argument('--publish',action='store_true');args=p.parse_args()
    audit=REGISTRY.read_bytes();rows=acquire(json.loads(audit),args.output,args.cache)
    print('Verified',len(rows),'TEI witnesses;',sum(r['variants']['bytes'] for r in rows),'bytes;',sum(r['variants']['coverage']['arabic_words'] for r in rows),'Arabic word estimates;',sum(r['variants']['coverage']['marked_words'] for r in rows),'marked words',flush=True)
    if args.publish:publish(args.output,rows,audit)

if __name__=='__main__':main()
