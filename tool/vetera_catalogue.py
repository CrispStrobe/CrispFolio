#!/usr/bin/env python3
"""Inventory language-specific Vetera Novis TEI exports, with fail-closed rights.

Discovery and staging are deliberately separate from publication. Read the
public export endpoint serially; stop on explicit access/rate limits. Nothing
is registered until a reviewed receipt and immutable HF readback exist.
"""
from __future__ import annotations

import argparse
import collections
import hashlib
import json
from pathlib import Path
import re
import ssl
import time
import urllib.error
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET

HERE = Path(__file__).resolve().parent
API = 'https://api.scholathomistica.com/api/works'
SITE = 'https://veteranovis.org'
NS = '{http://www.tei-c.org/ns/1.0}'
ID = '{http://www.w3.org/XML/1998/namespace}id'
LANG = '{http://www.w3.org/XML/1998/namespace}lang'
MAX_BYTES = 24_000_000
RIGHTS = {'public_domain': 'LicenseRef-Public-Domain', 'CC0-1.0': 'CC0-1.0',
          'CC-BY-4.0': 'CC-BY-4.0', 'CC-BY-SA-4.0': 'CC-BY-SA-4.0',
          'CC-BY-NC-4.0': 'CC-BY-NC-4.0', 'CC-BY-NC-SA-4.0': 'CC-BY-NC-SA-4.0'}
URLS = {'CC0-1.0': 'https://creativecommons.org/publicdomain/zero/1.0/'}
URLS.update({k: 'https://creativecommons.org/licenses/' + k[3:-4].lower() + '/4.0/'
             for k in RIGHTS if k.startswith('CC-BY')})
OPEN_STATUS = {'public_domain', 'mixed_open', 'own_contribution', 'open_license'}
SAFE = re.compile(r'[a-z0-9][a-z0-9-]*\Z')
PRIORITY = re.compile(r'cajetan|soto|b[aá]ñez|su[aá]rez|molina|scotus|bonaventure|billuart|salmantic|cusa|eckhart|ferrar|john of st|anselm', re.I)


def digest(raw):
    return hashlib.sha256(raw).hexdigest()


def text(el):
    return ' '.join(''.join(el.itertext()).split()) if el is not None else ''


def slug(value):
    if not isinstance(value, str) or not SAFE.fullmatch(value):
        raise ValueError('unsafe catalogue identity')
    return value


def dump(path, obj):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(obj, ensure_ascii=False, indent=2) + '\n', encoding='utf-8')


def fetch(url, ca=None):
    if urllib.parse.urlsplit(url).hostname != 'api.scholathomistica.com':
        raise ValueError('unexpected host')
    context = ssl.create_default_context(cafile=ca) if ca else None
    request = urllib.request.Request(url, headers={'User-Agent': 'CrispFolio-mirror/1.0 (https://github.com/CrispStrobe/CrispFolio)'})
    with urllib.request.urlopen(request, timeout=90, context=context) as response:
        if urllib.parse.urlsplit(response.url).hostname != 'api.scholathomistica.com':
            raise ValueError('unexpected redirect')
        raw = response.read(MAX_BYTES + 1)
    if len(raw) > MAX_BYTES:
        raise ValueError('oversize response')
    return raw


def key(row):
    return row['slug'], row['language']


def catalogue(raw, original, paired):
    """Inventory *all* listed languages, not a blanket grant from work metadata."""
    works = json.loads(raw)
    if not isinstance(works, list) or not works:
        raise ValueError('empty or invalid catalogue')
    old = {key(w): w for w in original['works']}
    new = {key(w): w for w in paired['works']}
    author_ids = {w['author']: w['author_id'] for w in original['works'] + paired['works']}
    rows = []
    seen = set()
    for w in works:
        wid = slug(w['slug'])
        author = w['author']['name']
        aid = slug(author_ids.get(author, w['author']['slug']))
        original_lang = slug(w['original_language'])
        for lang in w['available_languages']:
            ident = (wid, slug(lang))
            if ident in seen:
                raise ValueError('duplicate catalogue language: ' + str(ident))
            seen.add(ident)
            status = ('existing-paired' if ident in new else 'existing-original' if ident in old else
                      'incomplete' if not w['is_complete'] else
                      'rights-review' if (w['source_rights_status'] not in OPEN_STATUS or
                          (w['author'].get('death_year') or 0)>1956 or
                          (w['source_rights_status']=='own_contribution' and w['contribution_license']=='mixed')) else 'candidate')
            rows.append(dict(slug=wid, language=lang, original_language=original_lang,
                             author=author, author_id=aid, author_death=w['author'].get('death_year'),
                             title=w['title'], complete=w['is_complete'], work_rights=w['source_rights_status'],
                             work_contribution=w['contribution_license'], parallel_paragraphs=w['align_parallel_paragraphs'],
                             language_added=w.get('language_added_at', {}).get(lang), status=status,
                             work_url=SITE + '/works/' + wid))
    return sorted(rows, key=lambda x: (x['status'] != 'candidate', not bool(PRIORITY.search(x['author'])), x['language'] != x['original_language'], x['author'], x['slug'], x['language']))


