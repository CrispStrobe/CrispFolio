"""Review-pinned Berlin TEI, SCTA reading texts, and remaining Reichenau OCR pairs."""
import collections
import hashlib
import json
from pathlib import Path
import re
import urllib.request

from mirror_medieval_priority import (
    BLB, REPO, NS, ZERO, NCSA, HELD, checked_tei, fetch, materialize, publish, sha, xml, ET,
)
from mirror_reichenau import validate

REGISTRY = Path(__file__).with_name('medieval_followup_acquisition.json')
BYSA = 'https://creativecommons.org/licenses/by-sa/4.0'
SCTA_POLICY = 'https://scta.info/community/policy/cla/'


def berlin(meta, raw):
    root = checked_tei(raw, ZERO, meta, allow_terminal_placeholder=meta['placeholder'])
    ids = [' '.join(x.itertext()).strip() for x in root.findall('.//' + NS + 'msIdentifier/' + NS + 'idno')]
    if ids != meta['identifiers']:
        raise ValueError('Berlin shelfmark mismatch')
    surfaces = root.findall('.//' + NS + 'sourceDoc/' + NS + 'surface')
    if len(surfaces) != meta['pages'] + int(meta['placeholder']):
        raise ValueError('Berlin surface count mismatch')
    note = f"Partial CC0 transcription of {meta['pages']} surfaces; original documentary TEI."
    if meta['placeholder']:
        note += ' One empty trailing surface is retained in the XML.'
    spec = dict(variant=meta['language'] + '-tei', format='xml', url=meta['url'])
    rows = materialize(meta, [(spec, raw)], 'partial-transcription', 'CC0-1.0', note)
    rows[0][1].update(language=meta['language'], tier='A')
    return rows


def scta_sections(raw):
    """Return independently cleared components; hold each missing or conflicting header."""
    root = xml(raw)
    if root.tag != NS + 'teiCorpus' or any(e.tag != NS + 'TEI' for e in root):
        raise ValueError('Expected SCTA corpus of individual TEI documents')
    groups = collections.defaultdict(list)
    held = []
    for doc in root:
        headers = doc.findall(NS + 'teiHeader')
        grants = set()
        for header in headers:
            notice = ET.tostring(header, encoding='unicode')
            urls = set(re.findall(r'https?://creativecommons\.org/((?:licenses|publicdomain)/[a-z-]+/[0-9.]+)', notice))
            if len(urls) != 1 or re.search(r'research.only|no.derivatives|all rights reserved|by[- ](?:nc[- ])?nd\b', notice, re.I):
                grants.add(None)
            else:
                grants.add('https://creativecommons.org/' + urls.pop())
        grant = next(iter(grants)) if len(grants) == 1 else None
        if grant in (NCSA, BYSA) and any(''.join(body.itertext()).strip() for body in doc.iter(NS + 'body')):
            groups[grant].append(doc)
        else:
            held.append(doc.findtext('.//' + NS + 'titleStmt/' + NS + 'title') or 'Untitled')
    return groups, held


def scta(meta, raw, allowlist):
    if meta['id'] not in allowlist or len(raw) != meta['bytes'] or sha(raw) != meta['sha256']:
        raise ValueError('SCTA work not approved for offline reading or source changed')
    groups, held = scta_sections(raw)
    if {g: len(v) for g, v in groups.items()} != meta['coverage'] or held != meta['held']:
        raise ValueError('SCTA component rights or coverage changed')
    total = sum(len(v) for v in groups.values()) + len(held)
    result = []
    for grant, docs in groups.items():
        licence = 'CC-BY-NC-SA-4.0' if grant == NCSA else 'CC-BY-SA-4.0'
        suffix = '' if grant == NCSA else '-by-sa'
        complete = len(docs) == total
        if complete:
            data = raw
        else:
            root = ET.Element(NS + 'teiCorpus')
            root.extend(docs)
            data = ET.tostring(root, encoding='utf-8', xml_declaration=True)
        checked_tei(data, grant)
        editors = sorted({' '.join(e.itertext()).strip() for doc in docs
                          for e in doc.findall('.//' + NS + 'titleStmt/' + NS + 'editor')
                          if ''.join(e.itertext()).strip()})
        status = dict(collections.Counter((e.find(NS + 'revisionDesc').get('status') or 'unspecified')
                          if e.find(NS + 'revisionDesc') is not None else 'unspecified'
                          for doc in docs for e in doc.findall(NS + 'teiHeader')))
        credit = 'Scholastic Commentaries and Texts Archive (SCTA); ' + licence
        if editors:
            credit += '; editors: ' + ', '.join(editors)
        note = f"SCTA canonical reading text; {len(docs)}/{total} TEI documents. Revision status: {status}."
        if not complete:
            note += ' Re-serialized eligible TEI documents only; see original headers and held component register.'
        item = dict(author_id=meta['author_id'], author=meta['author'], work='scta-' + meta['id'].lower(),
                    source='scta-reading' + suffix, title=meta['title'], edition=f"SCTA reading text ({len(docs)}/{total} components)",
                    year='', credit=credit, source_url='https://scta.info/resource/' + meta['id'],
                    rights_uri=grant+'/', rights_evidence=SCTA_POLICY)
        rows = materialize(item, [(dict(variant='la-tei', format='xml', url=meta['url']), data)],
                           'reading-text-tei', licence, note)
        rows[0][1].update(tier='B', reader_id='scta.' + meta['id'].lower() + suffix,
                          components=len(docs), total_components=total)
        result.extend(rows)
    return result


