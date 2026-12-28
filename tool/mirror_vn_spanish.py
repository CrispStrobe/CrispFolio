#!/usr/bin/env python3
"""Independent, revision-pinned Azcárate Plato from Spanish Wikisource.

Only TEI reading text. The historical translation is PD, wiki contributions
retain CC BY-SA 4.0. No VN bytes or alignment, no automatic OCR, no facsimiles.
The exact main and transcluded page revisions are part of the receipt.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET

from mirror_dcgas_arabic import merge, publish

REGISTRY = Path(__file__).with_name('vn_spanish_works.json')
PREFIX = 'vn-spanish-wikisource'
API = 'https://es.wikisource.org/w/api.php'
RIGHTS = 'https://creativecommons.org/licenses/by-sa/4.0/'
LICENCE = 'CC-BY-SA-4.0'
NS = 'http://www.tei-c.org/ns/1.0'
Q = lambda tag: '{'+NS+'}'+tag
ET.register_namespace('', NS)


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def api(**kw):
    url=API+'?'+urllib.parse.urlencode(dict(format='json',formatversion=2,**kw))
    req=urllib.request.Request(url,headers={'User-Agent':'CrispFolio historical text mirror/1.0 (https://github.com/CrispStrobe/CrispFolio)'})
    with urllib.request.urlopen(req,timeout=90) as response:
        raw=response.read(12_000_001)
    if len(raw)>12_000_000:raise ValueError('oversize wiki response')
    return json.loads(raw)


def unpack(p):
    rev,=p['revisions']
    return dict(title=p['title'],revid=rev['revid'],timestamp=rev['timestamp'],
                content=rev['slots']['main']['content'])


def source_pin(p):
    return {k:p[k] for k in ('title','revid','timestamp')} | {'sha256':sha(p['content'].encode())}


def verify_pin(pin, p):
    if source_pin(p)!=pin:raise ValueError('wiki source revision mismatch: '+pin['title'])


def body(raw, *, page=False):
    """Recognize only reviewed presentation syntax, preserve in-line notes."""
    if page:
        quality=re.findall(r'<pagequality level="(\d)"',raw)
        if quality!=['3']:raise ValueError('Unexpected proofread status')
        raw=re.sub(r'<noinclude>.*?</noinclude>','',raw,flags=re.S|re.I)
        # One source page (Eutifrón, scan page 80) has an unclosed speaker template.
        raw=raw.replace('{{c|EUTIFRON.\n\nMuy bien.', 'EUTIFRON.\n\nMuy bien.')
        raw=re.sub(r'\{\{(?:c|t2)\|([^|{}]+)(?:\|clase=(?:dialogo|personajes))?\}\}',r'\n\n\1\n\n',raw,flags=re.I)
        raw=re.sub(r'\{\{línea\|[^{}]+\}\}|\{\{listaref\}\}','',raw,flags=re.I)
        raw=re.sub(r'\{\{corr\|([^{}|]+)\|([^{}|]+)\}\}',r'\1',raw,flags=re.I)
    else:
        matches=list(re.finditer(r'^\{\{encabezado\b[^{}]*\}\}',raw,flags=re.I))
        if len(matches)!=1:raise ValueError('Missing standalone header')
        head=matches[0][0]
        if 'Patricio de Azcárate Corral' not in head and 'Traducciones de Patricio de Azcárate Corral' not in raw:
            raise ValueError('Translator not attributed')
        raw=raw[matches[0].end():]
        raw=re.sub(r'<div style="background-color: white; text-indent: 1cm; font-family: Georgia, Arial">|</div>','',raw)
        raw=re.sub(r'\[\[(?:Categoría:[^\]]+|(?:el|en|fr):[^\]]+)\]\]','',raw)
    # Structured note markers survive the plain-text presentation transforms.
    notes=[]
    def note(m):
        text=m[1].strip()
        if not text:raise ValueError('Empty note')
        notes.append(text)
        return '\x01'+str(len(notes)-1)+'\x02'
    raw=re.sub(r'<ref>(.*?)</ref>',note,raw,flags=re.S)
    # Wiki italics and bold are presentation, not words.
    def clean(t):
        t=re.sub(r"'{2,5}",'',t)
        if any(x in t for x in ('{{','}}','[[',']]','<','>','\0')):
            raise ValueError('Unhandled wiki syntax: '+repr(t[:150]))
        return ' '.join(t.split())
    notes=[clean(x) for x in notes]
    paragraphs=[]
    for p in re.split(r'\n\s*\n',raw):
        t=clean(p)
        if not t:continue
        paragraphs.append([int(x[1:-1]) if x.startswith('\x01') else x
                           for x in re.split(r'(\x01\d+\x02)',t) if x])
    return paragraphs,notes


def parsed(r, pages):
    main=pages[r['main']['revid']]
    verify_pin(r['main'],main)
    if r['pages']:
        m=re.search(r'<pages index="([^"]+)" include=(\d+)-(\d+) header=1/>',main['content'])
        if not m or len(r['pages'])!=int(m[3])-int(m[2])+1:raise ValueError('Transclusion range changed')
        result=[]
        for i,pin in enumerate(r['pages'],int(m[2])):
            p=pages[pin['revid']];verify_pin(pin,p)
            if not p['title'].endswith(m[1]+'/'+str(i)):raise ValueError('Unexpected page title/order')
            para,notes=body(p['content'],page=True); result.append((str(i),para,notes))
        return result
    para,notes=body(main['content'])
    return [('1',para,notes)]


def canonical(sections):
    return json.dumps(sections,ensure_ascii=False,separators=(',',':')).encode()


def counts(sections):
    return dict(sections=len(sections),paragraphs=sum(len(p) for _,p,_ in sections),
                notes=sum(len(n) for _,_,n in sections),
                tokens=sum(len(re.findall(r'\w+',' '.join(t for p in ps for t in p if isinstance(t,str)))) for _,ps,_ in sections))


def record(r):
    a,w,s='plato',r['slug'],'azcarate-wikisource'
    ident=f'{a}/{w}/{s}'
    credit=r['credit'];scope=r['scope']
    common=dict(licence=LICENCE,tier='B',credit=credit,
                quality='historical-translation-review-required',notes=scope)
    source=dict(id=ident,author=a,work=w,source=s,title=r['title'],publisher='Wikisource (es)',
                year=r['volume_year'],url=r['source_url'],collection=PREFIX,
                rights={'url':RIGHTS,'basis':'PD historical translation; CC BY-SA 4.0 Wikisource contribution',
                        'main_revision':r['main'],'page_revisions':r['pages'],
                        'terms':'https://foundation.wikimedia.org/wiki/Policy:Terms_of_Use'},**common)
    variant=dict(id=ident+'/es-tei',author=a,work=w,source=s,variant='es-tei',
                 path=f'authors/{a}/works/{w}/{s}/es-tei.xml',language='es',format='xml',
                 bytes=r['bytes'],sha256=r['sha256'],source_url=r['source_url'],
                 sections=r['counts']['sections'],paragraphs=r['counts']['paragraphs'],**common)
    return dict(authors=dict(id=a,name='Plato',works_path='authors/plato/works'),
                works=dict(id=f'{a}/{w}',author=a,work=w,title=r['work_title'],directory=f'authors/{a}/works/{w}'),
                sources=source,variants=variant)


def tei(r, sections):
    root=ET.Element(Q('TEI'))
    f=ET.SubElement(ET.SubElement(root,Q('teiHeader')),Q('fileDesc'))
    title=ET.SubElement(f,Q('titleStmt'))
    ET.SubElement(title,Q('title')).text=r['title']
    ET.SubElement(title,Q('author')).text='Plato'
    resp=ET.SubElement(title,Q('respStmt'))
    ET.SubElement(resp,Q('resp')).text='Spanish translation'
    ET.SubElement(resp,Q('name')).text='Patricio de Azcárate Corral (1800–1886)'
    pub=ET.SubElement(f,Q('publicationStmt'))
    ET.SubElement(ET.SubElement(pub,Q('availability')),Q('licence'),{'target':RIGHTS}).text=LICENCE
    src=ET.SubElement(f,Q('sourceDesc'))
    ET.SubElement(src,Q('p')).text=r['credit']+' '+r['scope']
    for pin in [r['main'],*r['pages']]:
        ET.SubElement(src,Q('ref'),{'target':'https://es.wikisource.org/w/index.php?oldid='+str(pin['revid'])}).text=pin['title']
    txt=ET.SubElement(root,Q('text'),{'{http://www.w3.org/XML/1998/namespace}lang':'es'})
    target=ET.SubElement(txt,Q('body'))
    for n,paragraphs,notes in sections:
        div=ET.SubElement(target,Q('div'),{'type':'page' if r['pages'] else 'translation','n':n})
        for parts in paragraphs:
            pe=ET.SubElement(div,Q('p'));last=None
            for part in parts:
                if isinstance(part,int):
                    last=ET.SubElement(pe,Q('note'));last.text=notes[part]
                elif last is not None:last.tail=(last.tail or '')+part
                else:pe.text=(pe.text or '')+part
    return ET.tostring(root,encoding='utf-8',xml_declaration=True)


def fetch(reg):
    info=api(action='query',meta='siteinfo',siprop='rightsinfo')['query']['rightsinfo']
    if not info['url'].startswith(RIGHTS):raise ValueError('Site licence changed')
    pins=[p for r in reg['works'] for p in [r['main'],*r['pages']]]
    ids=[p['revid'] for p in pins]
    if len(ids)!=len(set(ids)):raise ValueError('Duplicate revision')
    pages={}
    for i in range(0,len(ids),30):
        response=api(action='query',revids='|'.join(map(str,ids[i:i+30])),prop='revisions',rvprop='ids|timestamp|content',rvslots='main')
        for p in response['query']['pages']:
            row=unpack(p);pages[row['revid']]=row
    if set(pages)!=set(ids):raise ValueError('Missing/unexpected revision')
    return pages


def prepare(reg,output,pages):
    rows=[]
    for r in reg['works']:
        if r['licence']!=LICENCE:raise ValueError('Unexpected licence')
        sections=parsed(r,pages)
        if counts(sections)!=r['counts'] or sha(canonical(sections))!=r['body_sha256']:raise ValueError('Text coverage changed')
        payload=tei(r,sections)
        if (len(payload),sha(payload))!=(r['bytes'],r['sha256']):raise ValueError('Payload pin mismatch')
        row=record(r);dest=output/row['variants']['path'];dest.parent.mkdir(parents=True,exist_ok=True)
        if dest.exists() and dest.read_bytes()!=payload:raise ValueError('Immutable payload collision')
        dest.write_bytes(payload);rows.append(row)
    if len({r['variants']['id'] for r in rows})!=len(rows):raise ValueError('Duplicate witness')
    return rows


def restore(output,tables,registry=REGISTRY):
    if not registry.exists():return 0
    raw=registry.read_bytes();rows=[record(r) for r in json.loads(raw)['works']]
    audit=output/'audit'/(PREFIX+'-'+sha(raw)+'.json')
    paths=[output/r['variants']['path'] for r in rows]
    prev=output/'catalog'/'variants.jsonl';ids={r['variants']['id'] for r in rows}
    indexed=prev.is_file() and any(json.loads(x)['id'] in ids for x in prev.read_text().splitlines() if x.strip())
    if not audit.exists() and not any(p.exists() for p in paths) and not indexed:return 0
    if not audit.is_file() or audit.read_bytes()!=raw:raise ValueError('Missing or changed Spanish source audit')
    for row,p in zip(rows,paths):
        v=row['variants']
        if not p.is_file() or (p.stat().st_size,sha(p.read_bytes()))!=(v['bytes'],v['sha256']):raise ValueError('Missing or changed Spanish witness')
    merge(tables,{},rows);return len(rows)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output',type=Path,required=True)
    parser.add_argument('--snapshot',type=Path)
    parser.add_argument('--publish',action='store_true')
    a=parser.parse_args();raw=REGISTRY.read_bytes();reg=json.loads(raw)
    pages={p['revid']:p for p in json.loads(a.snapshot.read_text())} if a.snapshot else fetch(reg)
    rows=prepare(reg,a.output,pages)
    print('Verified',len(rows),'Spanish historical witnesses',flush=True)
    if a.publish:publish(a.output,rows,raw,audit_prefix=PREFIX,message='Independent Azcárate Plato from Spanish Wikisource [VN-12; Tier B]')


if __name__=='__main__':main()
