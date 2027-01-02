#!/usr/bin/env python3
"""Publish explicitly reviewed VN language witnesses using pinned immutable bytes.

The local export cache is not part of Git. The publication job re-acquires
only reviewed, publicly downloadable exports, normalizes the generated export
date alone, checks the entire reviewed receipt, then atomically merges the
catalogues and verifies the immutable HF revision. No unreviewed download or
permission-only work can enter this release.
"""
from __future__ import annotations

import argparse
import json
from pathlib import Path
import time
import urllib.error

from licence_tiers import tier
from vetera_catalogue import HERE, API, SITE, digest, fetch, key, parse_export, slug
from mirror_vetera_commentaries import normalize

REGISTRY = HERE / 'vetera_library_release.json'
PIN = HERE / 'vetera_library_revision.json'


def release_paths(root=HERE):
    return [p for p in [root / REGISTRY.name, *sorted((root / 'vetera_library_releases').glob('???????[0-9]-b[0-9][0-9].json'))] if p.is_file()]


def releases(root=HERE):
    seen=set()
    for path in release_paths(root):
        raw=path.read_bytes();reg=json.loads(raw)
        for row in reg['works']:
            if key(row) in seen:raise ValueError('duplicate VN edition across release receipts: '+str(key(row)))
            seen.add(key(row))
        yield path,raw,reg


def alignment(left, right):
    """Section identity evidence, not lexical or automatically inferred links."""
    if len(set(left))!=len(left) or len(set(right))!=len(right):
        raise ValueError('duplicate alignment identity')
    a,b=set(left),set(right)
    common=[x for x in left if x in b]
    return dict(shared=common,left_only=[x for x in left if x not in b],
                right_only=[x for x in right if x not in a],
                ordered=common==[x for x in right if x in a],
                lexical_verified=False)


def validated(row, raw):
    pin=row['metadata'];normalized=normalize(raw,pin['publication_date'])
    if parse_export(row,normalized)!=pin or pin['holds'] or not row.get('review') or tier(pin['licence']) not in ('A','B'):
        raise ValueError('unreviewed or changed language witness: '+str(key(row)))
    return normalized


def record(row):
    from vn_legacy_holds import held
    if held(row):raise ValueError('held legacy VN witness')
    a,w,lang=map(slug,(row['author_id'],row['slug'],row['language']))
    m=row['metadata'];lic=m['licence'];t=tier(lic)
    if m['holds'] or not row.get('review') or t not in ('A','B'):
        raise ValueError('unreviewed or excluded licence')
    sid='vetera-novis-library-'+lang;ident=f'{a}/{w}/{sid}';vid=lang+'-tei'
    credits=[s['credit'] for s in m['sources']]
    if 'component_review' in row:
        # Show the component boundaries even when the offer as a whole
        # requires attribution. The raw TEI and rights.sources retain every
        # original attribution and grant, including repeated ones.
        credits=[]
        for code,scope in row['component_review']['scope'].items():
            lines=dict.fromkeys(s['credit'] for s in m['sources'] if s['licence_code']==code)
            credits.append(f"{scope} ({code}) — "+' '.join(lines))
    elif row.get('credit_format')=='distinct':
        # Earlier immutable catalogue records use the original repeated form.
        credits=list(dict.fromkeys(credits))
    compact=row.get('credit_format')=='distinct'
    sep=' · ' if compact else '; '
    credit=sep.join(credits)
    if not compact or 'veteranovis.org' not in credit:
        credit+=sep+'Vetera Novis (veteranovis.org)'
    base=row.get('parallel_original_evidence')
    if base and m['quality']=='provisional-ai-translation' and base['licence']=='CC-BY-4.0':
        credit+=(' · Parallel original — '+base['credit'].replace('.; ','. · ') if compact
                 else '; Parallel original witness attribution: '+base['credit'])
    notes=('Provisional working translation; not scholarly or independent gold.' if m['quality']=='provisional-ai-translation' else
           'Historical translation source; digital transcription not independently reviewed.' if row['language']!=row['original_language'] else
           'Source-attributed historical digital text; transcription accuracy not independently reviewed.')
    if m['quality']=='mixed-translation-review-required':
        notes='Historical translation and separately credited additions. Review both before scholarly use.'
    notes+=' Section IDs preserved; no lexical alignment asserted.'
    coverage=row.get('coverage')
    if coverage and coverage['scope']=='partial':
        notes+=f" Partial translation: {coverage['shared']} of {coverage['shared']+coverage['original_only']} original sections present."
    if coverage and coverage.get('heading_only'):
        notes+=' Heading-only structural references without running text include '+', '.join(coverage['heading_only'])+'.'
    common=dict(licence=lic,tier=t,credit=credit,quality=m['quality'],notes=notes,commercial_training_candidate=False)
    source=dict(id=ident,author=a,work=w,source=sid,title=row['title']+' ('+lang+')',publisher='Vetera Novis',year=None,
                url=row['work_url'],collection='vetera-library-'+t.lower(),rights={'sources':m['sources'],'contributions':m['contribution_notice'],
                'source_rights':m['source_rights'],'review':row['review'],'parallel_original_evidence':base},coverage=coverage,**common)
    variant=dict(id=ident+'/'+vid,author=a,work=w,source=sid,variant=vid,path=f'authors/{a}/works/{w}/{sid}/{vid}.xml',
                 language=lang,format='xml',source_url=row['work_url'],sections=m['section_count'],paragraphs=m['paragraphs'],
                 sha256=m['sha256'],bytes=m['bytes'],coverage=coverage,**common)
    return dict(authors=dict(id=a,name=row['author'],works_path=f'authors/{a}/works'),
                works=dict(id=f'{a}/{w}',author=a,work=w,title=row['title'],directory=f'authors/{a}/works/{w}'),sources=source,variants=variant)