def reichenau(item):
    ident = item['source'].removeprefix('blb-')
    base = f'https://{BLB}/blbtra/download/ftpack'
    plain = fetch(f'{base}/plain/{ident}', BLB)
    if plain.lstrip().lower().startswith((b'<!doctype', b'<html')):
        raise ValueError('HTML instead of OCR')
    alto = fetch(f'{base}/alto/{ident}', BLB)
    pages = validate(item, plain, alto)
    lang = item.get('language', 'und')
    rows = materialize(item, [(dict(variant=lang+'-ocr', format='txt', url=f'{base}/plain/{ident}'), plain),
                              (dict(variant=lang+'-alto', format='xml', url=f'{base}/alto/{ident}'), alto)],
                       'raw-ocr', 'public_domain', f'Uncorrected BLB machine recognition. ALTO contains {pages} page records. Catalogue attribution. Check readings against the scan.')
    for _, v, _ in rows:
        v.update(language=lang, tier='A')
    return rows


def verify_batch(rows):
    from huggingface_hub.utils import HfHubHTTPError
    for _, v, _ in rows:
        print("Verified", v["path"], v["bytes"], v["sha256"], flush=True)
    for attempt in range(3):
        try:
            revision = publish(rows, REGISTRY)
            break
        except HfHubHTTPError as e:
            if attempt == 2 or e.response.status_code not in (409, 412):
                raise
            print('Concurrent HF commit; reloading catalogue', flush=True)
    for _, v, _ in rows:
        url = f'https://huggingface.co/datasets/{REPO}/resolve/{revision}/{v["path"]}'
        digest = hashlib.sha256(); size = 0
        with urllib.request.urlopen(url, timeout=120) as response:
            while block := response.read(1024 * 1024):
                digest.update(block); size += len(block)
        if size != v['bytes'] or digest.hexdigest() != v['sha256']:
            raise ValueError('independent read-back mismatch ' + v['path'])
    print('Independent verification passed', len(rows), revision, flush=True)


def stage_files(rows, output):
    """Materialize validated files locally without requiring an HF write token."""
    for _, v, raw in rows:
        path = output / v['path']
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_bytes(raw)
        if path.stat().st_size != v['bytes'] or sha(path.read_bytes()) != v['sha256']:
            raise ValueError('staged payload checksum mismatch: ' + v['path'])
        print('Staged', v['path'], v['bytes'], v['sha256'])
    print(
        json.dumps(
            {'staged': len(rows), 'bytes': sum(v['bytes'] for _, v, _ in rows), 'output': str(output)},
            ensure_ascii=False,
        )
    )


def main():
    import argparse

    parser = argparse.ArgumentParser()
    parser.add_argument('--stage', type=Path, help='validate and write locally without publishing')
    parser.add_argument('--only', action='append', choices=('berlin', 'scta', 'blb'),
                        help='restrict work to the selected acquisition category')
    args = parser.parse_args()
    registry = json.loads(REGISTRY.read_text())
    allowlist = {w['id'] for w in json.loads(REGISTRY.with_name('scta_works.json').read_text())['works'] if not w.get('excluded_reason')}
    categories = set(args.only or (['scta'] if args.stage else ['berlin', 'scta', 'blb']))
    if args.stage:
        rows = []
        if 'berlin' in categories:
            for meta in registry['berlin']:
                try:
                    rows.extend(berlin(meta, fetch(meta['url'], 'labcontent.sbb.berlin')))
                except HELD as e:
                    print('Held Berlin', meta['edition'], str(e), flush=True)
        if 'scta' in categories:
            for meta in registry['scta']:
                try:
                    rows.extend(scta(meta, fetch(meta['url'], 'scta.info'), allowlist))
                except HELD as e:
                    print('Held SCTA', meta['id'], str(e), flush=True)
        if 'blb' in categories:
            for item in registry['blb']['candidates']:
                ident = item['source'][4:]
                try:
                    new = reichenau(item)
                except HELD as e:
                    print('Held BLB', ident, str(e), flush=True)
                    continue
                rows.extend(new)
                print('Acquired BLB', ident, sum(v['bytes'] for _, v, _ in new), flush=True)
        if not rows:
            raise SystemExit('No files staged')
        stage_files(rows, args.stage)
        return
    from huggingface_hub import HfApi
    existing = HfApi().list_repo_files(REPO, repo_type='dataset')
    blb = {m[1] for p in existing if (m := re.search(r'/blb-(\d+)/[^/]+-ocr\.txt$', p))}
    rows = []
    if 'berlin' in categories:
        for meta in registry['berlin']:
            try:
                rows.extend(berlin(meta, fetch(meta['url'], 'labcontent.sbb.berlin')))
            except HELD as e:
                print('Held Berlin', meta['edition'], str(e), flush=True)
    if 'scta' in categories:
        for meta in registry['scta']:
            try:
                rows.extend(scta(meta, fetch(meta['url'], 'scta.info'), allowlist))
            except HELD as e:
                print('Held SCTA', meta['id'], str(e), flush=True)
    if rows:
        verify_batch(rows)
    if 'blb' in categories:
        rows = []; size = 0
        for item in registry['blb']['candidates']:
            ident = item['source'][4:]
            if ident in blb:
                print('Already mirrored', ident, flush=True)
                continue
            try:
                new = reichenau(item)
            except HELD as e:
                print('Held BLB', ident, str(e), flush=True)
                continue
            amount = sum(v['bytes'] for _, v, _ in new)
            if rows and (size + amount > 350_000_000 or len(rows) >= 30):
                verify_batch(rows); rows = []; size = 0
            rows.extend(new); size += amount
            print('Acquired BLB', ident, amount, flush=True)
        if rows:
            verify_batch(rows)


if __name__ == '__main__':
    main()
