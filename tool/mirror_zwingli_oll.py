"""Publish five historical texts from the PD 1901 Zwingli selection, not the modern introduction."""
from __future__ import annotations

import argparse
from collections import Counter
import json
from pathlib import Path
import re
import time
from io import BytesIO
from xml.etree import ElementTree as ET
import zipfile
import urllib.request

from mirror_medieval_priority import publish
from mirror_medieval_texts import snapshot
from mirror_ref_transcriptions import clean, element, sha, pin, TEI, XML

SOURCE = 'https://oll.libertyfund.org/titles/zwingli-selected-works-of-huldrich-zwingli'
DOWNLOAD = 'https://oll-resources.s3.us-east-2.amazonaws.com/oll3/store/titles/1682/zwingli-selected-works-of-huldrich-zwingli.epub'
REGISTRY = Path(__file__).with_name('zwingli_oll_audit.json')
PIN = Path(__file__).with_name('zwingli_oll_published.json')
RIGHTS = 'Public Domain'
LICENCE = 'LicenseRef-Public-Domain'
CREDIT = ('Online Library of Liberty, Liberty Fund; Selected Works of Huldrich Zwingli, '
          'ed. Samuel Macauley Jackson (University of Pennsylvania, 1901). German translations by Lawrence A. McLouth; '
          'Latin translations by Henry Preble and George W. Gilmore. Only 1901 text and notes; 1972 introduction excluded.')
X = '{http://www.w3.org/1999/xhtml}'
SPECS = {
    'lf0763_div_014': ('huldrych-zwingli', 'Huldrych Zwingli', 'letter-to-erasmus-fabricius-1522', 'Letter to Erasmus Fabricius (1522)'),
    'lf0763_div_016': ('swiss-preachers', 'Swiss preachers (including Huldrych Zwingli)', 'petition-to-bishop-of-constance-1522', 'Petition to the Bishop of Constance (1522)'),
    'lf0763_div_017': ('zurich-disputation', 'Zurich Disputation (including Huldrych Zwingli)', 'acts-zurich-disputation-1523', 'Acts of the Zurich Disputation (1523), including Zwingli’s Sixty-Seven Articles'),
    'lf0763_div_079': ('zurich-council', 'Zurich Council', 'ordinance-on-marriage', 'Ordinance on Marriage'),
    'lf0763_div_083': ('huldrych-zwingli', 'Huldrych Zwingli', 'refutation-of-the-baptists', 'Refutation of the Tricks of the Baptists'),
}


def plain(e):
    return clean(''.join(e.itertext()))


def append_text(e, text):
    if not text:
        return
    if len(e):
        e[-1].tail = (e[-1].tail or '') + text
    else:
        e.text = (e.text or '') + text


def roman(n):
    v=''
    for i, s in [(50,'L'),(40,'XL'),(10,'X'),(9,'IX'),(5,'V'),(4,'IV'),(1,'I')]:
        while n>=i:
            v+=s;n-=i
    return v


