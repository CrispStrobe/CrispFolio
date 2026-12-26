#!/usr/bin/env python3
"""Rights-gated acquisition of medieval facsimiles, never catalogue scraping.

Default: validate registry offline. With --audit, fetch manifests only.
With --download N, save up to N canvases per selected witness (explicit selection
required); --all-pages is an explicit opt-in. Prefer institutional bulk exports
such as MDZ DaFo for large high-resolution jobs. No upload is performed.
"""
import argparse
import hashlib
import json
import re
import sys
import time
from pathlib import Path
from urllib.parse import urlsplit
from urllib.request import HTTPRedirectHandler, Request, build_opener

REGISTRY = Path(__file__).resolve().parents[1] / 'app/assets/medieval_sources.json'
LICENSES = {
    'https://creativecommons.org/publicdomain/mark/1.0/',
    'https://creativecommons.org/publicdomain/zero/1.0/',
    'https://creativecommons.org/licenses/by/3.0/',
    'https://creativecommons.org/licenses/by/4.0/',
}
HOSTS = {
    'mdz': {'api.digitale-sammlungen.de'},
    'fragmentarium': {'fragmentarium.ms'},
    'fragmentarium-leuven': {'fragmentarium.ms', 'lib.is'},
    'fragmentarium-ghent': {'fragmentarium.ms', 'adore.ugent.be'},
    'fragmentarium-leipzig': {'fragmentarium.ms', 'iiif.ub.uni-leipzig.de'},
}
RIGHTS = ('rights', 'license')


def canonical(value):
    if not isinstance(value, str):
        raise ValueError('rights must be an explicit licence URI')
    value = value.strip()
    if value.startswith('http://'):
        value = 'https://' + value[7:]
    return value.rstrip('/') + '/'


def sha(data):
    return hashlib.sha256(data).hexdigest()


def url_ok(url, hosts):
    u = urlsplit(url)
    return (u.scheme == 'https' and u.hostname in hosts and not u.username
            and not u.password and u.port in (None, 443) and not u.fragment)


def validate_registry(doc):
    if doc.get('version') != 1 or not isinstance(doc.get('witnesses'), list):
        raise ValueError('unsupported registry')
    ids = set()
    for entry in doc['witnesses']:
        ident = entry['id']
        if not re.fullmatch(r'[a-z0-9][a-z0-9-]*', ident) or ident in ids:
            raise ValueError(f'bad or duplicate witness id: {ident}')
        ids.add(ident)
        for key in ('title', 'author', 'shelfmark', 'source', 'editorial_status', 'group'):
            if not isinstance(entry.get(key), str) or not entry[key].strip():
                raise ValueError(f'{ident}: missing {key}')
        if entry['status'] not in ('cleared', 'restricted', 'pending'):
            raise ValueError(f'{ident}: invalid status')
        if urlsplit(entry['source']).scheme != 'https':
            raise ValueError(f'{ident}: source must be HTTPS')
        if entry['status'] != 'cleared':
            continue
        if entry['provider'] == 'wroclaw':
            # PDFs are checked by the document importer, never as IIIF canvases.
            import mirror_medieval_texts as mirror
            pdf, = json.loads(mirror.REGISTRY.read_bytes())['documents']
            mirror.validate_path(pdf)
            if (ident != 'wroclaw-if724' or entry['shelfmark'] != 'Wrocław I F 724'
                    or entry.get('manifest') or not entry.get('credit') or not entry.get('checked')
                    or entry.get('source') != mirror.PDF_RECORD
                    or entry.get('rights_evidence') != mirror.PDF_RECORD
                    or entry.get('image_rights') != pdf['rights_uri']
                    or entry.get('pdf_url') != mirror.PDF_URL + '#page=166'
                    or entry.get('pdf_sha256') != pdf['sha256']
                    or entry.get('pdf_pages') != pdf['pages']):
                raise ValueError('unreviewed Wrocław document')
            continue
        if entry['provider'] not in HOSTS or not url_ok(entry['manifest'], HOSTS[entry['provider']]):
            raise ValueError(f'{ident}: unsupported manifest provider')
        if canonical(entry['image_rights']) not in LICENSES:
            raise ValueError(f'{ident}: image licence not permissive')
        if not entry.get('credit') or not entry.get('checked') or not entry.get('rights_evidence'):
            raise ValueError(f'{ident}: missing rights evidence')
        if not re.fullmatch(r'[0-9a-f]{64}', entry.get('manifest_sha256', '')):
            raise ValueError(f'{ident}: missing snapshot hash')
        if not isinstance(entry.get('canvases'), int) or entry['canvases'] <= 0:
            raise ValueError(f'{ident}: missing canvas count')


