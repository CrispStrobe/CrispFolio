"""Audit the unpinned SCTA reader catalogue; never publish unchecked components."""
import argparse
from collections import Counter
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import re
import urllib.request

from mirror_doctrina import BASE, grant as legacy_grant
from mirror_medieval_priority import NS, ET, sha, xml

HERE = Path(__file__).parent
LANG = '{http://www.w3.org/XML/1998/namespace}lang'


def grant(doc):
    k = legacy_grant(doc)
    if k != 'hold':
        return k
    # Accept only explicitly named additional grants with no competing grant.
    headers = doc.findall(NS+'teiHeader')
    if len(headers) != 1 or not any(''.join(b.itertext()).strip() for b in doc.iter(NS+'body')):
        return 'hold'
    h = headers[0]
    notices = h.findall(f'{NS}fileDesc/{NS}publicationStmt/{NS}availability')
    if len(notices) != 1 or notices[0].get('status') != 'free':
        return 'hold'
    prefix = ET.tostring(h, encoding='unicode')
    if re.search(r'no[ -]?deriv|by[- ](?:nc[- ])?nd\b|research.only|all rights reserved', prefix, re.I):
        return 'hold'
    urls = {u.replace('http:', 'https:').rstrip('/') for u in
            re.findall(r'https?://creativecommons\.org/[^"\s<>]+', prefix)}
    label = ' '.join(''.join(notices[0].itertext()).split())
    if label == 'Published under a Creative Commons Attribution-ShareAlike 4.0 International (CC BY-SA 4.0)' and urls == {'https://creativecommons.org/licenses/by-sa/4.0'}:
        return 'by-sa'
    if label == 'Published under a Attribution-NonCommercial-ShareAlike 4.0 International (CC BY-NC-SA 4.0)' and not urls:
        return 'by-nc-sa'
    return 'hold'


def candidates():
    # Read the actual committed reader rows, not just the upstream inventory.
    catalogue = (HERE.parent / 'packages/folio_import/lib/src/works/scta.g.dart').read_text()
    live = {r.split('\t')[0] for r in catalogue.splitlines()
            if r.startswith('scta.') and '|' not in r.split('\t')[6]}
    return [w for w in json.loads((HERE / 'scta_works.json').read_text())['works']
            if 'scta.' + w['id'].lower() in live]


def inspect(work, raw, root=None, grants=None):
    if root is None:
        root = xml(raw)
    # SCTA sometimes inserts an empty top-level div in a reading corpus.
    # Count it as withheld, never serialize it as a licensed component.
    if root.tag != NS+'teiCorpus' or not len(root) or any(
            d.tag != NS+'TEI' and not (d.tag == NS+'div' and not len(d) and not d.attrib
                                      and not ''.join(d.itertext()).strip()) for d in root):
        raise ValueError('Expected nonempty TEI corpus')
    counts = Counter()
    held = []
    for pos, doc in enumerate(root, 1):
        k = grants[pos-1] if grants is not None else (grant(doc) if doc.tag == NS+'TEI' else 'hold')
        counts[k] += 1
        if k == 'hold':
            notice = [' '.join(''.join(n.itertext()).split()) for n in doc.iter(NS+'availability')]
            targets = sorted({n.get('target') for a in doc.iter(NS+'availability')
                              for n in a.iter(NS+'ref') if n.get('target')})
            held.append(dict(position=pos, title=doc.findtext(f'.//{NS}titleStmt/{NS}title') or ('Empty corpus placeholder' if doc.tag != NS+'TEI' else 'Untitled'),
                             notices=notice, targets=targets))
    languages = Counter(t.get(LANG, 'unspecified') for t in root.iter(NS+'text'))
    return dict(**work, url=BASE+work['id']+'?format=xml', sha256=sha(raw), bytes=len(raw),
                total=len(root), coverage=dict(sorted(counts.items())), held=held,
                text_languages=dict(sorted(languages.items())))


def download(work, cache):
    key = work['id']
    if not re.fullmatch(r'[A-Za-z0-9_-]+', key):
        raise ValueError('Invalid SCTA work ID')
    path = cache / (key+'.xml')
    try:
        if path.exists():
            raw = path.read_bytes()
        else:
            url = BASE+key+'?format=xml'
            with urllib.request.urlopen(urllib.request.Request(url, headers={
                    'User-Agent':'CrispFolio historical text licence audit/1.0'}), timeout=80) as response:
                if not response.url.startswith('https://scta.info/'):
                    raise ValueError('Unexpected redirect')
                raw = response.read(100_000_001)
                if len(raw) > 100_000_000:
                    raise ValueError('Oversize corpus')
            # Only cache successfully parsed TEI.
            result = inspect(work, raw)
            path.write_bytes(raw)
            print(key, result['coverage'], result['bytes'], flush=True)
            return result
        result = inspect(work, raw)
        print(key, result['coverage'], result['bytes'], flush=True)
        return result
    except Exception as exc:
        print(key, 'unverified:', str(exc)[:160], flush=True)
        return dict(**work, url=BASE+key+'?format=xml', error=str(exc)[:240])


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument('--cache', type=Path, required=True)
    p.add_argument('--output', type=Path, required=True)
    p.add_argument('--workers', type=int, default=1)
    args = p.parse_args()
    args.cache.mkdir(parents=True, exist_ok=True)
    works = candidates()
    with ThreadPoolExecutor(max_workers=min(2, max(1,args.workers))) as pool:
        rows = list(pool.map(lambda w: download(w, args.cache), works))
    args.output.write_text(json.dumps(dict(checked='2026-12-29', editions=rows),
                                      ensure_ascii=False, indent=2)+'\n')


if __name__ == '__main__':
    main()