def parse_export(row, raw):
    """Identify per-language sources and retain every source's rights/credit.

    Return metadata even for rights holds. Fail on missing/duplicate section
    IDs, unresolved references, wrong language/edition or undeclared sources.
    No public-domain judgement is made simply from age of the ancient author.
    """
    if not raw or len(raw)>MAX_BYTES or re.search(rb'<!\s*(?:DOCTYPE|ENTITY)', raw, re.I):
        raise ValueError('unsafe or oversized TEI')
    root = ET.fromstring(raw)
    if root.tag != NS+'TEI' or root.get(LANG) != row['language']:
        raise ValueError('not the requested language TEI')
    h = root.find(NS+'teiHeader')
    b = root.find(NS+'text/'+NS+'body')
    if h is None or b is None:
        raise ValueError('missing TEI header or body')
    fd = h.find(NS+'fileDesc')
    pub = fd.find(NS+'publicationStmt')
    if (text(pub.find(NS+'publisher')) != 'Vetera Novis' or
        text(pub.find(NS+"idno[@type='slug']")) != row['slug'] or
        text(fd.find(NS+'titleStmt/'+NS+'author')) != row['author']):
        raise ValueError('wrong work or author')
    langs = [l.get('ident') for l in h.findall('.//'+NS+'langUsage/'+NS+'language')]
    if langs != [row['language']]:
        raise ValueError('unexpected language declaration')
    sources = {}
    holds = []
    for s in fd.findall(NS+'sourceDesc/'+NS+'listBibl/'+NS+'bibl'):
        sid = s.get(ID)
        if not sid or sid in sources:
            raise ValueError('missing/duplicate bibliography ID')
        avail = s.find(NS+'availability')
        lic = avail.find(NS+'licence') if avail is not None else None
        code = text(lic)
        uri = lic.get('target') if lic is not None else None
        basis = avail.get('n') if avail is not None else None
        ptr = s.find(NS+'ptr')
        url = ptr.get('target') if ptr is not None else None
        credit = text(s.find(NS+"note[@type='attribution']"))
        info = dict(id=sid,title=text(s.find(NS+'title')),url=url,licence_code=code,licence_url=uri,
                    basis=basis,credit=credit)
        sources[sid] = info
        if code not in RIGHTS or (code in URLS and uri != URLS[code] and not (code=='CC0-1.0' and uri is None and basis=='own_contribution')):
            holds.append('unrecognized source licence: '+sid+' '+code)
        if basis not in {'public_domain_life_70','public_domain_edition','public_domain','own_contribution','open_license'}:
            holds.append('unverified rights basis: '+sid+' '+str(basis))
        if not credit or not url or not url.startswith(('https://','http://')) or not info['title']:
            holds.append('missing explicit attribution/source: '+sid)
        if code == 'public_domain' and basis not in {'public_domain_life_70','public_domain_edition','public_domain'}:
            holds.append('public-domain basis not explicit: '+sid)
        if code == 'public_domain' and not re.search(r'\b(?:1[4-9]\d\d|20[012]\d)\b', credit+' '+info['title']):
            holds.append('review undated public-domain edition: '+sid)
        if re.search(r'\b(?:permission|read.only|all rights reserved|research.only|no derivatives)\b',credit,re.I):
            holds.append('possible limited permission: '+sid)
        if re.search(r'\b(?:additions?|supplements?|brackets?|omits?|omissions?|leaves? out)\b',credit,re.I):
            holds.append('review scope of modern additions: '+sid)
    if not sources:
        raise ValueError('no language-specific bibliography')
    sections, usage = {}, collections.Counter()
    for parent in b.iter(NS+'div'):
        for el in parent:
            if el.tag!=NS+'div' or el.get('type') not in ('edition','translation'):
                continue
            sid = parent.get(ID)
            source = el.get('source','').split()
            if not sid or not re.fullmatch(r'section-\d+',sid) or sid in sections or el.get(LANG)!=row['language'] or not text(el):
                raise ValueError('invalid, duplicate or empty language section')
            if not source or any(not ref.startswith('#') or ref[1:] not in sources for ref in source):
                raise ValueError('section source not identified: '+sid)
            usage.update(ref[1:] for ref in source)
            sections[sid]=len(list(el.iter(NS+'p')))
    if not sections:
        raise ValueError('no readable sections')
    # An unreferenced bibliography may still describe additional matter, so
    # keep all evidence and conservatively hold if a grant is missing.
    codes = {s['licence_code'] for s in sources.values()}
    effective = RIGHTS.get(next(iter(codes))) if len(codes)==1 else None
    # A mixed translation needs its own audited grant map. Discovery never
    # supplies one. Bind the review to the entire TEI (including credits and
    # source pointers) after the publisher normalizes the export date.
    review = row.get('component_review')
    if review is not None:
        actual = {sid: [src['licence_code'], usage[sid]] for sid, src in sources.items()}
        if (holds or codes not in ({'CC0-1.0', 'CC-BY-4.0'}, {'public_domain', 'CC-BY-4.0'}) or
                row['language'] == row['original_language'] or
                set(usage) != set(sources) or sum(usage.values()) != len(sections) or
                review.get('sha256') != digest(raw) or review.get('components') != actual or
                set(review.get('scope', {})) != codes or
                not all(isinstance(s, str) and s.strip() for s in review['scope'].values())):
            raise ValueError('mixed translation differs from its reviewed components')
        # Combined offer requires attribution. Individual grants stay intact.
        effective = 'CC-BY-4.0'
    elif len(codes)!=1:
        holds.append('mixed component licences require individual review')
    if row['author_death'] is not None and row['author_death']>1956 and any(s['basis'].startswith('public_domain') for s in sources.values() if s['basis']):
        holds.append('recent author: review jurisdiction-specific public domain')
    # An open licence can also identify an AI-assisted working translation.
    working = review is not None or any(
        s['basis']=='own_contribution' or
        re.search(r'\bAI[- ](?:assisted|generated|agent)\b', s['title']+' '+s['credit'], re.I)
        for s in sources.values())
    quality = ('provisional-ai-translation' if row['language']!=row['original_language'] and working else
               'historical-translation-review-required' if row['language']!=row['original_language'] else
               'digital-edition-review-required')
    if review and 'public_domain' in codes:
        quality = 'mixed-translation-review-required'
    return dict(bytes=len(raw), sha256=digest(raw), language=row['language'], sources=list(sources.values()),
                publication_date=pub.find(NS+'date').get('when') if pub.find(NS+'date') is not None else None,
                contribution_notice=text(pub.find(NS+"availability/"+NS+"licence[@n='contributions']")),
                source_rights=text(pub.find(NS+'availability/'+NS+'p')), section_ids=list(sections),
                section_count=len(sections), paragraphs=sum(sections.values()), quality=quality,
                licence=effective, holds=sorted(set(holds)), commercial_training_candidate=False)


