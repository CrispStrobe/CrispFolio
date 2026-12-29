"""Publish the audited remainder of the SCTA catalogue as licence-separated TEI."""
import argparse
from collections import defaultdict
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import re
import unicodedata

from audit_scta_remaining import inspect, HERE, grant
from mirror_doctrina import BASE, GRANTS
from mirror_medieval_priority import NS, ET, xml, materialize, fetch
from integrate_lta_expansion import remote
from mirror_monastic import mirror

REGISTRY = HERE / 'medieval_scta_remaining_audit.json'
AUTHORS = {'Albertus De Saxonia': 'albert-of-saxony', 'Alphonso Vargas of Toledo': 'alphonso-vargas-of-toledo',
           'Thomas Of Ireland': 'thomas-of-ireland', 'Peter Jean Olivi': 'peter-john-olivi',
           'Petrus Hispanus': 'petrus-hispanus', 'Fracisco Suárez': 'francisco-suarez',
           'Pseudo-Dionysius': 'pseudo-dionysius-the-areopagite'}


def author_id(name):
    plain = unicodedata.normalize('NFKD', name).encode('ascii', 'ignore').decode()
    return AUTHORS.get(name, re.sub(r'[^a-z0-9]+','-',plain.lower()).strip('-') or 'anonymous')


def select(work, raw):
    root = xml(raw)
    grants = [grant(doc) if doc.tag==NS+'TEI' else 'hold' for doc in root]
    audit = inspect(work, raw, root, grants)
    groups = defaultdict(list)
    for doc,k in zip(root,grants):
        if k != 'hold':
            groups[k].append(doc)
    rows = []
    key = work['id'].lower()
    primary = next((k for k in GRANTS if groups.get(k)), None)
    for k, (licence, tier, suffix) in GRANTS.items():
        docs = groups.get(k)
        if not docs:
            continue
        if len(docs) == len(root):
            data = raw
        else:
            corpus = ET.Element(NS+'teiCorpus')
            corpus.extend(docs)
            data = ET.tostring(corpus, encoding='utf-8', xml_declaration=True)
        if len(docs) != len(root) and any(grant(d) != k for d in xml(data)):
            raise ValueError('Grant lost on serialization')
        total = len(root)
        credit = f'Scholastic Commentaries and Texts Archive (SCTA); {licence}; individual contributors in retained TEI headers.'
        notes = f'SCTA reading text: {len(docs)}/{total} components in source order. Draft readings may contain errors.'
        if len(docs) != total:
            notes += ' Licence-separated selection; other groups or withheld components are not included.'
        if k == 'by-sa':
            notes += ' Generic attribution label links to CC BY-SA 4.0; ShareAlike retained.'
        source = 'https://scta.info/resource/'+work['id']
        meta = dict(author_id=author_id(work['author']), author=work['author'], title=work['title'],
                    work='scta-'+key, source='scta-reading'+suffix, year='', credit=credit,
                    edition=f'SCTA selection ({len(docs)}/{total} components, {licence})',
                    source_url=source, rights_uri=BASE+work['id']+'?format=xml' if k=='pd' else
                    'https://creativecommons.org/licenses/'+k+'/4.0/', rights_evidence=source)
        # Two Las Casas catalogue records label the Spanish source as Latin.
        # Doce dudas also contains inconsistent TEI language declarations.
        lang = {'dc7aa7':'es', 'la30px':'es'}.get(key, work['language'])
        common, variant, _ = materialize(meta,
                                  [(dict(variant=lang+'-tei', format='xml', url=audit['url']), data)],
                                  'reading-text-tei', licence, notes)[0]
        variant.update(language=lang, tier=tier, reader_id='scta.'+key+('' if k==primary else suffix),
                       components=len(docs), total_components=total)
        rows.append((common, variant, data))
    audit['parts'] = [dict(id=v['reader_id'], path=v['path'], sha256=v['sha256'], bytes=v['bytes'],
                           licence=v['licence'], tier=v['tier'], language=v['language'], components=v['components'],
                           edition=common[2]['title']) for common,v,_ in rows]
    return audit, rows


def registry_from(review, cache):
    works = {w['id']:w for w in json.loads((HERE/'scta_works.json').read_text())['works']}
    editions = []
    for e in review['editions']:
        if 'error' in e:
            editions.append(e)
            continue
        raw = (cache/(e['id']+'.xml')).read_bytes()
        audited, _ = select(works[e['id']], raw)
        if {k:v for k,v in audited.items() if k != 'parts'} != e:
            raise ValueError('Audit changed '+e['id'])
        editions.append(audited)
    return dict(checked=review['checked'], editions=editions)


