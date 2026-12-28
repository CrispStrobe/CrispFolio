#!/usr/bin/env python3
"""Independent historical witnesses; exact input and output pins; no VN API."""
import argparse
import json
from pathlib import Path
import re
import time
import urllib.error
import urllib.request
import xml.etree.ElementTree as ET

from prepare_vn_commentaries import Q, XML_LANG, sha, taylor_slice
from mirror_dcgas_arabic import merge, publish

REGISTRY = Path(__file__).with_name('neoplatonic_witnesses.json')
PREFIX = 'neoplatonic-witnesses'


def header(r):
    root = ET.Element(Q('TEI'))
    f = ET.SubElement(ET.SubElement(root, Q('teiHeader')), Q('fileDesc'))
    title = ET.SubElement(f, Q('titleStmt'))
    ET.SubElement(title, Q('title')).text = r['title']
    ET.SubElement(title, Q('author')).text = r['author']
    pub = ET.SubElement(f, Q('publicationStmt'))
    ET.SubElement(ET.SubElement(pub, Q('availability')), Q('licence'),
                  {'target': r['rights_url']}).text = r['licence']
    ET.SubElement(ET.SubElement(f, Q('sourceDesc')), Q('p')).text = (
        r['credit'] + ' ' + r['source_url'] + ' ' + r['scope'])
    t = ET.SubElement(root, Q('text'), {XML_LANG: r['language']})
    return root, ET.SubElement(t, Q('body'))


def wroot(r, raw):
    j = json.loads(raw)
    if j['generated'] != '2026-09-29' or j['license_own_work'] != 'CC BY 4.0':
        raise ValueError('Wroot source revision or grant changed')
    w, = [w for w in j['works'] if w['id'] == r['member']]
    if (w['language'] != r['language'] or not all(w['pd_status'][k] for k in ('us', 'eu'))
            or w['digital_base']['source'] is not None
            or w['digital_base']['license'] is not None):
        raise ValueError('not an independent PD source')
    units = j['passages'][r['member']]
    if [u['id'] for u in units] != r['units']:
        raise ValueError('changed witness selection')
    root, body = header(r)
    for u in units:
        locator = u['locator']
        n = locator.get('prop', locator.get('prop_bardenhewer'))
        if not isinstance(n, int):
            raise ValueError('no edition proposition number')
        div = ET.SubElement(body, Q('div'), {'type':'proposition', 'n':str(n),
                            '{http://www.w3.org/XML/1998/namespace}id':u['id']})
        ET.SubElement(div,Q('head')).text = f'Proposition {n}'
        for k,v in locator.items():
            if v is not None:
                ET.SubElement(div, Q('milestone'), {'unit':k, 'n':str(v)})
        if u.get('lemma'):
            ET.SubElement(div,Q('p'),{'type':'lemma'}).text=u['lemma']
        for p in u['text'].split('\n\n'):
            if p.strip():
                ET.SubElement(div,Q('p')).text=p
        # Modern translations and apparatus are deliberately not imported.
    return ET.tostring(root, encoding='utf-8', xml_declaration=True)


def taylor(r, raw):
    if r['parser'] == 'cratylus':
        return taylor_slice(raw)[1]
    lines = raw.decode('utf-8').splitlines()
    if lines[2:4] != ['Translation/edition: Thomas Taylor', 'Language: English']:
        raise ValueError('changed translator or language')
    root, body = header(r)
    # First eight lines are website export metadata, not the historic text.
    div = ET.SubElement(body,Q('div'),{'type':'front','n':'front'})
    seen = []
    for line in lines[8:]:
        if not line.strip():
            continue
        if line.startswith('## '):
            heading = line[3:]
            prop = re.fullmatch(r'Proposition (\d+)\.',heading)
            book = re.fullmatch(r'BOOK (I|II|III|IV|V)\.',heading)
            if prop or book:
                n=(prop or book)[1]
                kind='proposition' if prop else 'book'
                seen.append(n)
                # Preserve the source's duplicated 75; a unique locator is not a correction.
                if seen.count(n)>1:
                    n += '-'+str(seen.count(n))
            else:
                n='section-'+str(len(body))
                kind='notes' if 'NOTES' in heading.upper() else 'front'
            div=ET.SubElement(body,Q('div'),{'type':kind,'n':n})
            ET.SubElement(div,Q('head')).text=heading
        elif line.strip():
            ET.SubElement(div,Q('p')).text=line
    if seen != r['units']:
        raise ValueError('changed section order')
    if r['parser']=='elements':
        for d in body.findall(Q('div')):
            if d.get('type')=='proposition':
                first=d.find(Q('p'))
                if first is None or not first.text.startswith('[Prop. '+d.get('n').split('-')[0]+'] '):
                    raise ValueError('incorrect proposition locus')
    if r['parser']=='alcibiades' and not any('EXTRACTED FROM THE MS.' in p.text
                for p in body.iter(Q('p'))):
        raise ValueError('missing extract statement')
    return ET.tostring(root, encoding='utf-8', xml_declaration=True)


