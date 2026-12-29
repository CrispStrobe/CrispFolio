"""CC BY-SA 4.0 ECC reading texts. No images or PDFs in the mirror."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import subprocess
import unicodedata
import urllib.request

ROOT = Path(__file__).resolve().parent
REG = ROOT / 'paderborn_ecc.json'
PIN = ROOT / 'paderborn_ecc_revision.json'
SITE = 'https://digital.ub.uni-paderborn.de/hs/'
RIGHTS = 'https://creativecommons.org/licenses/by-sa/4.0/'
LIC = 'CC-BY-SA-4.0'
PREFIX = 'paderborn-ecc'
NOTE = 'Modern reference article. PDF text extracted by CrispFolio with ligatures expanded and page footers removed. Bibliography retained.'


def sha(b):
    return hashlib.sha256(b).hexdigest()


def rights(html, ident, doi):
    licenses = set(re.findall(r'href="https://creativecommons.org/([^"]+)', html))
    if (licenses != {'licenses/by-sa/4.0/deed.de'} or
            f'href="/hs/download/pdf/{ident}"' not in html or
            f'href="https://doi.org/{doi}"' not in html):
        raise ValueError('Check item rights and identity ' + ident)


def extract(raw):
    text = raw.decode().translate(str.maketrans({c: unicodedata.normalize('NFKC', c)
                                                for c in 'ﬀﬁﬂﬃﬄﬅﬆ'}))
    pages = text.rstrip('\f').split('\f')
    out = []
    for i, page in enumerate(pages, 1):
        page = re.sub(r'https://hwps.de/ecc/\s*' + str(i) + '/' + str(len(pages)) + r'\s*$', '', page)
        if 'https://hwps.de/ecc/' in page or '\ufffd' in page or len(page.strip()) < 15:
            raise ValueError('Check footer, text layer or encoding')
        out.append(page.strip())
    if len(' '.join(out).split()) < 120 or 'Paderborn University' not in out[0]:
        raise ValueError('Insufficient article text')
    return ('\n\n'.join(out) + '\n').encode()


def record(r):
    i = r['id']
    a = r['author_id']
    if not re.fullmatch('[0-9]+', i) or not re.fullmatch('[a-z0-9-]+', a) or r['licence'] != LIC:
        raise ValueError('Invalid ECC record')
    w = 'ecc-' + i
    prefix = f'authors/{a}/works/{w}'
    ident = f'{a}/{w}/{PREFIX}'
    url = SITE + 'content/titleinfo/' + i
    credit = (f"{r['author']}, {r['title']}, The Encyclopedia of Concise Concepts by Women Philosophers, "
              f"Paderborn University ({r['year']}). https://doi.org/{r['doi']} · {RIGHTS} {NOTE}")
    common = dict(author=a, work=w, source=PREFIX, credit=credit, licence=LIC,
                  tier='B', quality='born-digital-pdf-text', notes=NOTE)
    return dict(
        authors=dict(id=a, name=r['author'], works_path=f'authors/{a}/works'),
        works=dict(id=f'{a}/{w}', author=a, work=w, title=r['title'], directory=prefix),
        sources=dict(id=ident, title=r['title'], publisher='Universitätsbibliothek Paderborn',
                     year=r['year'], url=url, collection=PREFIX,
                     rights=dict(url=RIGHTS, evidence=url), **common),
        variants=dict(id=ident+'/en-text', variant='en-text', language='en', format='txt',
                      source_url=url, path=f'{prefix}/{PREFIX}/en-text.txt',
                      bytes=r['bytes'], sha256=r['sha256'], **common))


def check(v, payload):
    if len(payload) != v['bytes'] or sha(payload) != v['sha256']:
        raise ValueError('Changed ECC text ' + v['id'])


def records(raw):
    items = [record(r) for r in json.loads(raw)['articles']]
    if not items or len({r['works']['work'] for r in items}) != len(items):
        raise ValueError('Empty or duplicate ECC registry')
    return items


def restore(output, tables):
    from mirror_dcgas_arabic import merge
    raw = REG.read_bytes()
    items = records(raw)
    audit = output / 'audit' / (PREFIX+'-'+sha(raw)+'.json')
    paths = [output / r['variants']['path'] for r in items]
    old = output / 'catalog/variants.jsonl'
    if not audit.exists() and not any(p.exists() for p in paths) and not (old.exists() and PREFIX in old.read_text()):
        return 0
    if audit.read_bytes() != raw:
        raise ValueError('ECC audit mismatch')
    for r, path in zip(items, paths):
        check(r['variants'], path.read_bytes())
    merge(tables, {}, items)
    return len(items)


def rows():
    raw = REG.read_bytes()
    pin = json.loads(PIN.read_bytes())
    rev = pin['revision']
    if sha(raw) != pin['registry_sha256'] or not re.fullmatch('[0-9a-f]{40}', rev):
        raise ValueError('Invalid ECC pin')
    for rec in records(raw):
        v = rec['variants']
        yield [PREFIX+'.'+v['work'], 'en', str(max(1, round(v['bytes']/1000))),
               rec['authors']['name'], rec['works']['title'], 'ECC · '+rec['sources']['year'],
               '|'.join((v['path'],v['sha256'],rev)), LIC, v['credit'], 'plain', '', '', '',
               NOTE, v['source_url']]


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('output', type=Path)
    parser.add_argument('--publish', action='store_true')
    args = parser.parse_args()
    raw = REG.read_bytes()
    items = records(raw)
    for r, rec in zip(json.loads(raw)['articles'], items):
        v = rec['variants']
        with urllib.request.urlopen(v['source_url'], timeout=60) as f:
            rights(f.read().decode(), r['id'], r['doi'])
        with urllib.request.urlopen(SITE+'download/pdf/'+r['id'], timeout=90) as f:
            data = f.read(5000000)
        if not data.startswith(b'%PDF-'):
            raise ValueError('Missing PDF')
        payload = extract(subprocess.check_output(['pdftotext','-','-'], input=data, timeout=30))
        check(v, payload)
        dest = args.output / v['path']
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_bytes(payload)
    if args.publish:
        from mirror_dcgas_arabic import publish
        publish(args.output, items, raw, audit_prefix=PREFIX,
                message='Paderborn ECC · licensed English reference texts only (Tier B)')
