"""Historical theology and spirituality. Preserve the full Project Gutenberg file."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import urllib.request

ROOT = Path(__file__).resolve().parent
REG = ROOT / 'spiritual_texts.json'
PIN = ROOT / 'spiritual_texts_revision.json'
PREFIX = 'spiritual-texts'
LIC = 'Project Gutenberg License (e-text, retained verbatim); underlying translation/edition public domain'
TERMS = 'https://www.gutenberg.org/license'


def sha(data):
    return hashlib.sha256(data).hexdigest()


def url(n):
    if not re.fullmatch('[1-9][0-9]+', n):
        raise ValueError('Invalid Gutenberg identifier')
    return f'https://www.gutenberg.org/cache/epub/{n}/pg{n}.txt'


def verify(r, data):
    if (len(data), sha(data)) != (r['bytes'], r['sha256']):
        raise ValueError('Changed edition PG'+r['pg'])
    text = data.decode('utf-8-sig')
    if text.count('*** START OF THE PROJECT GUTENBERG EBOOK') != 1 or text.count('*** END OF THE PROJECT GUTENBERG EBOOK') != 1:
        raise ValueError('Missing or duplicate boundary')
    body, tail = text.split('*** END OF THE PROJECT GUTENBERG EBOOK')
    if len(body.split()) < 5000 or r['marker'] not in body or '1.E.8.' not in tail or 'Section 5' not in tail:
        raise ValueError('Check text, edition and licence')


def record(r):
    n, a, w, l = (r[k] for k in ('pg','author_id','work','language'))
    if not all(re.fullmatch('[a-z0-9-]+', k) for k in (a,w,l)):
        raise ValueError('Unsafe path')
    src = 'project-gutenberg'
    key = f'{a}/{w}/{src}'
    path = f'authors/{a}/works/{w}'
    variant = l+'-pg'+n
    link = 'https://www.gutenberg.org/ebooks/'+n
    credit = f"{r['author']}. {r['edition']}. Project Gutenberg #{n}, licence retained in full. {TERMS}"
    common = dict(author=a, work=w, source=src, licence=LIC, credit=credit, quality='historical-etext')
    return dict(
        authors=dict(id=a, name=r['author'], works_path=f'authors/{a}/works'),
        works=dict(id=f'{a}/{w}', author=a, work=w, title=r['title'], directory=path),
        sources=dict(id=key, title=r['title'], publisher='Project Gutenberg', url=link,
                     edition=r['edition'], year=r['year'], collection=PREFIX,
                     rights=dict(url=TERMS, evidence=link, basis=r['edition']), **common),
        variants=dict(id=key+'/'+variant, variant=variant, language=l, format='txt',
                      source_url=url(n), path=f'{path}/{src}/{variant}.txt',
                      bytes=r['bytes'], sha256=r['sha256'], **common))


YOGA = ROOT / 'spiritual_yoga.json'


def registry(path=REG):
    raw = path.read_bytes()
    works = json.loads(raw)['works']
    if not works or len(set(r['pg'] for r in works)) != len(works):
        raise ValueError('Empty or duplicate release')
    return raw, works


def restore(output, tables):
    return sum(restore_batch(output, tables, path) for path in (REG, YOGA))


def restore_batch(output, tables, path):
    from mirror_dcgas_arabic import merge
    raw, works = registry(path)
    items = [record(r) for r in works]
    audit = output / 'audit' / (PREFIX+'-'+sha(raw)+'.json')
    paths = [output / r['variants']['path'] for r in items]
    old = output / 'catalog/variants.jsonl'
    if not audit.exists() and not any(p.exists() for p in paths) and not (
            old.exists() and any(r['variants']['id'] in old.read_text() for r in items)):
        return 0
    if audit.read_bytes() != raw:
        raise ValueError('Spiritual texts audit mismatch')
    for r, path in zip(works, paths):
        verify(r, path.read_bytes())
    merge(tables, {}, items)
    return len(items)


def rows():
    yield from batch_rows(REG, PIN)
    pin = YOGA.with_name('spiritual_yoga_revision.json')
    if pin.exists():
        yield from batch_rows(YOGA, pin)


def batch_rows(path, pin_path):
    raw, works = registry(path)
    rev = None
    if pin_path.exists():
        pin = json.loads(pin_path.read_bytes())
        rev = pin['revision']
        if sha(raw) != pin['registry_sha256'] or not re.fullmatch('[0-9a-f]{40}', rev):
            raise ValueError('Invalid spiritual texts pin')
    for r in works:
        rec = record(r)
        v = rec['variants']
        place = ('|'.join((v['path'],rev,v['sha256'])) if rev
                 else 'pg|'+r['pg']+'|'+v['sha256'])
        yield [PREFIX+'.pg'+r['pg'], r['language'], str(round(v['bytes']/1000)),
               r['author'], r['title'], r['edition'], place,
               'LicenseRef-Public-Domain', v['credit'], 'plain', '', '', '', '', rec['sources']['url']]


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path)
    parser.add_argument('--cache', type=Path)
    parser.add_argument('--publish', action='store_true')
    parser.add_argument('--yoga', action='store_true')
    args = parser.parse_args()
    path = YOGA if args.yoga else REG
    raw, works = registry(path)
    for r in works:
        v = record(r)['variants']
        if args.cache:
            data = (args.cache / (r['pg']+'.txt')).read_bytes()
        else:
            with urllib.request.urlopen(v['source_url'], timeout=90) as f:
                data = f.read(v['bytes']+1)
        verify(r, data)
        dest = args.output / v['path']
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(data)
        print('Verified', r['pg'], len(data), flush=True)
    if args.publish:
        from mirror_dcgas_arabic import publish
        publish(args.output, [record(r) for r in works], raw, audit_prefix=PREFIX,
                message='Historical theology and spirituality · complete Gutenberg files')
