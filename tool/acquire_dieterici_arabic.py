#!/usr/bin/env python3
"""Recover Arabic e-texts of two exact Dieterici prints from Toronto IA OCR.

Use the existing provider OCR (page anchors and original word order). Public
historical editions and machine OCR only; never upload the PDFs themselves.
"""
from __future__ import annotations
import argparse
import gzip
import hashlib
from html.parser import HTMLParser
import json
from pathlib import Path
import re
from urllib.error import URLError
from urllib.parse import quote
from xml.etree import ElementTree as ET

from close_etext_gaps import PD, page_text, quality_gate, script_stats, sha, viable
from mirror_medieval_texts import fetch, storage_copy
from acquire_dieterici_farabi import publish_record

EDITIONS = (
    dict(identifier='philosophischeab00frbduoft', year='1890', leaves=180,
         work='philosophical-treatises', title='Philosophische Abhandlungen (Dieterici collection)',
         label='Philosophische Abhandlungen', call='AEO-2681'),
    dict(identifier='abhandlungdermus00frbduoft', year='1895', leaves=116,
         work='virtuous-city', title='The Virtuous City', label='Der Musterstaat', call='AEO-2671'),
)


class Hocr(HTMLParser):
    def __init__(self):
        super().__init__(convert_charrefs=True)
        self.stack, self.pages = [], []
        self.lines, self.words, self.word = None, None, None
        self.confidences, self.conf = [], None

    def handle_starttag(self, tag, attrs):
        if tag in {'br', 'img', 'meta', 'link', 'hr', 'input'}:
            return
        attrs = dict(attrs)
        classes = set(attrs.get('class', '').split())
        kind = None
        if 'ocr_page' in classes:
            self.lines, self.confidences, kind = [], [], 'page'
        elif 'ocr_line' in classes or 'ocrx_line' in classes:
            self.words, kind = [], 'line'
        elif 'ocrx_word' in classes:
            self.word, kind = [], 'word'
            m = re.search(r'\bx_wconf\s+(\d+)', attrs.get('title', ''))
            self.conf = int(m[1]) if m else None
        self.stack.append((tag, kind))

    def handle_data(self, data):
        if self.word is not None:
            self.word.append(data)

    def handle_endtag(self, tag):
        if not self.stack or self.stack[-1][0] != tag:
            return
        _, kind = self.stack.pop()
        if kind == 'word':
            word = ''.join(self.word).strip()
            if self.words is not None and word:
                self.words.append(word)
                if self.conf is not None:
                    self.confidences.append((self.conf, len(word)))
            self.word = None
        elif kind == 'line':
            if self.lines is not None and self.words:
                self.lines.append(' '.join(self.words))
            self.words = None
        elif kind == 'page':
            self.pages.append(('\n'.join(self.lines), self.confidences))
            self.lines = None


def pages_from(raw, name):
    if name.endswith('.gz'):
        raw = gzip.decompress(raw)
    if len(raw) > 160_000_000:
        raise ValueError('OCR markup exceeds bounded size')
    if 'hocr' in name:
        hocr = Hocr()
        hocr.feed(raw.decode('utf-8'))
        pairs = hocr.pages
    else:
        root = ET.fromstring(raw)
        pairs = [('\n'.join(' '.join((w.text or '').strip() for w in line.iter('WORD'))
                            for line in obj.iter('LINE')), []) for obj in root.iter('OBJECT')]
    result = []
    for i, (text, confs) in enumerate(pairs, 1):
        text = text.strip()
        stats = script_stats(text, 'ar')
        conf = round(sum(c*n for c,n in confs)/max(1,sum(n for _,n in confs)),1) if confs else None
        # Arabic-only pages can have title/running notes in Latin script; mixed
        # front matter remains honestly flagged. This is only machine screening.
        ok = viable(stats, 'ar', mixed=False) and (conf is None or conf >= 65)
        result.append(dict(page=i, method='upstream-ia-ocr', confidence=conf,
                           text=text, status='candidate' if ok else 'review', **stats))
    return result