def record(r):
    a,w,s=(r[k] for k in ('author_id','work_id','source_id'))
    if not all(re.fullmatch(r'[a-z0-9][a-z0-9-]*',v) for v in (a,w,s)):
        raise ValueError('unsafe catalogue key')
    sid=f'{a}/{w}/{s}'
    vid=r['language']+'-tei'
    path=f'authors/{sid}/{vid}.xml'
    shared=dict(licence=r['licence'],tier='A',credit=r['credit'],quality=r['quality'],notes=r['scope'])
    return dict(authors=dict(id=a,name=r['author'],works_path=f'authors/{a}/works'),
                works=dict(id=f'{a}/{w}',author=a,work=w,title=r['work_title'],directory=f'authors/{a}/works/{w}'),
                sources=dict(id=sid,author=a,work=w,source=s,title=r['title'],publisher=r['publisher'],
                    year=r['year'],url=r['source_url'],collection=PREFIX,
                    rights=dict(uri=r['rights_url'],evidence=r['rights_evidence']),**shared),
                variants=dict(id=f'{sid}/{vid}',author=a,work=w,source=s,variant=vid,path=path,
                    language=r['language'],format='xml',bytes=r['bytes'],sha256=r['sha256'],
                    source_url=r['source_url'],**shared))


def download(url):
    for attempt in range(3):
        try:
            with urllib.request.urlopen(urllib.request.Request(url,headers={'User-Agent':'CrispFolio historical text mirror/1.0'}),timeout=60) as res:
                return res.read(5_000_001)
        except urllib.error.HTTPError as e:
            if e.code not in (502,503,504) or attempt==2:
                raise
            time.sleep(2**attempt)


def prepare(reg, output, cache=None, record_pins=False):
    inputs={}
    rows=[]
    for r in reg['works']:
        source=reg['inputs'][r['input']]
        if r['input'] not in inputs:
            p=cache/source['filename'] if cache else None
            raw=p.read_bytes() if p and p.is_file() else download(source['url'])
            if len(raw)!=source['bytes'] or sha(raw)!=source['sha256']:
                raise ValueError('source changed: '+source['filename'])
            inputs[r['input']]=raw
        raw=inputs[r['input']]
        payload=wroot(r,raw) if r['parser']=='wroot' else taylor(r,raw)
        if record_pins:
            r.update(bytes=len(payload),sha256=sha(payload))
        if (len(payload),sha(payload))!=(r['bytes'],r['sha256']):
            raise ValueError('output pin mismatch: '+r['source_id'])
        row=record(r)
        p=output/row['variants']['path']
        p.parent.mkdir(parents=True,exist_ok=True)
        if p.exists() and p.read_bytes()!=payload:
            raise ValueError('local immutable payload collision')
        p.write_bytes(payload)
        rows.append(row)
    if len({r['variants']['id'] for r in rows})!=len(rows):
        raise ValueError('duplicate witnesses')
    if 'alignment' in reg:
        validate_links(reg, output)
    return rows


def validate_links(reg, output):
    def sections(source, work):
        r, = [r for r in reg['works'] if r['source_id']==source and r['work_id']==work]
        xml = ET.parse(output/record(r)['variants']['path'])
        vals=[d.get('n') for d in xml.iter(Q('div')) if d.get('type')=='proposition']
        if len(vals)!=len(set(vals)):
            raise ValueError('duplicate internal proposition locator')
        return {int(n) for n in vals if n.isdigit()}
    a=reg['alignment']
    e=a['elements']
    gr=sections(e['greek_source'],'elementatio-theologica-proclus')
    en=sections(e['english_source'],'elementatio-theologica-proclus')
    if set(e['propositions'])!=gr & en or e['lexical_verified']:
        raise ValueError('Elements alignment endpoints changed')
    ar=sections('bardenhewer-1882-wroot-ar','liber-de-causis')
    la=sections('bardenhewer-1882-wroot-la','liber-de-causis')
    if set(a['arabic_latin']['propositions'])!=ar & la:
        raise ValueError('Liber de causis alignment endpoints changed')
    for link in a['reception']['links']:
        if link['ldc'] not in ar & la or not set(link['primary']+link['compare'])<=gr:
            raise ValueError('reception link missing endpoint')


def restore(output, tables, registry=REGISTRY):
    audit=registry.read_bytes()
    rows=[record(r) for r in json.loads(audit)['works']]
    paths=[output/r['variants']['path'] for r in rows]
    audits=list((output/'audit').glob(PREFIX+'-*.json'))
    previous=output/'catalog'/'variants.jsonl'
    ids={r['variants']['id'] for r in rows}
    indexed=previous.is_file() and any(json.loads(x)['id'] in ids for x in previous.read_text().splitlines() if x.strip())
    if not audits and not any(p.exists() for p in paths) and not indexed:
        return 0
    if len(audits)!=1 or audits[0].name!=PREFIX+'-'+sha(audit)+'.json' or audits[0].read_bytes()!=audit:
        raise ValueError('missing or changed independent witness audit')
    for row,p in zip(rows,paths):
        v=row['variants']
        if not p.is_file() or (p.stat().st_size,sha(p.read_bytes()))!=(v['bytes'],v['sha256']):
            raise ValueError('missing or changed independent witness: '+str(p))
    merge(tables,{},rows)
    return len(rows)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--output',type=Path,required=True)
    p.add_argument('--cache',type=Path)
    p.add_argument('--publish',action='store_true')
    a=p.parse_args()
    audit=REGISTRY.read_bytes()
    rows=prepare(json.loads(audit),a.output,a.cache)
    print(f'Verified {len(rows)} witnesses, {sum(r["variants"]["bytes"] for r in rows)} bytes',flush=True)
    if a.publish:
        publish(a.output,rows,audit,audit_prefix=PREFIX,message='Independent historical Proclus and Liber de causis editions')


if __name__=='__main__':
    main()
