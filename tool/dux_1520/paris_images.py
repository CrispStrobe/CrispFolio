"""Fetch the Dux Paris A-588 canvases in physical order, with a resumable cache."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import time
from urllib.error import HTTPError
from urllib.request import Request, urlopen

from PIL import Image

ARK = 'ark:/12148/bpt6k8703449v'
HOST = 'https://openapi.bnf.fr/'
MANIFEST = HOST + 'presentation/iiif/gallica/1.0.0/presentation/v3/' + ARK + '/manifest.json'


def get(url):
    request = Request(url, headers={'User-Agent': 'CrispFolio/1.0 (Dux research)'})
    for attempt in range(3):
        try:
            with urlopen(request, timeout=70) as response:
                return response.read()
        except (HTTPError, TimeoutError) as exc:
            if isinstance(exc, HTTPError) and exc.code not in (502, 503, 504):
                raise
            if attempt == 2:
                raise
            time.sleep(15 * (attempt + 1))


def acquire(root, scans):
    folder = root / 'intake' / 'bpt6k8703449v'
    folder.mkdir(parents=True, exist_ok=True)
    path = folder / 'manifest.json'
    data = path.read_bytes() if path.exists() else get(MANIFEST)
    items = json.loads(data)['items']
    if len(items) != 264:
        raise ValueError('Check canvas count before resuming')
    path.write_bytes(data)
    for scan in scans:
        if not 1 <= scan <= len(items):
            raise ValueError(scan)
        canvas = items[scan - 1]
        body = canvas['items'][0]['items'][0]['body']
        print('Canvas', scan, canvas['id'], body.get('service'), flush=True)
        services = body['service']
        if isinstance(services, dict):
            services = [services]
        service = next(s['id'] for s in services if s.get('type') == 'ImageService3')
        prefix = HOST + f'image/iiif/gallica/1.0.0/image/v3/{ARK}/'
        if not service.startswith(prefix) or not service[len(prefix):].strip('/').removeprefix('f').isdigit():
            raise ValueError(f'Confirm provider service for canvas {scan}: {service}')
        url = service.rstrip('/') + '/full/max/0/default.jpg'
        out = folder / f'{scan:05d}.jpg'
        meta = out.with_suffix('.json')
        highres = f'https://gallica.bnf.fr/{ARK}/f{scan}.highres'
        supplied = root / 'supplied' / out.name
        if os.environ.get('DUX_GALLICA_JPEG') == '1' and not supplied.exists() and not out.exists():
            url = highres
        if not out.exists():
            time.sleep(3)
            tmp = out.with_suffix('.part')
            if supplied.exists():
                url = highres
                tmp.write_bytes(supplied.read_bytes())
            else:
                try:
                    tmp.write_bytes(get(url))
                except (HTTPError, TimeoutError) as exc:
                    if url == highres or (isinstance(exc, HTTPError) and exc.code not in (502, 503, 504)):
                        raise
                    print('IIIF gateway unavailable, trying Gallica JPEG', flush=True)
                    url = highres
                    tmp.write_bytes(get(url))
            with Image.open(tmp) as im:
                im.verify()
            tmp.replace(out)
            time.sleep(out.stat().st_size / 180000)
        elif not meta.exists():
            raise ValueError(f'Unverified cached image {out}')
        if meta.exists() and json.loads(meta.read_bytes())['url'] == highres:
            url = highres
        if supplied.exists() and supplied.read_bytes() != out.read_bytes():
            raise ValueError(f'Local scan differs from cache {scan}')
        with Image.open(out) as im:
            im.load()
            if im.format != 'JPEG' or min(im.size) < 600:
                raise ValueError(f'Check image {scan}')
            record = dict(scan=scan, canvas=canvas['id'], url=url, size=im.size,
                          supplied=supplied.exists(),
                          sha256=hashlib.sha256(out.read_bytes()).hexdigest())
        if meta.exists() and json.loads(meta.read_bytes()) != json.loads(json.dumps(record)):
            raise ValueError(f'Changed canvas {scan}')
        meta.write_text(json.dumps(record))
        print(record, flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('root', type=Path)
    parser.add_argument('scans', type=int, nargs='+')
    args = parser.parse_args()
    acquire(args.root, args.scans)