def acquire(edition):
    identifier=edition['identifier']
    md=json.loads(fetch('https://archive.org/metadata/'+identifier,'archive.org'))
    item=md['metadata']
    rights=item.get('possible-copyright-status','')
    if (item.get('identifier') != identifier or str(item.get('date')) != edition['year']
            or str(item.get('call_number', item.get('call-number',''))) != edition['call']
            or 'toronto' not in str(item.get('contributor','')).lower()
            or '1903' not in str(item.get('creator',''))+str(item.get('associated-names',''))
            or rights != 'NOT_IN_COPYRIGHT'
            or str(item.get('access-restricted-item','false')).lower() not in ('false','0','none','')):
        raise ValueError(f'Exact item identity or copyright/access status changed: {identifier}')
    files=[f for f in md['files'] if 'hocr' in f.get('name','').lower() or f.get('name','').endswith('_djvu.xml')]
    # Prefer page-indexed hOCR, with confidence, over DJVU word boxes.
    candidates=[f for f in files if f.get('sha1') and not f.get('private')
                and 1000 < int(f.get('size',0)) <= 64_000_000 and
                (f['name'].endswith(('_hocr.html','_hocr.html.gz','_djvu.xml')))]
    candidates.sort(key=lambda f: ('hocr' not in f['name'],f['name']))
    if not candidates:
        raise ValueError('No verified public page OCR')
    f=candidates[0]
    url=f'https://archive.org/download/{identifier}/'+quote(f['name'],safe='')
    try:
        raw=fetch(url,'archive.org')
    except URLError:
        raw=storage_copy(md,identifier,f['name'])
    if len(raw)!=int(f['size']) or hashlib.sha1(raw).hexdigest()!=f['sha1']:
        raise ValueError('OCR payload digest changed')
    pages=pages_from(raw,f['name'])
    inventory = dict(ocr_leaves=len(pages), advertised_pages=edition['leaves'], excluded=[])
    if len(pages)!=edition['leaves']:
        # IA's catalogue page count may exclude covers or other non-access
        # leaves. Verify the provider's page-data inventory, do not guess.
        scan_files=[f for f in md['files'] if f.get('name')==identifier+'_scandata.xml'
                    and f.get('sha1') and not f.get('private')]
        if len(scan_files)!=1:
            raise ValueError('Missing exact scan page inventory')
        scan=scan_files[0]
        scan_url=f'https://archive.org/download/{identifier}/'+quote(scan['name'],safe='')
        try: scan_bytes=fetch(scan_url,'archive.org')
        except URLError: scan_bytes=storage_copy(md,identifier,scan['name'])
        if len(scan_bytes)!=int(scan['size']) or hashlib.sha1(scan_bytes).hexdigest()!=scan['sha1']:
            raise ValueError('Page inventory digest changed')
        scan_pages=ET.fromstring(scan_bytes).findall('.//pageData/page')
        accessible=[p for p in scan_pages if (p.findtext('addToAccessFormats') or '').lower()!='false']
        print('PAGE INVENTORY',identifier,'all',len(scan_pages),'accessible',len(accessible),'ocr',len(pages),
              'non-access',[(p.get('leafNum'),p.findtext('pageType')) for p in scan_pages if p not in accessible],flush=True)
        excluded=[p for p in scan_pages if p not in accessible]
        # Both exact items have two Delete leaves and four calibration cards.
        # The catalogue count excludes the Delete leaves; access formats also
        # omit the Color Card / White Card leaves. Verify the complete ordered
        # OCR inventory before dropping any explicitly non-access technical leaf.
        if (len(scan_pages)!=len(pages) or len(scan_pages)-sum(p.findtext('pageType')=='Delete' for p in excluded)!=edition['leaves']
                or any(p.findtext('pageType') not in {'Delete','Color Card','White Card'} for p in excluded)
                or [int(p.get('leafNum','-1')) for p in scan_pages]!=list(range(len(pages)))):
            raise ValueError(f'Catalogue page count {edition["leaves"]} cannot be reconciled with {len(pages)} OCR leaves')
        omit={int(p.get('leafNum'))+1 for p in excluded}
        inventory.update(scan_inventory_sha256=sha(scan_bytes),access_leaves=len(accessible),
                         excluded=[dict(scan_page=int(p.get('leafNum'))+1,type=p.findtext('pageType')) for p in excluded])
        pages=[p for p in pages if p['page'] not in omit]
    return raw,url,pages,inventory