def review_queue(rows, prior, progress):
    """Only uninspected editions. Never retry a denial from an earlier run.

    A fresh snapshot cannot restore a permission or resolve a rights hold.
    Skip by language as an English grant says nothing about another edition.
    """
    from vn_legacy_holds import held
    reviewed = {key(r) for r in prior['rows']
                if r.get('inspection') or r['status'] != 'candidate'}
    for row in rows:
        identity = key(row)
        if (row['status'] == 'candidate' and not held(row) and
                identity not in reviewed and identity not in progress):
            yield row


def run(args):
    out=args.output
    raw=args.catalogue.read_bytes() if args.catalogue else fetch(API,args.ca)
    rows=catalogue(raw,json.loads((HERE/'vetera_novis_works.json').read_text()),
                   json.loads((HERE/'vetera_commentaries.json').read_text()))
    dump(out/'inventory.json',{'catalogue_sha256':digest(raw),'rows':rows})
    print('Catalogue',len({r['slug'] for r in rows}),'works;',dict(collections.Counter(r['status'] for r in rows)),flush=True)
    if not args.acquire:return
    progress=out/'receipts.jsonl';existing={}
    if progress.exists():
        for line in progress.read_text().splitlines():
            r=json.loads(line);existing[key(r)]=r
    count=0
    prior=json.loads((HERE/'vetera_library_inventory.json').read_bytes())
    for row in review_queue(rows, prior, existing):
        if args.limit and count>=args.limit:break
        dest=out/'exports'/f"{row['slug']}.{row['language']}.xml"
        try:
            url=API+'/'+row['slug']+'/export?format=tei&languages='+row['language']
            raw=dest.read_bytes() if dest.exists() else fetch(url,args.ca)
            meta=parse_export(row,raw)
            dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(raw)
            receipt={**row,'metadata':meta,'state':'hold' if meta['holds'] else 'reviewable'}
        except urllib.error.HTTPError as e:
            if e.code in (429,503):
                print('Stopped on upstream HTTP',e.code,row['slug'],flush=True);break
            receipt={**row,'state':'access-denied' if e.code in (401,403) else 'export-error',
                     'error':f'HTTP {e.code}'}
        except (ValueError,ET.ParseError,AttributeError) as e:
            receipt={**row,'state':'export-error','error':str(e)}
        except (OSError,urllib.error.URLError) as e:
            print('Stopped on transport error',e,flush=True);break
        with progress.open('a',encoding='utf-8') as stream:stream.write(json.dumps(receipt,ensure_ascii=False)+'\n')
        count+=1
        print(count,row['slug'],row['language'],receipt['state'],receipt.get('metadata',{}).get('licence'),receipt.get('metadata',{}).get('holds',receipt.get('error','')),flush=True)
        if receipt['state']=='access-denied':
            print('Denial recorded. Stopping this pass.',flush=True)
            break
        time.sleep(args.delay)


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--catalogue',type=Path);p.add_argument('--output',type=Path,required=True);p.add_argument('--ca');p.add_argument('--acquire',action='store_true');p.add_argument('--limit',type=int,default=0);p.add_argument('--delay',type=float,default=1.5);run(p.parse_args())
