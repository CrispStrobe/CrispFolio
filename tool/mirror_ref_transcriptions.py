"""Conservative text-only ingestion of ReF diplomatic reading-text excerpts."""
from __future__ import annotations

import argparse
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
from html.parser import HTMLParser
import hashlib
import json
from pathlib import Path
import re
from io import BytesIO
import time
import urllib.request
from xml.etree import ElementTree as ET

from mirror_medieval_priority import publish
from mirror_medieval_texts import REPO, snapshot

ROOT = 'https://linguistics.rub.de/ref/'
RIGHTS = 'https://creativecommons.org/licenses/by-sa/4.0/'
LICENCE = 'CC-BY-SA-4.0'
CREDIT = 'Wegera, Klaus-Peter; Solms, Hans-Joachim; Demske, Ulrike; Dipper, Stefanie (2021), Referenzkorpus Frühneuhochdeutsch (1350–1650), ISLRN 918-968-828-554-7; v1.0.1 diplomatic reading-text export; CC BY-SA 4.0.'
QUALITY = 'diplomatic-transcription-pdf-text-excerpt'
REGISTRY = Path(__file__).with_name('ref_transcriptions_audit.json')
PIN = Path(__file__).with_name('ref_transcriptions_published.json')
TEI = 'http://www.tei-c.org/ns/1.0'
XML = 'http://www.w3.org/XML/1998/namespace'
ET.register_namespace('', TEI)
AUTHORS = {
    'F004': ('johann-von-neumarkt', 'Johann von Neumarkt'),
    'F005': ('eberhard-mardach', 'Eberhard Mardach'),
    'F014': ('heinrich-vigilis-von-weissenburg', 'Heinrich Vigilis von Weißenburg'),
    'F032': ('stephan-fridolin', 'Stephan Fridolin'),
    'F061': ('matthias-faber', 'Matthias Faber'),
    'F064': ('rulman-merswin', 'Rulman Merswin'),
    'F065': ('heinrich-seuse', 'Heinrich Seuse'),
    'F071': ('johannes-pauli', 'Johannes Pauli'),
    'F079': ('thomas-murner', 'Thomas Murner'),
    'F080': ('martin-bucer', 'Martin Bucer'),
    'F089': ('nikolaus-schulmeister', 'Nikolaus Schulmeister'),
    'F091': ('hans-immer', 'Hans Immer'),
    'F145': ('eitelhans-langenmantel', 'Eitelhans Langenmantel'),
    'F259': ('anonymous', 'Anonymous'),
    'F268': ('johannes-tauler', 'Johannes Tauler'),
    'F271': ('martin-luther', 'Martin Luther'),
    'F274': ('paul-bachmann', 'Paul Bachmann'),
}


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def source_url(ident):
    return ROOT + 'pub/texts/' + ident + '_dipl.pdf'


def fetch(url):
    if not url.startswith((ROOT, f'https://huggingface.co/datasets/{REPO}/resolve/')):
        raise ValueError('unexpected URL')
    with urllib.request.urlopen(url, timeout=100) as response:
        return response.read()


class Licences(HTMLParser):
    def __init__(self):
        super().__init__()
        self.rights = set()

    def handle_starttag(self, tag, attrs):
        attrs = dict(attrs)
        if tag == 'a' and attrs.get('rel') == 'license':
            self.rights.add(attrs.get('href', '').replace('http:', 'https:').rstrip('/') + '/')


def check_rights(raw):
    page = Licences()
    page.feed(raw.decode('utf-8'))
    if page.rights != {RIGHTS}:
        raise ValueError('ReF grant missing or changed')


def extract_pdf(raw):
    if not raw.startswith(b'%PDF-'):
        raise ValueError('not a PDF')
    # Pin a pure-Python BSD-licensed extractor so local and CI text
    # hashes are reproducible without relying on distro Poppler versions.
    import pypdf
    if pypdf.__version__ != '6.21.4':
        raise ValueError('unsupported pypdf version')
    reader = pypdf.PdfReader(BytesIO(raw))
    return '\f'.join(page.extract_text(extraction_mode='layout') for page in reader.pages)



def clean(s):
    return ' '.join(s.split())


