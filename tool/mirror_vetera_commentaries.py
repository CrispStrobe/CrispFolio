#!/usr/bin/env python3
"""Pin language-specific Vetera Novis commentary TEI; reuse unchanged HF texts.

The export date alone is normalized to the registered acquisition date, since
the API stamps every download. Body, headings, notes, source references and
attribution are otherwise byte-preserved. Paired section IDs and paragraph
counts are validated; no machine translation or automatic pointing here.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import urllib.request
import xml.etree.ElementTree as ET

ROOT=Path(__file__).resolve().parent
REGISTRY=ROOT/'vetera_commentaries.json'
API='https://api.scholathomistica.com/api/works/'
HF='https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'
NS='{http://www.tei-c.org/ns/1.0}'
ID='{http://www.w3.org/XML/1998/namespace}id'
LANG='{http://www.w3.org/XML/1998/namespace}lang'
RIGHTS={'CC-BY-4.0':'https://creativecommons.org/licenses/by/4.0/',
        'CC-BY-SA-4.0':'https://creativecommons.org/licenses/by-sa/4.0/',
        'public_domain':None}
DATE=re.compile(rb'(<date when=")\d{4}-\d{2}-\d{2}(" ?/>)')

def sha(b):return hashlib.sha256(b).hexdigest()
def pin(b):return {'bytes':len(b),'sha256':sha(b)}
def check(b,p):
    if pin(b)!={k:p[k] for k in ('bytes','sha256')}:raise ValueError('digest mismatch')
def safe(s):
    if not re.fullmatch(r'[a-z0-9][a-z0-9-]*',s):raise ValueError('unsafe identity')
    return s
def normalize(raw,date):
    if not re.fullmatch(r'\d{4}-\d{2}-\d{2}',date):raise ValueError('invalid acquisition date')
    # Only the single export-generated publicationStmt date, never a body date.
    i=raw.index(b'<publicationStmt>');j=raw.index(b'</publicationStmt>',i)
    h,n=DATE.subn(lambda m:m[1]+date.encode()+m[2],raw[i:j])
    if n!=1:raise ValueError('unexpected export date')
    return raw[:i]+h+raw[j:]
def xml(raw):
    if len(raw)>12_000_000 or b'<!DOCTYPE' in raw.upper() or b'<!ENTITY' in raw.upper():raise ValueError('unsafe TEI')
    r=ET.fromstring(raw)
    if r.tag!=NS+'TEI':raise ValueError('not TEI')
    return r
def text(el):return ' '.join(''.join(el.itertext()).split()) if el is not None else ''
def inspect(raw,p):
    r=xml(raw);h=r.find(NS+'teiHeader');b=r.find(NS+'text/'+NS+'body')
    if h is None or b is None:raise ValueError('missing TEI header or body')
    fd=h.find(NS+'fileDesc');pub=fd.find(NS+'publicationStmt')
    if text(pub.find(NS+'publisher'))!='Vetera Novis' or text(pub.find(NS+"idno[@type='slug']"))!=p['slug']:raise ValueError('wrong edition')
    if text(fd.find(NS+'titleStmt/'+NS+'author'))!=p['author']:raise ValueError('author changed')
    if [l.get('ident') for l in h.findall('.//'+NS+'langUsage/'+NS+'language')]!=[p['language']]:raise ValueError('language changed')
    srcs=fd.findall(NS+'sourceDesc/'+NS+'listBibl/'+NS+'bibl')
    if len(srcs)!=1:raise ValueError('unexpected source count')
    s=srcs[0];meta=p['source'];lic=s.find(NS+'availability/'+NS+'licence')
    if text(lic)!=meta['license_code'] or meta['license_code'] not in RIGHTS:raise ValueError('uncleared source licence')
    if RIGHTS[meta['license_code']] and lic.get('target')!=RIGHTS[meta['license_code']]:raise ValueError('licence URL changed')
    if s.get(ID)!='src-'+meta['source_key'] or s.find(NS+'ptr').get('target')!=meta['source_url'] or text(s.find(NS+"note[@type='attribution']"))!=' '.join(meta['attribution_text'].split()):raise ValueError('source provenance changed')
    if s.find(NS+'availability').get('n')!=meta['rights_basis']:raise ValueError('rights basis changed')
    kind='edition' if p['language']=='grc' else 'translation'
    pairs=[];seen=set();count=0
    for parent in b.iter(NS+'div'):
        for d in parent:
            if d.tag!=NS+'div' or d.get('type') not in ('edition','translation'):continue
            ref=parent.get(ID)
            if not ref or not re.fullmatch(r'section-\d+',ref) or ref in seen:raise ValueError('invalid section reference')
            if d.get('type')!=kind or d.get(LANG)!=p['language'] or d.get('source')!='#'+s.get(ID) or not text(d):raise ValueError('unexpected or empty language section')
            seen.add(ref);n=len(list(d.iter(NS+'p')));count+=n;pairs.append([ref,n])
    if len(pairs)!=p['sections']:raise ValueError('incomplete edition')
    return {'sections':len(pairs),'paragraphs':count,'alignment_sha256':sha(json.dumps(pairs,separators=(',',':')).encode()),'body_sha256':sha(ET.tostring(b))}
def fetch(url,cache):
    if cache and cache.is_file():return cache.read_bytes()
    req=urllib.request.Request(url,headers={'User-Agent':'CrispFolio commentary research mirror/1.0'})
    with urllib.request.urlopen(req,timeout=150) as r:
        raw=r.read(12_000_001)
    if len(raw)>12_000_000:raise ValueError('oversize payload')
    if cache:cache.parent.mkdir(parents=True,exist_ok=True);cache.write_bytes(raw)
    return raw
def record(p):
    a,w,lang=map(safe,(p['author_id'],p['slug'],p['language']))
    lic=p['source']['license_code'];tier='B' if lic=='CC-BY-SA-4.0' else 'A'
    licence='LicenseRef-Public-Domain' if lic=='public_domain' else lic
    quality=p['quality'];credit=p['source']['attribution_text'];url='https://veteranovis.org/works/'+w
    sid='vetera-novis-paired-'+lang;ident=f'{a}/{w}/{sid}';vid=lang+'-tei'
    notes={'corrected-digital-edition':'Existing digital Greek edition; Vetera Novis corrections, not independent gold.',
           'digital-edition-review-required':'Digitization method not established; no benchmark or model fitting.',
           'provisional-ai-translation':'Provisional AI working translation; not scholarly gold or model training.',
           'historical-human-translation':'Historical public-domain human translation.'}[quality]
    source=dict(id=ident,author=a,work=w,source=sid,title=p['title']+' ('+lang+')',publisher='Vetera Novis',year=None,
        licence=licence,tier=tier,credit=credit,url=url,quality=quality,collection='vetera-commentaries-'+tier.lower(),
        rights={'code':lic,'basis':p['source']['rights_basis'],'uri':p['source'].get('license_url'),'source':p['source']['source_url']},notes=notes)
    variant=dict(id=ident+'/'+vid,author=a,work=w,source=sid,variant=vid,path=f'authors/{a}/works/{w}/{sid}/{vid}.xml',
        language=lang,format='xml',licence=licence,tier=tier,credit=credit,quality=quality,notes=notes,source_url=url,
        sections=p['sections'],paragraphs=p['metrics']['paragraphs'],alignment_sha256=p['metrics']['alignment_sha256'],
        **{k:p[k] for k in ('bytes','sha256')})
    return dict(authors=dict(id=a,name=p['author'],works_path=f'authors/{a}/works'),
        works=dict(id=f'{a}/{w}',author=a,work=w,title=p['title'],directory=f'authors/{a}/works/{w}'),sources=source,variants=variant)
def derive(reg,cache,output):
    from vn_legacy_holds import held
    rows=[];pairs={}
    for p in reg['works']:
        if held(p):
            continue
        slug,lang=safe(p['slug']),safe(p['language'])
        raw=fetch(API+slug+'/export?format=tei&languages='+lang,cache/'exports'/f'{slug}.{lang}.xml' if cache else None)
        raw=normalize(raw,reg['checked']);check(raw,p)
        m=inspect(raw,p)
        if m!=p['metrics']:raise ValueError('source structure changed')
        pairs.setdefault(slug,{})[lang]=m['alignment_sha256']
        if 'reuse' in p:
            old=p['reuse'];previous=fetch(HF+old['revision']+'/'+old['file'],cache/'old'/f'{slug}.{lang}.xml' if cache else None)
            check(previous,old)
            if inspect(previous,p)!=m:raise ValueError('previous edition differs')
            continue
        row=record(p);v=row['variants'];dest=output/v['path'];dest.parent.mkdir(parents=True,exist_ok=True)
        if dest.exists() and dest.read_bytes()!=raw:raise ValueError('immutable local collision')
        dest.write_bytes(raw);rows.append(row)
    expected={}
    for p in reg['works']:
        if not held(p):expected.setdefault(p['slug'],set()).add(p['language'])
    if len(expected)!=20 or set(pairs)!=set(expected) or any(set(g)!=expected[k] or len(set(g.values()))!=1 for k,g in pairs.items()):
        raise ValueError('parallel section/paragraph structure mismatch')
    return rows
def restore(output,tables,registry=REGISTRY):
    from mirror_dcgas_arabic import merge
    from vn_legacy_holds import held
    raw=registry.read_bytes();rows=[record(p) for p in json.loads(raw)['works'] if 'reuse' not in p and not held(p)]
    paths=[output/r['variants']['path'] for r in rows];audit=output/'audit'/('vetera-commentaries-'+sha(raw)+'.json')
    prev=output/'catalog/variants.jsonl';ids={r['variants']['id'] for r in rows}
    indexed=prev.is_file() and any(json.loads(line)['id'] in ids for line in prev.read_text().splitlines() if line.strip())
    if not audit.exists() and not any(p.exists() for p in paths) and not indexed:return 0
    if not audit.exists() or audit.read_bytes()!=raw:raise ValueError('missing or changed commentary audit')
    for path,row in zip(paths,rows,strict=True):check(path.read_bytes(),row['variants'])
    merge(tables,{},rows);return len(rows)
def main():
    a=argparse.ArgumentParser(description=__doc__);a.add_argument('--cache',type=Path);a.add_argument('--output',required=True,type=Path);a.add_argument('--publish',action='store_true');args=a.parse_args()
    audit=REGISTRY.read_bytes();rows=derive(json.loads(audit),args.cache,args.output)
    print('Verified non-held Greek/English witnesses;',len(rows),'new witnesses;',sum(r['variants']['bytes'] for r in rows),'new bytes; 8 previously published unchanged Greek witnesses reused.',flush=True)
    if args.publish:
        from mirror_dcgas_arabic import publish
        publish(args.output,rows,audit,audit_prefix='vetera-commentaries',message='Vetera Novis Greek/English commentary pairs with language-specific rights and provenance')
if __name__=='__main__':main()