def explicit_rights(node):
    if isinstance(node, dict):
        for key, value in node.items():
            if key in RIGHTS:
                if isinstance(value, list):
                    if not value:
                        raise ValueError('empty nested rights')
                    for item in value:
                        yield canonical(item)
                else:
                    yield canonical(value)
            elif key not in ('metadata', 'description', 'requiredStatement', '@context'):
                yield from explicit_rights(value)
    elif isinstance(node, list):
        for item in node:
            yield from explicit_rights(item)


def get_id(node):
    return node.get('id', node.get('@id'))


def page_records(entry, manifest):
    """Validate all explicit rights, identity, all canvases and painting image URLs.
    Use declared originals; no guessing a URL or mistaking OCR for a painting.
    """
    if get_id(manifest) != entry['manifest']:
        raise ValueError('manifest identity changed')
    top = [canonical(manifest[k]) for k in RIGHTS if k in manifest]
    if not top or any(right != canonical(entry['image_rights']) for right in top):
        raise ValueError('manifest image rights missing or changed')
    if any(right not in LICENSES for right in explicit_rights(manifest)):
        raise ValueError('nonpermissive or ambiguous nested rights')
    if 'sequences' in manifest:
        if len(manifest['sequences']) != 1:
            raise ValueError('multiple sequences require individual review')
        canvases = manifest['sequences'][0]['canvases']
        v3 = False
    else:
        canvases = manifest['items']
        v3 = True
    if len(canvases) != entry['canvases']:
        raise ValueError('canvas count changed; update reviewed registry')
    hosts = HOSTS[entry['provider']]
    seen = set()
    pages = []
    for i, canvas in enumerate(canvases, 1):
        cid = get_id(canvas)
        if not cid or cid in seen:
            raise ValueError('missing or duplicate canvas identity')
        seen.add(cid)
        if v3:
            bodies = [a['body'] for p in canvas.get('items', []) for a in p.get('items', [])
                      if a.get('motivation') == 'painting']
        else:
            bodies = [a['resource'] for a in canvas.get('images', [])
                      if a.get('motivation') in ('sc:painting', 'painting')]
        if len(bodies) != 1 or not isinstance(bodies[0], dict):
            raise ValueError(f'canvas {i}: expected a single painting image')
        body = bodies[0]
        address = get_id(body)
        if not address or not url_ok(address, hosts) or body.get('format') != 'image/jpeg':
            raise ValueError(f'canvas {i}: unsupported or untrusted image')
        pages.append({'index': i, 'canvas': cid, 'label': canvas.get('label', str(i)),
                      'url': address, 'width': canvas.get('width'), 'height': canvas.get('height')})
    return pages


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, req, fp, code, msg, headers, newurl):
        raise ValueError('redirect requires review: ' + newurl)


def fetch(url, hosts, max_bytes, media_type):
    if not url_ok(url, hosts):
        raise ValueError('unexpected URL origin')
    request = Request(url, headers={'User-Agent': 'CrispFolio medieval research acquisition/1.0',
                                    'Accept': media_type})
    with build_opener(NoRedirect()).open(request, timeout=60) as response:
        if not url_ok(response.geturl(), hosts):
            raise ValueError('unexpected response origin')
        data = response.read(max_bytes + 1)
        if len(data) > max_bytes:
            raise ValueError('response exceeds size limit')
        if media_type == 'image/jpeg':
            if response.headers.get_content_type() != media_type or not data.startswith(b'\xff\xd8'):
                raise ValueError('not a JPEG')
        elif response.headers.get_content_type() not in ('application/json', 'application/ld+json'):
            raise ValueError('not JSON')
        return data