def parse(ident, text):
    # This is a born-digital reading-text PDF, not the folio image. Keep the
    # actual exported body, not the larger extent advertised in its metadata.
    pages = [p for p in text.split('\f') if p.strip()]
    first = clean(pages[0].splitlines()[0])
    m = re.fullmatch(re.escape(ident)+r':\s+(.+?)\s+Diplomatischer Lesetext\s*', first)
    if not m:
        raise ValueError('wrong source identity')
    title = clean(m[1])
    # Some metadata headers span two PDF pages. Remove only the known running
    # page labels, and retain every other line in order across page boundaries.
    lines = []
    flags = Counter()
    for page in pages:
        for line in page.splitlines():
            line = clean(line)
            if re.fullmatch(re.escape(ident)+r':\s+.+?\s+Diplomatischer Lesetext',line):
                flags['headers'] += 1
                continue
            if re.fullmatch(r'Referenzkorpus Frühneuhochdeutsch 1\.0\.1 \(https://linguistics\.rub.de/ref/\)\s+\d+',line):
                flags['footers'] += 1
                continue
            lines.append(line)
    if flags['footers'] != len(pages) or flags['headers'] != len(pages):
        raise ValueError('unexpected running header/footer count')
    if lines.count('+H') != 1 or lines.count('@H') != 1:
        raise ValueError('missing source header')
    start, stop = lines.index('+H'), lines.index('@H')
    if stop <= start:
        raise ValueError('source metadata order')
    metadata = {}
    key = None
    for line in lines[start+1:stop]:
        if field := re.match(r'^([a-zA-Z][a-zA-Z_\-]*):\s*(.*?)\s*$',line):
            key = field[1]
            metadata[key] = field[2]
        elif line and key:
            metadata[key] += ' ' + line
    if not metadata.get('text-author') or not metadata.get('library-shelfmark'):
        raise ValueError('missing author or holding')
    blocks = []
    marker = re.compile(r'^\s*('+re.escape(ident)+r'-\d[^\s]*)(?:\s+(.*))?$')
    for line in lines[stop+1:]:
        if not line:
            continue
        if match := marker.fullmatch(line):
            blocks.append([match[1], match[2] or ''])
            continue
        if not blocks:
            raise ValueError('unreferenced text before first marker')
        if re.search(re.escape(ident)+r'-\d',line):
            raise ValueError('embedded reference not parsed')
        blocks[-1][1] += ' ' + line
    blocks = [(ref, clean(value)) for ref,value in blocks]
    if not blocks or any(not value for _,value in blocks):
        raise ValueError('empty source reference block')
    return title, metadata, blocks, len(pages)


def element(parent, name, text=None, **attrs):
    child = ET.SubElement(parent, '{'+TEI+'}'+name, attrs)
    child.text = text
    return child


def audited(ident, raw, text):
    author_id, author = AUTHORS[ident]
    title, meta, blocks, pages = parse(ident,text)
    refs = Counter(ref for ref,_ in blocks)
    work = 'ref-' + ident.lower()
    source = 'ref-1-0-1'
    path = f'authors/{author_id}/works/{work}/{source}/de-tei.xml'
    notes = ('Diplomatic reading-text excerpt extracted from the project’s born-digital PDF text layer, not OCR; '
             f'actual export: {blocks[0][0]} to {blocks[-1][0]}, {len(blocks)} reference blocks in {pages} PDF pages. '
             'Not the complete corpus extent. Original spelling, signs and duplicate references retained; PDF layout whitespace collapsed, '
             'font mapping/diacritic extraction not manually proofread. No images, no linguistic annotations.')
    root = ET.Element('{'+TEI+'}TEI', {'{'+XML+'}id':ident, '{'+XML+'}lang':'de'})
    h = element(root,'teiHeader')
    fd = element(h,'fileDesc')
    ts = element(fd,'titleStmt')
    element(ts,'title',title+' (ReF excerpt)')
    element(ts,'author',author)
    resp = element(ts,'respStmt')
    element(resp,'resp','Source transcription and diplomatic reading-text export')
    element(resp,'name',CREDIT)
    ps = element(fd,'publicationStmt')
    element(ps,'publisher','CrispFolio, text-only TEI conversion')
    avail=element(ps,'availability')
    element(avail,'licence',LICENCE,target=RIGHTS)
    sd=element(fd,'sourceDesc')
    bib=element(sd,'bibl')
    element(bib,'title',meta.get('text',title))
    element(bib,'ref',source_url(ident),target=source_url(ident))
    for k,v in meta.items():
        element(bib,'note',v,type=k)
    element(bib,'note',notes,type='scope')
    enc=element(h,'encodingDesc')
    element(enc,'p','Source reference blocks remain in export order. Repeated n values retain an occurrence suffix in reader identifiers. No spell correction or expansion.')
    body=element(element(root,'text'),'body')
    seen = Counter()
    for i, (ref, value) in enumerate(blocks,1):
        seen[ref] += 1
        # A duplicate reference is separate source content; do not overwrite.
        unique = ref if seen[ref] == 1 else f'{ref}~{seen[ref]}'
        element(body,'p',value,n=unique,**{'{'+XML+'}id':f'{ident}-block-{i}'})
    tei = ET.tostring(root, encoding='utf-8', xml_declaration=True)
    row = dict(id=ident,author=author,author_id=author_id,title=title,work=work,source=source,
               path=path,source_url=ROOT+'corpus/details.html#'+ident,download_url=source_url(ident),
               licence=LICENCE,rights_uri=RIGHTS,tier='B',language='de',quality=QUALITY,credit=CREDIT,notes=notes,
               source_metadata=meta,source_pdf_bytes=len(raw),source_pdf_sha256=sha(raw),bytes=len(tei),sha256=sha(tei),
               blocks=len(blocks),duplicates=sum(v-1 for v in refs.values()),first=blocks[0][0],last=blocks[-1][0],pages=pages)
    return row,tei


