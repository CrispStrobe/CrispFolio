"""Fetch the Dux Paris A-588 canvases in physical order, with a resumable cache."""
import argparse
import csv
import hashlib
import json
import os
from pathlib import Path
import time
from urllib.error import HTTPError
from urllib.parse import urlsplit
from urllib.request import Request, urlopen

from PIL import Image

ARK = 'ark:/12148/bpt6k8703449v'
HOST = 'https://openapi.bnf.fr/'
MANIFEST = HOST + 'presentation/iiif/gallica/1.0.0/presentation/v3/' + ARK + '/manifest.json'


def pdf_receipts(folder, canvases):
    source, index = folder / 'source.json', folder / 'index.csv'
    if not source.exists() and not index.exists():
        return {}
    origin = json.loads(source.read_text())
    url = urlsplit(origin['download_url'])
    if (url.scheme != 'https' or url.hostname != 'gallica.bnf.fr'
            or not url.path.startswith(f'/{ARK}/') or not url.path.endswith('.pdf')):
        raise ValueError('Expected a PDF for the same Gallica volume')
    with index.open(newline='') as f:
        rows = list(csv.DictReader(f))
    if len(rows) != len(canvases):
        raise ValueError('PDF index must cover the complete IIIF manifest')
    result = {}
    for scan, (row, canvas) in enumerate(zip(rows, canvases), 1):
        page = scan + origin['pdf_cover_and_notice_pages']
        if (row['iiif_canvas_url'] != canvas['id'] or int(row['gallica_scan']) != scan
                or int(row['pdf_page']) != page):
            raise ValueError(f'PDF and IIIF canvas disagree at scan {scan}')
        result[scan] = dict(
            url=origin['download_url'], page=page, pdf_sha256=origin['pdf_sha256'],
            sha256=row['sha256'], dimensions=[int(row['image_width']), int(row['image_height'])],
        )
    return result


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
    receipts = pdf_receipts(root / 'supplied', items)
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
        if service.rstrip('/') != f'{prefix}f{scan}':
            raise ValueError(f'Confirm provider service for canvas {scan}: {service}')
        url = service.rstrip('/') + '/full/max/0/default.jpg'
        out = folder / f'{scan:05d}.jpg'
        meta = out.with_suffix('.json')
        highres = f'https://gallica.bnf.fr/{ARK}/f{scan}.highres'
        supplied = root / 'supplied' / out.name
        receipt = receipts.get(scan)
        if receipt is not None and not supplied.exists() and not out.exists():
            raise ValueError(f'Missing extracted PDF scan {scan}')
        if os.environ.get('DUX_GALLICA_JPEG') == '1' and not supplied.exists() and not out.exists():
            url = highres
        raster = out
        if not out.exists():
            tmp = out.with_suffix('.part')
            raster = tmp
            if supplied.exists():
                if receipt is None:
                    url = highres
                tmp.write_bytes(supplied.read_bytes())
            else:
                time.sleep(3)
                try:
                    tmp.write_bytes(get(url))
                except (HTTPError, TimeoutError) as exc:
                    if url == highres or (isinstance(exc, HTTPError) and exc.code not in (502, 503, 504)):
                        raise
                    print('IIIF gateway unavailable, trying Gallica JPEG', flush=True)
                    url = highres
                    tmp.write_bytes(get(url))
        elif not meta.exists() and receipt is None:
            raise ValueError(f'Unverified cached image {out}')
        if meta.exists() and json.loads(meta.read_bytes())['url'] == highres:
            url = highres
        if supplied.exists() and supplied.read_bytes() != raster.read_bytes():
            raise ValueError(f'Local scan differs from cache {scan}')
        with Image.open(raster) as im:
            im.load()
            if im.format != 'JPEG' or (receipt is None and min(im.size) < 600):
                raise ValueError(f'Check image {scan}')
            checksum = hashlib.sha256(raster.read_bytes()).hexdigest()
            if receipt is not None:
                if receipt['sha256'] != checksum or receipt['dimensions'] != list(im.size):
                    raise ValueError(f'Extracted JPEG differs from the PDF index for scan {scan}')
                ratio = (im.width / im.height) / (canvas['width'] / canvas['height'])
                if abs(ratio - 1) > 0.03:
                    raise ValueError(f'Check PDF/IIIF aspect ratio for scan {scan}')
            record = dict(scan=scan, canvas=canvas['id'], url=url, size=im.size,
                          supplied=supplied.exists() or receipt is not None, sha256=checksum)
            if receipt is not None:
                record['source_pdf'] = {key: receipt[key] for key in ('url', 'page', 'pdf_sha256')}
        if meta.exists() and json.loads(meta.read_bytes()) != json.loads(json.dumps(record)):
            raise ValueError(f'Changed canvas {scan}')
        if raster != out:
            raster.replace(out)
            if not supplied.exists():
                time.sleep(out.stat().st_size / 180000)
        tmp_meta = meta.with_suffix('.json.part')
        tmp_meta.write_text(json.dumps(record))
        tmp_meta.replace(meta)
        print(record, flush=True)


if __name__ == '__main__':
    parser = argparse.ArgumentParser()
    parser.add_argument('root', type=Path)
    parser.add_argument('scans', type=int, nargs='+')
    args = parser.parse_args()
    acquire(args.root, args.scans)