def acquire(registry,output,cache=None,ca=None):
    rows=[];seen=set()
    for row in registry['works']:
        if key(row) in seen:raise ValueError('duplicate language witness')
        seen.add(key(row));name=f"{row['slug']}.{row['language']}.xml"
        path=cache/name if cache else None
        if path and path.is_file():raw=path.read_bytes()
        else:
            # Back off for a short-lived 5xx only. Never retry auth or rate denial.
            url=API+'/'+slug(row['slug'])+'/export?format=tei&languages='+slug(row['language'])
            for i in range(3):
                try:raw=fetch(url,ca);break
                except urllib.error.HTTPError as e:
                    if e.code not in (500,502,503,504) or i==2:raise
                    time.sleep(10*(i+1))
            time.sleep(1.5)
        raw=validated(row,raw);rec=record(row);target=output/rec['variants']['path'];target.parent.mkdir(parents=True,exist_ok=True)
        if target.exists() and target.read_bytes()!=raw:raise ValueError('immutable export collision')
        target.write_bytes(raw);rows.append(rec)
        print('Validated',row['slug'],row['language'],len(raw),rec['variants']['licence'],flush=True)
    return rows


def _restore_one(output,tables,registry):
    from mirror_dcgas_arabic import merge
    if not registry.exists():return 0
    raw=registry.read_bytes();reg=json.loads(raw);rows=[record(r) for r in reg['works']]
    audit=output/'audit'/('vetera-library-'+digest(raw)+'.json');paths=[output/r['variants']['path'] for r in rows]
    previous=output/'catalog/variants.jsonl'
    ids={r['variants']['id'] for r in rows}
    indexed=previous.is_file() and any(json.loads(line)['id'] in ids for line in previous.read_text().splitlines() if line.strip())
    if not audit.exists() and not any(p.exists() for p in paths) and not indexed:return 0
    if not audit.is_file() or audit.read_bytes()!=raw:raise ValueError('missing or changed VN release audit')
    for row,path in zip(reg['works'],paths,strict=True):validated(row,path.read_bytes())
    merge(tables,{},rows);return len(rows)


def restore(output,tables,registry=None):
    if registry is not None:return _restore_one(output,tables,registry)
    receipts=list(releases())
    expected={'vetera-library-'+digest(raw)+'.json' for _,raw,_ in receipts}
    unknown={p.name for p in (output/'audit').glob('vetera-library-*.json')}-expected
    if unknown:raise ValueError('unregistered VN release audits: '+str(sorted(unknown)))
    return sum(_restore_one(output,tables,path) for path,_,_ in receipts)


def main():
    ap=argparse.ArgumentParser(description=__doc__);ap.add_argument('--registry',type=Path,default=REGISTRY);ap.add_argument('--output',type=Path,required=True);ap.add_argument('--cache',type=Path);ap.add_argument('--ca');ap.add_argument('--publish',action='store_true');args=ap.parse_args()
    raw=args.registry.read_bytes();reg=json.loads(raw);rows=acquire(reg,args.output,args.cache,args.ca)
    print('Verified',len(rows),'language witnesses;',sum(r['variants']['bytes'] for r in rows),'bytes',flush=True)
    if args.publish:
        from mirror_dcgas_arabic import publish
        publish(args.output,rows,raw,audit_prefix='vetera-library',message='Vetera Novis individually cleared multilingual editions [VN-05–08]')


if __name__=='__main__':main()