def extract(raw):
    with zipfile.ZipFile(BytesIO(raw)) as z:
        if z.read('mimetype')!=b'application/epub+zip':
            raise ValueError('not an EPUB')
        toc=z.read('toc.html')
        if not re.search(rb'<h3>Copyright:</h3>\s*<p\s*>The text is in the public domain\.</p>',toc):
            raise ValueError('missing source-specific PD declaration')
        src=z.read('Zwingli_0763.html')
    root=ET.fromstring(src)
    ids={e.get('id'):e for e in root.iter() if e.get('id')}
    if 'Text and Notes copyright 1901' not in plain(ids['Zwingli_0763_6']) or 'Introduction copyright © 1972' not in plain(ids['Zwingli_0763_6']):
        raise ValueError('unexpected edition rights')
    if 'First published 1901' not in plain(ids['Zwingli_0763_7']):
        raise ValueError('edition mismatch')
    section=ids['lf0763_div_013']
    chapters=[e for e in section if e.tag==X+'div']
    if [e.get('id') for e in chapters]!=list(SPECS):
        raise ValueError('unexpected edition chapter boundaries')
    rows=[]
    for chapter in chapters:
        sid=chapter.get('id')
        author_id,author,work,title=SPECS[sid]
        source='oll-jackson-1901'
        path=f'authors/{author_id}/works/{work}/{source}/en-tei.xml'
        url=SOURCE+'#'+sid
        notes=('Historical 1901 English translation; original EPUB chapter boundaries, paragraph IDs, headings, page marks and linked 1901 notes retained. '
               'No modern introduction (copyright 1972), publisher boilerplate or images. '
               'Collective and recorded proceedings are attributed to the actual issuing body or participants, not solely to Zwingli.')
        tei=ET.Element('{'+TEI+'}TEI', {'{'+XML+'}id':sid,'{'+XML+'}lang':'en'})
        h=element(tei,'teiHeader')
        fd=element(h,'fileDesc')
        ts=element(fd,'titleStmt')
        element(ts,'title',title);element(ts,'author',author)
        element(ts,'editor','Samuel Macauley Jackson')
        ps=element(fd,'publicationStmt')
        element(ps,'publisher','CrispFolio, text-only TEI conversion')
        av=element(ps,'availability')
        element(av,'licence','Public domain (historical 1901 text and notes)',target=SOURCE)
        sd=element(fd,'sourceDesc');bibl=element(sd,'bibl',CREDIT)
        element(bibl,'ref',DOWNLOAD,target=DOWNLOAD)
        element(bibl,'note',notes,type='scope')
        body=element(element(tei,'text'),'body')
        stats=Counter()
        articles=[]
        article_divs={f'lf0763_div_{n:03}' for n in range(58,79)}
        def inline(e, target):
            append_text(target,e.text)
            for child in e:
                cls=child.get('class') or ''
                if cls=='pb':
                    m=re.search(r'Page:\s*\[([^]]+)\]',plain(child))
                    if not m:raise ValueError('unexpected page marker')
                    element(target,'pb',n=m[1])
                    stats['pages']+=1
                elif child.tag==X+'a' and 'footnote-link' in cls:
                    href=child.get('href','')
                    if not href.startswith('#lf0763_footnote_nt_') or href[1:] not in ids:
                        raise ValueError('missing historical note')
                    note=ids[href[1:]]
                    if 'type-footnote' not in note.get('class',''):
                        raise ValueError('unexpected note content')
                    target_note=element(target,'note',n=plain(child),**{'{'+XML+'}id':href[1:]})
                    for p in note.findall(X+'p'):
                        element(target_note,'p',plain(p))
                    stats['linked_notes']+=1
                elif child.tag==X+'span':
                    # Keep formatting and source labels. Render inline spans as hi.
                    span=element(target,'hi',rend=cls or 'source-span')
                    inline(child,span)
                else:
                    # No figures, styles, remote resources, or unexpected node.
                    raise ValueError('unreviewed inline tag '+child.tag)
                append_text(target,child.tail)
        def walk(e, in_articles=False):
            if e.tag==X+'div':
                in_articles=in_articles or e.get('id') in article_divs
                if e.text and e.text.strip():
                    element(body,'p',clean(e.text),n=f'{sid}-extra-{stats["extra"]+1}')
                    stats['extra']+=1
                for c in e:
                    walk(c,in_articles)
                    if c.tail and c.tail.strip():
                        element(body,'p',clean(c.tail),n=f'{sid}-extra-{stats["extra"]+1}')
                        stats['extra']+=1
            elif e.tag in (X+'p',X+'h2'):
                ref=e.get('id')
                if not ref:raise ValueError('unlabelled block')
                if e.tag==X+'p' and in_articles:
                    m=re.match(r'^([IVXL]+)\.\s+',plain(e))
                    if m:
                        articles.append(m[1])
                        ref='article-'+str(len(articles))
                p=element(body,'p',n=ref,**{'{'+XML+'}id':e.get('id')})
                if e.tag==X+'h2':
                    p.set('rend','heading')
                inline(e,p)
                stats['paragraphs' if e.tag==X+'p' else 'headings']+=1
            elif e.tag==X+'span':
                if e.get('class')=='pb':
                    m=re.search(r'Page:\s*\[([^]]+)\]',plain(e))
                    if not m:raise ValueError('unexpected page marker')
                    element(body,'pb',n=m[1]);stats['pages']+=1
                elif plain(e):
                    p=element(body,'p',n=f'{sid}-extra-{stats["extra"]+1}')
                    inline(e,p);stats['extra']+=1
            else:
                raise ValueError('unreviewed source block '+e.tag)
        walk(chapter)
        if sid=='lf0763_div_017' and articles!=[roman(i) for i in range(1,68)]:
            raise ValueError('the 67 articles are not complete or sequential')
        if sid!='lf0763_div_017' and articles:
            raise ValueError('articles outside the source range')
        xml=ET.tostring(tei,encoding='utf-8',xml_declaration=True)
        row=dict(id=sid,author_id=author_id,author=author,work=work,title=title,source=source,path=path,
                 language='en',licence=LICENCE,tier='A',credit=CREDIT,notes=notes,
                 source_url=url,download_url=DOWNLOAD,bytes=len(xml),sha256=sha(xml),
                 source_epub_sha256=sha(raw),source_epub_bytes=len(raw),source_html_sha256=sha(src),
                 articles=len(articles),**dict(stats))
        wid=f'{author_id}/{work}';source_id=f'{wid}/{source}'
        common=[dict(id=author_id,name=author,works_path=f'authors/{author_id}/works'),
                dict(id=wid,author=author_id,work=work,title=title,directory=f'authors/{author_id}/works/{work}'),
                dict(id=source_id,author=author_id,work=work,source=source,title='1901 Jackson English translation',
                     publisher='Online Library of Liberty, Liberty Fund',licence=LICENCE,credit=CREDIT,url=url,
                     quality='historical-translation-etext',notes=notes,collection='zwingli-oll',
                     rights=dict(uri=SOURCE,evidence=SOURCE,
                                 statement='The text is in the public domain; EPUB toc.html. Text and Notes copyright 1901; excluded introduction copyright 1972.'))]
        variant=dict(id=f'{source_id}/en-tei',author=author_id,work=work,source=source,variant='en-tei',
                     path=path,language='en',format='xml',licence=LICENCE,tier='A',credit=CREDIT,
                     bytes=len(xml),sha256=sha(xml),quality='historical-translation-etext',notes=notes,
                     source_url=DOWNLOAD,source_epub_sha256=sha(raw))
        rows.append((row,(common,variant,xml)))
    return dict(schema=1,rights_evidence=SOURCE,editions=[row for row,_ in rows]),[r for _,r in rows]


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--cached',type=Path)
    parser.add_argument('--audit',action='store_true')
    parser.add_argument('--output',type=Path)
    parser.add_argument('--publish',action='store_true')
    parser.add_argument('--revision')
    parser.add_argument('--receipt')
    args=parser.parse_args()
    if args.cached:
        raw=args.cached.read_bytes()
    else:
        with urllib.request.urlopen(DOWNLOAD,timeout=100) as response:
            raw=response.read()
    audit,rows=extract(raw)
    if args.audit:
        REGISTRY.write_text(json.dumps(audit,ensure_ascii=False,indent=2)+'\n')
    elif json.loads(REGISTRY.read_text())!=audit:
        raise ValueError('unreviewed changed EPUB or derivative')
    for e in audit['editions']:
        print(e['title'],e['paragraphs'],e['articles'],e['sha256'],flush=True)
    if args.output:
        args.output.mkdir(parents=True,exist_ok=True)
        for e,(_,_,xml) in zip(audit['editions'],rows):
            (args.output/f"{e['id']}.xml").write_bytes(xml)
    if args.publish:
        from huggingface_hub.utils import HfHubHTTPError
        for i in range(4):
            try:
                revision=publish(rows,REGISTRY);break
            except HfHubHTTPError as exc:
                if i==3 or exc.response.status_code not in (409,412):raise
                time.sleep(3*(i+1))
        receipt='audit/'+snapshot(json.dumps(dict(registry=audit,published=[v for _,v,_ in rows]),ensure_ascii=False,indent=2).encode())
        result=pin(revision,receipt,audit,rows)
        PIN.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
        print('Independent verification passed',len(result['files']),revision,receipt,flush=True)
    elif args.revision:
        result=pin(args.revision,args.receipt,audit,rows)
        PIN.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')

if __name__=='__main__':main()
