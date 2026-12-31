#!/usr/bin/env python3
"""Independent historical translations for VN gaps; no VN API or text reuse."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import urllib.request
import xml.etree.ElementTree as ET

from mirror_dcgas_arabic import merge, publish

REGISTRY = Path(__file__).with_name('vn_replacements.json')
PREFIX = 'vn-independent-replacements'
NS = 'http://www.tei-c.org/ns/1.0'
Q = lambda tag: '{'+NS+'}'+tag
ET.register_namespace('', NS)


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def _parse_stdlib_html(raw):
    from html.parser import HTMLParser

    class _Node:
        def __init__(self, tag, attrs):
            self.tag = tag
            self.attrs = dict(attrs)
            self.children = []
            self.parts = []

        def get(self, key, default=None):
            return self.attrs.get(key, default)

        def text_content(self):
            return ''.join(p if isinstance(p, str) else p.text_content() for p in self.parts)

        def __len__(self):
            return len(self.children)

        def __iter__(self):
            return iter(self.children)

    VOID = {'area', 'base', 'br', 'col', 'embed', 'hr', 'img', 'input', 'link', 'meta', 'param', 'source', 'track', 'wbr'}

    class _Parser(HTMLParser):
        def __init__(self):
            super().__init__(convert_charrefs=True)
            self.root = _Node('#root', ())
            self.stack = [self.root]

        def handle_starttag(self, tag, attrs):
            node = _Node(tag.lower(), attrs)
            self.stack[-1].children.append(node)
            self.stack[-1].parts.append(node)
            if node.tag not in VOID:
                self.stack.append(node)

        def handle_startendtag(self, tag, attrs):
            node = _Node(tag.lower(), attrs)
            self.stack[-1].children.append(node)
            self.stack[-1].parts.append(node)

        def handle_endtag(self, tag):
            tag = tag.lower()
            for i in range(len(self.stack) - 1, 0, -1):
                if self.stack[i].tag == tag:
                    del self.stack[i:]
                    break

        def handle_data(self, data):
            self.stack[-1].parts.append(data)

    parser = _Parser()
    parser.feed(raw.decode('utf-8'))
    parser.close()

    def walk(node):
        for child in node.children:
            yield child
            yield from walk(child)

    nodes = list(walk(parser.root))
    sources = [' '.join(n.text_content().split()) for n in nodes if n.tag == 'div' and n.get('class') == 'source']
    parts = [n for n in nodes if n.get('id') == 'body-en']
    return sources, parts


def extract(raw):
    """Only historical English body; omit website UI, Latin and added numbering."""
    try:
        from lxml import html
        document = html.fromstring(raw, parser=html.HTMLParser(no_network=True, encoding="utf-8"))
        sources = [' '.join(x.text_content().split()) for x in document.xpath('//div[@class="source"]')]
        parts = document.xpath('//*[@id="body-en"]')
    except ModuleNotFoundError:
        sources, parts = _parse_stdlib_html(raw)
    if not any("Thomas Davidson, 'The Soul's Progress in God', Journal of Speculative Philosophy vol. 21 no. 3 (July 1887), pp. 288-325, public domain" in s for s in sources):
        raise ValueError('Historical edition declaration changed')
    if 'Status: not stated · License: Public domain' not in sources:
        raise ValueError('Public domain grant changed')
    if len(parts) != 1:
        raise ValueError('Missing or duplicate English body')
    sections = []
    for element in parts[0]:
        if element.tag == 'details':
            continue
        if element.tag == 'h2':
            expected = 'en-s'+str(len(sections)+1)
            if element.get('id') != expected:
                raise ValueError('Changed section order')
            sections.append([])
        elif element.tag == 'p':
            if not sections or len(element):
                raise ValueError('Unexpected English paragraph or embedded content')
            text = ' '.join(element.text_content().split())
            match = re.fullmatch(r'(\d+)\. (.+)', text)
            if not match or int(match[1]) != len(sections[-1])+1:
                raise ValueError('Unexpected editorial numbering')
            sections[-1].append(match[2])
        else:
            raise ValueError('Unexpected English body element')
    return sections


def canonical(sections):
    return json.dumps(sections, ensure_ascii=False, separators=(',', ':')).encode()


def tei(r, sections):
    root=ET.Element(Q('TEI'))
    f=ET.SubElement(ET.SubElement(root,Q('teiHeader')),Q('fileDesc'))
    title=ET.SubElement(f,Q('titleStmt'))
    ET.SubElement(title,Q('title')).text=r['title']
    ET.SubElement(title,Q('author')).text=r['author']
    resp=ET.SubElement(title,Q('respStmt'))
    ET.SubElement(resp,Q('resp')).text='English translation'
    ET.SubElement(resp,Q('name')).text=r['translator']
    pub=ET.SubElement(f,Q('publicationStmt'))
    ET.SubElement(ET.SubElement(pub,Q('availability')),Q('licence'),{'target':r['rights_url']}).text=r['licence']
    src=ET.SubElement(f,Q('sourceDesc'))
    ET.SubElement(src,Q('p')).text=r['credit']+' '+r['source_url']+' '+r['scope']
    body=ET.SubElement(ET.SubElement(root,Q('text'),{'{http://www.w3.org/XML/1998/namespace}lang':'en'}),Q('body'))
    for i, paragraphs in enumerate(sections):
        kind='prologue' if not i else 'chapter'
        div=ET.SubElement(body,Q('div'),{'type':kind,'n':str(i)})
        ET.SubElement(div,Q('head')).text='Prologue' if not i else f'Chapter {i}'
        for paragraph in paragraphs:
            ET.SubElement(div,Q('p')).text=paragraph
    return ET.tostring(root, encoding='utf-8', xml_declaration=True)


def record(r):
    a,w,s=(r[k] for k in ('author_id','work_id','source_id'))
    if not all(re.fullmatch(r'[a-z0-9][a-z0-9-]*',v) for v in (a,w,s)):
        raise ValueError('Invalid catalogue identity')
    sid=f'{a}/{w}/{s}'
    shared=dict(licence=r['licence'],tier='A',credit=r['credit'],quality=r['quality'],notes=r['scope'])
    source=dict(id=sid,author=a,work=w,source=s,title=r['title'],publisher='Ad Fontes Library (historical body only)',
                year=r['year'],url=r['source_url'],collection=PREFIX,
                rights={'uri':r['rights_url'],'evidence':r['rights_evidence']},**shared)
    variant=dict(id=sid+'/en-tei',author=a,work=w,source=s,variant='en-tei',path=f'authors/{a}/works/{w}/{s}/en-tei.xml',
                 language='en',format='xml',bytes=r['bytes'],sha256=r['sha256'],source_url=r['source_url'],**shared)
    return dict(authors=dict(id=a,name=r['author'],works_path=f'authors/{a}/works'),
                works=dict(id=f'{a}/{w}',author=a,work=w,title=r['work_title'],directory=f'authors/{a}/works/{w}'),
                sources=source,variants=variant)


def prepare(registry, output, cache=None):
    rows=[]
    for r in registry['works']:
        if r['parser']!='adfontes-davidson-1887' or r['licence']!='LicenseRef-Public-Domain':
            raise ValueError('Unreviewed parser or rights')
        if cache:
            raw=(cache/r['filename']).read_bytes()
        else:
            req=urllib.request.Request(r['source_url'],headers={'User-Agent':'CrispFolio historical text mirror/1.0'})
            with urllib.request.urlopen(req,timeout=60) as response:
                raw=response.read(2_000_001)
            if len(raw)>2_000_000:raise ValueError('HTML exceeds bound')
        sections=extract(raw)
        if [len(s) for s in sections]!=r['paragraph_counts'] or sha(canonical(sections))!=r['body_sha256']:
            raise ValueError('Independent text changed')
        payload=tei(r,sections)
        if (len(payload),sha(payload))!=(r['bytes'],r['sha256']):
            raise ValueError('TEI pin differs')
        row=record(r);dest=output/row['variants']['path']
        dest.parent.mkdir(parents=True,exist_ok=True)
        if dest.exists() and dest.read_bytes()!=payload:raise ValueError('Immutable payload collision')
        dest.write_bytes(payload);rows.append(row)
    if len({r['variants']['id'] for r in rows})!=len(rows):raise ValueError('Duplicate witness')
    return rows


def restore(output, tables, registry=REGISTRY):
    audit=registry.read_bytes()
    rows=[record(r) for r in json.loads(audit)['works']]
    paths=[output/r['variants']['path'] for r in rows]
    audits=list((output/'audit').glob(PREFIX+'-*.json'))
    previous=output/'catalog'/'variants.jsonl'
    ids={r['variants']['id'] for r in rows}
    indexed=previous.is_file() and any(json.loads(x)['id'] in ids for x in previous.read_text().splitlines() if x.strip())
    if not audits and not any(p.exists() for p in paths) and not indexed:return 0
    if len(audits)!=1 or audits[0].name!=PREFIX+'-'+sha(audit)+'.json' or audits[0].read_bytes()!=audit:
        raise ValueError('Missing or changed independent replacement audit')
    for row,p in zip(rows,paths):
        v=row['variants']
        if not p.is_file() or (p.stat().st_size,sha(p.read_bytes()))!=(v['bytes'],v['sha256']):
            raise ValueError('Missing or changed independent replacement')
    merge(tables,{},rows)
    return len(rows)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--output',type=Path,required=True)
    parser.add_argument('--cache',type=Path)
    parser.add_argument('--publish',action='store_true')
    a=parser.parse_args();audit=REGISTRY.read_bytes()
    rows=prepare(json.loads(audit),a.output,a.cache)
    print('Verified',len(rows),'historical witnesses;',sum(r['variants']['bytes'] for r in rows),'bytes',flush=True)
    if a.publish:publish(a.output,rows,audit,audit_prefix=PREFIX,message='Independent historical English Bonaventure: Davidson 1887')


if __name__=='__main__':main()