def write_atomic(path, data):
    tmp = path.with_suffix(path.suffix + '.part')
    tmp.write_bytes(data)
    tmp.replace(path)


def acquire(entry, out, number=0, start=1, pause=1.0):
    if entry['status'] != 'cleared':
        raise ValueError('not cleared: ' + entry['id'])
    if entry['provider'] not in HOSTS:
        raise ValueError('non-IIIF document: use mirror_medieval_texts.py')
    hosts = HOSTS[entry['provider']]
    raw = fetch(entry['manifest'], hosts, 16_000_000, 'application/json')
    manifest = json.loads(raw)
    pages = page_records(entry, manifest)
    directory = out / entry['id']
    directory.mkdir(parents=True, exist_ok=True)
    # Keep raw source manifest local; its metadata may have a separate licence.
    write_atomic(directory / 'manifest.json', raw)
    receipt = {'id': entry['id'], 'source': entry['source'], 'manifest': entry['manifest'],
               'image_rights': entry['image_rights'], 'credit': entry['credit'],
               'manifest_sha256': sha(raw), 'canvas_count': len(pages), 'images': []}
    receipt_path = directory / 'receipt.json'
    if receipt_path.exists():
        previous = json.loads(receipt_path.read_bytes())
        if previous.get('manifest_sha256') == receipt['manifest_sha256']:
            receipt['images'] = previous['images']
    done = {p['index']: p for p in receipt['images']}
    write_atomic(receipt_path, json.dumps(receipt, ensure_ascii=False, indent=2).encode())
    if not number:
        return receipt
    if not 1 <= start <= len(pages):
        raise ValueError('start outside the manifest')
    selected = pages[start-1:] if number == -1 else pages[start-1:start-1+number]
    for page in selected:
        path = directory / f"{page['index']:05d}.jpg"
        old = done.get(page['index'])
        if old and path.exists() and old['sha256'] == sha(path.read_bytes()):
            continue
        time.sleep(pause)
        data = fetch(page['url'], hosts, 80_000_000, 'image/jpeg')
        write_atomic(path, data)
        done[page['index']] = {**page, 'file': path.name, 'sha256': sha(data), 'bytes': len(data)}
        receipt['images'] = sorted(done.values(), key=lambda p: p['index'])
        write_atomic(receipt_path, json.dumps(receipt, ensure_ascii=False, indent=2).encode())
    return receipt


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--registry', type=Path, default=REGISTRY)
    parser.add_argument('--out', type=Path, default=Path('medieval-local'))
    parser.add_argument('--id', action='append', default=[])
    parser.add_argument('--audit', action='store_true')
    downloads = parser.add_mutually_exclusive_group()
    downloads.add_argument('--download', type=int, default=0, metavar='N')
    downloads.add_argument('--all-pages', action='store_true')
    parser.add_argument('--start', type=int, default=1)
    args = parser.parse_args()
    doc = json.loads(args.registry.read_bytes())
    validate_registry(doc)
    entries = doc['witnesses']
    if not (args.audit or args.download or args.all_pages):
        print(f'{len(entries)} witness records; registry valid')
        return 0
    if args.download < 0 or args.start < 1:
        parser.error('positive page limits required')
    if (args.download or args.all_pages) and not args.id:
        parser.error('image downloads require explicit --id selection')
    known = {e['id'] for e in entries}
    if set(args.id) - known:
        parser.error('unknown witness id: ' + ', '.join(set(args.id) - known))
    selected = [e for e in entries if e['id'] in args.id or not args.id and e['status'] == 'cleared' and e['provider'] in HOSTS]
    failures = 0
    for entry in selected:
        try:
            r = acquire(entry, args.out, -1 if args.all_pages else args.download, args.start)
            print(f"{entry['id']}: {r['canvas_count']} canvases, {len(r['images'])} images saved")
        except (OSError, ValueError, KeyError, TypeError) as exc:
            print(f"{entry['id']}: {exc}", file=sys.stderr)
            failures += 1
    return bool(failures)


if __name__ == '__main__':
    sys.exit(main())