def reuse_rows(review):
    """Reuse exact already-published catalogue records, never replace their metadata."""
    ids = set(review.get('reuse_ids', []))
    if not ids:
        return {}
    rev = review['reuse_revision']
    if not re.fullmatch('[a-f0-9]{40}', rev):
        raise ValueError('Unpinned reuse snapshot')
    with remote(rev, 'catalog/variants.jsonl') as stream:
        variants = {v['reader_id']:v for v in map(json.loads, stream) if v.get('reader_id') in ids}
    with remote(rev, 'manifest.jsonl') as stream:
        manifests = {m['id']:m for m in map(json.loads, stream)
                     if m.get('variant', {}).get('reader_id') in ids}
    with remote(rev, 'catalog/sources.jsonl') as stream:
        wanted = {m['source']['id'] for m in manifests.values()}
        sources = {s['id']:s for s in map(json.loads, stream) if s['id'] in wanted}
    if set(variants) != ids:
        raise ValueError('Missing prior SCTA records')
    result = {}
    for key,v in variants.items():
        m = manifests[v['id']]
        if (m['variant'] != {k:x for k,x in v.items() if k not in ('author','work','source')}
                or m['source'] != sources[m['source']['id']] or m['source']['licence'] != v['licence']):
            raise ValueError('Inconsistent previous SCTA metadata '+key)
        result[key] = ([m['author'],m['work'],m['source']],v)
    return result


def retain_previous(e, rows, previous):
    result = []
    for common,v,data in rows:
        key = v['reader_id']
        if key in previous:
            old_common,old = previous[key]
            if (v['components'] != e['total'] or e['held']
                    or old.get('source_sha256') != e['sha256'] or old.get('source_bytes') != e['bytes']
                    or any(v[k] != old.get(k) for k in ('id','path','sha256','bytes','licence','tier',
                                                        'language','components','source_url','quality','format'))):
                raise ValueError('Existing SCTA witness differs '+key)
            common,v = old_common,old
        result.append((common,v,data))
    return result


def publication(review, cache=None, workers=1):
    works = {w['id']:w for w in json.loads((HERE/'scta_works.json').read_text())['works']}
    seen = set()
    approved = []
    for e in review['editions']:
        key = e['id']
        if key in seen or key not in works or works[key].get('excluded_reason'):
            raise ValueError('Unapproved or duplicate SCTA work '+key)
        seen.add(key)
        if not e.get('parts'):
            continue
        approved.append(e)

    previous = reuse_rows(review)

    def build(e):
        key = e['id']
        raw = (cache/(key+'.xml')).read_bytes() if cache else fetch(e['url'], 'scta.info')
        audited, rows = select(works[key], raw)
        if audited != e:
            raise ValueError('Edition, component grants or payload changed: '+key)
        return retain_previous(e, rows, previous)

    # Process one corpus per worker at a time; large TEI trees consume substantial memory.
    if workers == 1:
        for edition in approved:
            yield from build(edition)
    else:
        with ThreadPoolExecutor(max_workers=min(2,max(1,workers))) as pool:
            for i in range(0,len(approved),2):
                for rows in pool.map(build, approved[i:i+2]):
                    yield from rows


if __name__ == '__main__':
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--cached', type=Path)
    p.add_argument('--review', type=Path, help='Build the registry from a local audit and cached original files')
    p.add_argument('--publish', action='store_true')
    p.add_argument('--workers', type=int, default=1)
    args = p.parse_args()
    if args.review:
        registry = registry_from(json.loads(args.review.read_text()), args.cached)
        REGISTRY.write_text(json.dumps(registry, indent=2, ensure_ascii=False)+'\n')
    else:
        registry = json.loads(REGISTRY.read_text())
        if not args.publish:
            count = size = 0
            for _,v,_ in publication(registry,args.cached,args.workers):
                count += 1
                size += v['bytes']
            if not count:
                raise ValueError('No eligible SCTA selections')
            print('Checked selections',count,size,flush=True)
            raise SystemExit(0)
        rows = list(publication(registry, args.cached,args.workers))
        if not rows:
            raise ValueError('No eligible SCTA selections')
        print('Checked selections', len(rows), sum(v['bytes'] for _,v,_ in rows), flush=True)
        if args.publish:
            mirror(rows, REGISTRY)
