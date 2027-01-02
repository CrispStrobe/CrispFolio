#!/usr/bin/env python3
"""Import the Würzburg translation catalogue as optional CC BY-SA metadata.

No network, no automatic publication, no external-edition rights inference.
The immutable TEI audit is used to resolve official text links exactly.
"""
import argparse
from collections import Counter, defaultdict
import hashlib
import json
from pathlib import Path
import re
import unicodedata
from urllib.parse import urljoin, urlsplit
import xml.etree.ElementTree as ET

from alcorpus_index import registry_from_audit

BASE = 'https://www.arabic-latin-corpus.philosophie.uni-wuerzburg.de/'
URL = BASE + 'textlist/all_by-a.xhtml'
ABOUT = BASE + 'about.xhtml'
CREDIT = ('Arabic and Latin Corpus, edited by Dag Nikolaus Hasse with Jon '
          'Bornholdt, Andreas Büttner and Irina Galynina, University of Würzburg. '
          'Structured metadata extracted from the translation catalogue; no change to attribution.')
LICENSE = 'CC-BY-SA-4.0'
RIGHTS = 'https://creativecommons.org/licenses/by-sa/4.0/'
H = '{http://www.w3.org/1999/xhtml}'
ID = re.compile(r'transl\d+\Z')
TEXT = re.compile(r'/text/([a-zA-Z0-9_-]+_(ar|la))\.index\.xhtml\Z')


def digest(raw):
    return hashlib.sha256(raw).hexdigest()


def xml(raw):
    if re.search(br'<!\s*(?:DOCTYPE|ENTITY)\b', raw, re.I):
        raise ValueError('unexpected XML declaration')
    root = ET.fromstring(raw)
    if root.tag != H + 'html':
        raise ValueError('not catalogue XHTML')
    return root


def text(node):
    # Insert a space for a forced line break but preserve inline text spacing.
    def chunks(n):
        yield n.text or ''
        for c in n:
            if c.tag == H + 'br':
                yield ' '
            yield from chunks(c)
            yield c.tail or ''
    return ' '.join(''.join(chunks(node)).split())


def rights_footer(root):
    footer = root.find('.//' + H + 'footer')
    if footer is None:
        raise ValueError('missing source footer')
    links = [a.get('href', '') for a in footer.iter(H + 'a') if a.get('rel') == 'license']
    if len(links) != 1 or links[0].removeprefix('http://').removeprefix('https://') != 'creativecommons.org/licenses/by-sa/4.0/':
        raise ValueError('licence missing or changed; do not publish')
    match = re.search(r'Version:\s*([0-9.]+)\s*·\s*Data compiled:\s*(.+)', text(footer))
    if not match:
        raise ValueError('missing version and compilation date')
    return {'version': match[1], 'compiled': match[2]}


def links(node, source=URL):
    result = []
    for a in node.iter(H+'a'):
        href = urljoin(source, a.get('href',''))
        p = urlsplit(href)
        if p.scheme not in ('http','https') or not p.hostname or p.username or p.password:
            raise ValueError('unsafe catalogue link')
        result.append({'label': text(a), 'url': href})
    return result


def record_rows(root):
    seen = set()
    for body in root.findall('.//' + H + 'table/' + H + 'tbody'):
        children = body.findall(H+'tr')
        if len(children) != 2:
            raise ValueError('changed catalogue row structure')
        cells = children[0].findall(H+'td')
        if len(cells) != 5 or not ID.fullmatch(cells[1].get('id','')):
            raise ValueError('changed catalogue field structure')
        key = cells[1].get('id')
        if key in seen:
            raise ValueError('duplicate upstream ID: '+key)
        seen.add(key)
        details = []
        block = children[1].find('.//' + H+'dl')
        if block is None:
            raise ValueError('missing bibliographic detail: '+key)
        label = None
        for node in block:
            if node.tag == H+'dt':
                label = text(node)
            elif node.tag == H+'dd' and label:
                details.append({'label': label, 'text': text(node), 'links': links(node)})
            else:
                raise ValueError('unexpected definition structure: '+key)
        if not details:
            raise ValueError('empty record details: '+key)
        yield key, cells, details


def norm(value):
    value = unicodedata.normalize('NFKD', value.casefold())
    return ' '.join(re.findall(r'[^\W_]+', ''.join(c for c in value if not unicodedata.combining(c)).replace('ʿ','').replace('ʾ',''), re.UNICODE))


def resolve_link(link, language, mapping):
    p = urlsplit(link['url'])
    match = TEXT.fullmatch(p.path)
    if p.hostname != urlsplit(BASE).hostname or not match or match[2] != language:
        raise ValueError('unexpected official text link: '+link['url'])
    filename = match[1] + '.xml'
    hit = mapping.get(filename)
    return {**link, 'upstream_filename': filename, 'edition_id': hit['id'] if hit else None,
            'edition_sha256': hit['sha256'] if hit else None,
            'status': 'pinned-exact' if hit else 'unresolved-official-link'}