def records(row, raw):
    a,w,s = (row[k] for k in ('author_id','work','source'))
    wid, sid = f'{a}/{w}', f'{a}/{w}/{s}'
    vid='de-tei'
    common=[dict(id=a,name=row['author'],works_path=f'authors/{a}/works'),
            dict(id=wid,author=a,work=w,title=row['title'],directory=f'authors/{a}/works/{w}'),
            dict(id=sid,author=a,work=w,source=s,title=f"{row['id']} · {row['source_metadata']['library-shelfmark']} (excerpt)",
                 publisher='Referenzkorpus Frühneuhochdeutsch',licence=LICENCE,credit=CREDIT,
                 url=row['source_url'],quality=QUALITY,notes=row['notes'],collection='ref-transcriptions',
                 rights=dict(uri=RIGHTS,evidence=ROOT+'access/index.html'))]
    variant=dict(id=f'{sid}/{vid}',author=a,work=w,source=s,variant=vid,path=row['path'],language='de',format='xml',
                 licence=LICENCE,tier='B',credit=CREDIT,bytes=len(raw),sha256=sha(raw),quality=QUALITY,
                 notes=row['notes'],source_url=row['download_url'],source_pdf_sha256=row['source_pdf_sha256'])
    return common,variant,raw


def acquire(cached, expected=None):
    check_rights((cached/'ref-access-index').read_bytes() if cached else fetch(ROOT+'access/index.html'))
    def one(ident):
        raw = (cached/f'{ident}.pdf').read_bytes() if cached else fetch(source_url(ident))
        row,tei = audited(ident,raw,extract_pdf(raw))
        if expected is not None and row != expected[ident]:
            raise ValueError('source or derived text changed: '+ident)
        print(ident,row['blocks'],row['bytes'],row['first'],row['last'],flush=True)
        return row,records(row,tei)
    with ThreadPoolExecutor(max_workers=4) as executor:
        result=list(executor.map(one,AUTHORS))
    return dict(schema=1,rights_evidence=ROOT+'access/index.html',editions=[row for row,_ in result]),[r for _,r in result]


def pin(revision, receipt_path, audit, rows):
    if not re.fullmatch(r'[0-9a-f]{40}',revision) or not re.fullmatch(r'audit/medieval_[0-9a-f]{64}\.json',receipt_path):
        raise ValueError('immutable revision and receipt required')
    def remote(path):
        return fetch(f'https://huggingface.co/datasets/{REPO}/resolve/{revision}/{path}')
    raw=remote(receipt_path)
    if receipt_path != 'audit/'+snapshot(raw) or json.loads(raw)!=dict(registry=audit,published=[v for _,v,_ in rows]):
        raise ValueError('receipt mismatch')
    def check(row):
        common,v,_=row
        data=remote(v['path'])
        if len(data)!=v['bytes'] or sha(data)!=v['sha256']:
            raise ValueError('remote payload mismatch: '+v['path'])
        print('Independently verified',v['path'],flush=True)
        return dict(v,reader_author=common[0]['name'],reader_title=common[1]['title'],
                    reader_edition=common[2]['title'],reader_source=common[2]['url'])
    with ThreadPoolExecutor(max_workers=4) as executor:
        files=list(executor.map(check,rows))
    return dict(revision=revision,receipt=receipt_path,files=files)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--cached',type=Path)
    p.add_argument('--audit',action='store_true')
    p.add_argument('--output',type=Path)
    p.add_argument('--publish',action='store_true')
    p.add_argument('--revision')
    p.add_argument('--receipt')
    args=p.parse_args()
    expected=None if args.audit else {e['id']:e for e in json.loads(REGISTRY.read_text())['editions']}
    audit,rows=acquire(args.cached,expected)
    if args.audit:
        REGISTRY.write_text(json.dumps(audit,ensure_ascii=False,indent=2)+'\n')
    if args.output:
        args.output.mkdir(parents=True,exist_ok=True)
        for e,(_,_,raw) in zip(audit['editions'],rows):
            (args.output/f"{e['id']}.xml").write_bytes(raw)
    if args.publish:
        from huggingface_hub.utils import HfHubHTTPError
        for i in range(4):
            try:
                revision=publish(rows,REGISTRY)
                break
            except HfHubHTTPError as exc:
                if i==3 or exc.response.status_code not in (409,412):
                    raise
                time.sleep(3*(i+1))
        receipt='audit/'+snapshot(json.dumps(dict(registry=audit,published=[v for _,v,_ in rows]),ensure_ascii=False,indent=2).encode())
        result=pin(revision,receipt,audit,rows)
        PIN.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
        print('Independent verification passed',len(result['files']),revision,receipt,flush=True)
    elif args.revision:
        result=pin(args.revision,args.receipt,audit,rows)
        PIN.write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')

if __name__=='__main__':
    main()