def run(edition,args):
    raw,url,pages,inventory=acquire(edition)
    quality=quality_gate(pages,'ar')
    quality['scan_inventory']=inventory
    print('DIETERICI ARABIC', edition['year'],json.dumps(quality),flush=True)
    # Sample actual text, not just character statistics.
    good=[p for p in pages if p['status']=='candidate']
    for p in good[::max(1,len(good)//3)][:3]:
        print('SAMPLE',p['page'],p['text'][:600],flush=True)
    aid,wid,sid='al-farabi',edition['work'],'ia-'+edition['identifier']
    base=f'{aid}/{wid}/{sid}'
    source_url='https://archive.org/details/'+edition['identifier']
    credit=(f'Al-Fārābī, edited by Friedrich Dieterici (1821–1903), Leiden: E. J. Brill, {edition["year"]}. '
            'University of Toronto / Robarts Library digitization via Internet Archive; page-indexed unproofread provider machine OCR.')
    rights=dict(uri='https://creativecommons.org/publicdomain/mark/1.0/',evidence=source_url,
                basis='Exact item reports NOT_IN_COPYRIGHT; original 19th-century print edited by Dieterici (d. 1903); public machine OCR, not a modern critical edition.')
    text=page_text(pages).encode()
    author=dict(id=aid,name='Al-Farabi',works_path=f'authors/{aid}/works')
    work=dict(id=f'{aid}/{wid}',author=aid,work=wid,title=edition['title'],directory=f'authors/{aid}/works/{wid}')
    source=dict(id=base,author=aid,work=wid,source=sid,title=edition['label'],edition=f'Leiden: Brill, {edition["year"]} (Arabic, Dieterici)',year=edition['year'],publisher='E. J. Brill',licence=PD,credit=credit,url=source_url,download_url=url,rights=rights,quality='Unproofread machine transcription')
    variant=dict(id=base+'/ar-page-ocr',author=aid,work=wid,source=sid,variant='ar-page-ocr',path=f'authors/{aid}/works/{wid}/{sid}/ar-page-ocr.txt',format='txt',language='ar',licence=PD,credit=credit,bytes=len(text),sha256=sha(text),source_url=source_url,rights_basis=rights['basis'],source_payload_sha256=sha(raw),source_payload_url=url,quality=source['quality'],page_coverage=quality,notes=f'{len(quality["review_pages"])} scanned leaves flagged. Page labels are scan indices, not printed pagination; preserve front matter and editorial notes as transcribed.')
    record=dict(id=variant['id'],author=author,work=work,source=source,variant=variant)
    out=args.out/edition['year'];out.mkdir(parents=True,exist_ok=True)
    target=out/'ar-page-ocr.txt';target.write_bytes(text)
    audit=out/'receipt.json';audit.write_text(json.dumps(dict(record=record,pages=[{k:v for k,v in p.items() if k!='text'} for p in pages]),ensure_ascii=False,indent=2))
    if args.publish and quality['pass_gate']:
        publish_record(record,None,target,audit,out,'Add Arabic al-Farabi Dieterici '+edition['year']+' page-indexed e-text')
    else:
        print('HELD FOR REVIEW',edition['year'],flush=True)
    return quality['pass_gate']


def main():
    ap=argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--out',type=Path,default=Path('dieterici-arabic-report'))
    ap.add_argument('--publish',action='store_true')
    args=ap.parse_args()
    passed = 0
    for edition in EDITIONS:
        try: passed += run(edition,args)
        except (ValueError,URLError,ET.ParseError) as err:
            print('HELD',edition['year'],type(err).__name__,str(err),flush=True)
    if not passed:
        raise SystemExit('No editions passed screening; inspect the report.')

if __name__=='__main__':
    main()