def import_catalogue(raw, audit_raw, categories=(), *, expected_count=None):
    registry = registry_from_audit(audit_raw)
    audit = json.loads(audit_raw)
    by_id = {w['id']: w for w in registry['works']}
    mapping = {}
    for row in audit['records']:
        source, v = row['sources'], row['variants']
        key = source['upstream_filename']
        if key in mapping:
            raise ValueError('duplicate upstream filename')
        mapping[key] = by_id[v['work']+'.'+v['language']]
    root = xml(raw)
    release = rights_footer(root)
    # Release-specific linkage: do not claim new site links resolve to the old archive.
    same_release = release['version'] == registry['version']
    if not same_release:
        mapping = {}
    subjects = defaultdict(set)
    category_receipts = []
    for filename, category_raw in sorted(categories):
        croot = xml(category_raw)
        if rights_footer(croot) != release:
            raise ValueError('category release differs: '+filename)
        subject = filename.removesuffix('_by-a.xhtml').replace('_',' ')
        keys = {key for key, _, _ in record_rows(croot)}
        for key in keys:
            subjects[key].add(subject)
        category_receipts.append({'file': filename, 'sha256': digest(category_raw), 'records': len(keys)})
    records = []
    for key, cells, details in record_rows(root):
        author, title, ar, la, translator = map(text,cells)
        if not author or not title or not translator:
            raise ValueError('missing identity: '+key)
        # Display upstream wording verbatim, including uncertain attributions.
        sides = {lang: {'title': value, 'texts': [resolve_link(l,lang,mapping) for l in links(cell)]}
                 for lang,value,cell in [('ar',ar,cells[2]),('la',la,cells[3])]}
        record = {'id': 'alcorpus-catalogue:'+key, 'upstream_id': key, 'source_url': URL+'#'+key,
                  'author': author, 'title': title, 'translator': translator,
                  'subjects': sorted(subjects.pop(key, set())), 'languages': sides, 'details': details}
        # Upstream sequential IDs can be reassigned. Independent identity is a comparison key only.
        identity = [norm(author), norm(title), norm(ar), norm(la), norm(translator)]
        record['identity_sha256'] = digest(json.dumps(identity,ensure_ascii=False,separators=(',',':')).encode())
        records.append(record)
    if subjects:
        raise ValueError('category contains unknown records: '+str(sorted(subjects)))
    if expected_count is not None and len(records) != expected_count:
        raise ValueError('catalogue record count changed')
    if not records:
        raise ValueError('empty catalogue')
    if len({r['identity_sha256'] for r in records}) != len(records):
        raise ValueError('duplicate catalogue identity: review distinct rows before import')
    summary = Counter()
    for row in records:
        a,b = (row['languages'][s]['texts'] for s in ('ar','la'))
        summary['both' if a and b else 'arabic_only' if a else 'latin_only' if b else 'neither'] += 1
    official = [t for r in records for side in r['languages'].values() for t in side['texts']]
    return {'schema': 1, **release, 'source_url': URL, 'source_sha256': digest(raw),
            'licence': LICENSE, 'tier': 'B', 'rights_url': RIGHTS, 'rights_evidence': ABOUT,
            'credit': CREDIT, 'pinned_tei_revision': registry['revision'], 'pinned_audit_sha256': digest(audit_raw),
            'same_release': same_release, 'categories': category_receipts,
            'summary': dict(records=len(records), **summary, official_text_links=len(official),
                            pinned_links=sum(t['edition_id'] is not None for t in official),
                            distinct_pinned_editions=len({t['edition_id'] for t in official if t['edition_id']})),
            'records': records}


def comparison(old, new):
    if old.get('licence') != new.get('licence') or old.get('rights_url') != new.get('rights_url'):
        raise ValueError('rights drift: do not publish')
    a,b = ({r['identity_sha256']:r for r in x['records']} for x in (old,new))
    shared = a.keys() & b.keys()
    def changed(k):
        # Pin changes alone are not editorial changes, but retain them in changed records.
        return a[k] != b[k]
    return {'old_version':old['version'],'new_version':new['version'],
            'source_bytes_changed':old['source_sha256'] != new['source_sha256'],
            'added':sorted(b[k]['id'] for k in b.keys()-a.keys()),
            'removed':sorted(a[k]['id'] for k in a.keys()-b.keys()),
            'changed':sorted(b[k]['id'] for k in shared if changed(k)),
            'id_moves':sorted([a[k]['id'],b[k]['id']] for k in shared if a[k]['id'] != b[k]['id']),
            'status':'review-only'}


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('catalogue',type=Path); p.add_argument('audit',type=Path)
    p.add_argument('--categories',type=Path); p.add_argument('--expected-count',type=int)
    p.add_argument('--compare',type=Path,help='older generated catalogue; emit change report only')
    args=p.parse_args()
    categories=[] if args.categories is None else [(f.name,f.read_bytes()) for f in args.categories.glob('*_by-a.xhtml')]
    result=import_catalogue(args.catalogue.read_bytes(),args.audit.read_bytes(),categories,expected_count=args.expected_count)
    if args.compare:
        result=comparison(json.loads(args.compare.read_bytes()),result)
    print(json.dumps(result,ensure_ascii=False,indent=2,sort_keys=True))


if __name__=='__main__':
    main()
