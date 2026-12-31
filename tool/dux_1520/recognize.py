#!/usr/bin/env python3
"""Recognize the 1520 Dux from MDZ scans, with page and line provenance."""
import argparse
from bisect import bisect_right
from concurrent.futures import ThreadPoolExecutor
from hashlib import file_digest
import json
import os
from math import ceil, floor
from pathlib import Path
import re
from statistics import median
import subprocess
import xml.etree.ElementTree as ET

from PIL import Image
import torch
from kraken.configs import RecognitionInferenceConfig
from kraken.containers import BBoxLine, Segmentation
from kraken.ketos.util import to_ptl_device
from kraken.tasks import RecognitionTaskModel

MDZ = 'https://api.digitale-sammlungen.de'
# The printed chapter table changes over to a narrower, three-column index on scan 239.
BAMBERG_INDEX_GUTTERS = {237: (0.46,), 238: (0.55,), 239: (0.46, 0.655),
                         240: (0.435, 0.695), 241: (0.325, 0.575),
                         242: (0.415, 0.665), 243: (0.33, 0.57)}
BOX = re.compile(r'(?:^|;\s*)bbox (\d+) (\d+) (\d+) (\d+)')


def box(node):
    return tuple(map(int, BOX.search(node.get('title', '')).groups()))


def fetch(url, destination):
    if destination.exists():
        return True
    scratch = destination.with_suffix(destination.suffix + f'.{os.getpid()}.part')
    result = subprocess.run(['curl', '-fsSL', '--connect-timeout', '6', '--max-time', '20',
                             '--retry', '1', '--retry-max-time', '24', url, '-o', str(scratch)],
                            capture_output=True)
    if result.returncode == 0 and scratch.stat().st_size:
        scratch.replace(destination)
        return True
    scratch.unlink(missing_ok=True)
    return False


def acquire(job):
    witness, scan, cache = job
    tree = cache / witness
    tree.mkdir(parents=True, exist_ok=True)
    stem = f'{witness}_{scan:05d}'
    image = tree / f'{scan:05d}.jpg'
    service = f'{MDZ}/iiif/image/v3/{stem}'
    for suffix in ('full/,2400/0/default.jpg', 'full/max/0/default.jpg', 'full/1200,/0/default.jpg'):
        if fetch(f'{service}/{suffix}', image):
            break
    else:
        raise OSError('image unavailable')
    hocr = tree / f'{scan:05d}.hocr'
    fallback = tree / f'{scan:05d}-tesseract.hocr'
    if fetch(f'{MDZ}/ocr/{witness}/{scan}', hocr):
        try:
            with hocr.open() as stream:
                if 'ocr_line' in stream.read():
                    ET.parse(hocr)
                    return image, hocr, 'MDZ hOCR'
        except (ET.ParseError, UnicodeError):
            pass
    if not fallback.exists():
        result = subprocess.run(['tesseract', str(image), 'stdout', '-l', 'eng', '--psm', '3', 'hocr'],
                                check=True, capture_output=True)
        fallback.write_bytes(result.stdout)
    return image, fallback, 'Tesseract layout'


def words(line):
    return [(box(node), ' '.join(''.join(node.itertext()).split()))
            for node in line.iter() if node.get('class') == 'ocrx_word' and BOX.search(node.get('title', ''))]


def repeated_gutters(lines, width, height):
    """Find persistent gaps with substantial text to either side on the same row."""
    bands = {}
    for line in lines:
        for (x0, y0, x1, y1), _ in words(line):
            if 0.1 * height < y0 < 0.9 * height:
                bands.setdefault(round((y0 + y1) / (0.024 * height)), []).append((x0, x1))
    support = [0] * 100
    usable = 0
    for band in bands.values():
        if len(band) < 6:
            continue
        band.sort()
        if band[-1][1] - band[0][0] < width * 0.50:
            continue
        usable += 1
        for (_, right), (left, _) in zip(band[2:-3], band[3:-2]):
            if 0.028 * width < left - right < 0.18 * width:
                for position in range(max(20, ceil(right / width * 100)), min(81, floor(left / width * 100))):
                    support[position] += 1
    threshold = max(8, ceil(0.48 * usable))
    runs = []
    for position, hits in enumerate(support):
        if hits >= threshold:
            if not runs or runs[-1][-1] != position - 1:
                runs.append([])
            runs[-1].append(position)
    peaks = sorted((max(support[i] for i in run), median(run) / 100) for run in runs if len(run) >= 2)
    result = []
    for _, position in reversed(peaks):
        if all(abs(position - other) >= 0.16 for other in result):
            result.append(position)
    return tuple(sorted(result[:2]))


def crop_page(witness, scan, files, layout_mode='pilot', diagnostics=None):
    image, hocr, origin = files
    root = ET.parse(hocr)
    page = next(node for node in root.iter() if node.get('class') == 'ocr_page')
    _, _, width, height = box(page)
    lines = [node for node in page.iter() if 'ocr_line' in node.get('class', '').split()
             and BOX.search(node.get('title', ''))]
    wide = [b for node in lines for b in [box(node)]
            if b[2] - b[0] > width * 0.54 and b[1] > height * 0.085 and b[3] < height * 0.94]
    if len(wide) >= 12:
        left, right = median(b[0] for b in wide), median(b[2] for b in wide)
        first = min(b[1] for b in wide)
    else:
        left, right, first = 0, width, 0
    gutters = BAMBERG_INDEX_GUTTERS.get(scan, ()) if witness == 'bsb11396763' else ()
    if layout_mode == 'adaptive' and not gutters:
        gutters = repeated_gutters(lines, width, height)
    rows = []
    with image.open('rb') as binary:
        image_sha = file_digest(binary, 'sha256').hexdigest()
    with Image.open(image) as source:
        image_size = source.size
        for index, line in enumerate(lines):
            x0, y0, x1, y1 = box(line)
            if y1 - y0 < 0.0035 * height or x1 - x0 < 0.008 * width:
                continue
            by_region = {}
            for (wx0, wy0, wx1, wy1), token in words(line):
                center = (wx0 + wx1) / 2
                if witness == 'bsb11396763' and scan == 243 and y0 > 0.50 * height:
                    region = 'colophon'
                elif gutters:
                    region = ('running-head' if y1 < 0.092 * height else
                              f'index-{bisect_right(gutters, center / width) + 1}')
                elif y1 < first and y0 < 0.095 * height:
                    region = 'running-head'
                elif center < left - 0.004 * width and wx1 <= left:
                    region = 'margin-left'
                elif center > right + 0.006 * width and wx0 >= right - 0.007 * width:
                    region = 'margin-right'
                else:
                    region = 'body'
                by_region.setdefault(region, []).append(((wx0, wy0, wx1, wy1), token))
            for region, grouped in by_region.items():
                boxes = [b for b, _ in grouped]
                x0 = max(0, min(b[0] for b in boxes) - 2)
                x1 = min(width, max(b[2] for b in boxes) + 2)
                y0 = max(0, min(b[1] for b in boxes) - 1)
                y1 = min(height, max(b[3] for b in boxes) + 1)
                coords = (floor(x0 * source.width / width), floor(y0 * source.height / height),
                          ceil(x1 * source.width / width), ceil(y1 * source.height / height))
                if coords[0] >= coords[2] or coords[1] >= coords[3]:
                    continue
                key = f'{witness}-{scan:05d}-{index:03d}-{region}'
                rows.append(dict(id=key, bbox=coords, region=region, scan=scan,
                                 layout=origin, library_ocr=' '.join(t for _, t in grouped)))
    rows.sort(key=lambda row: (row['bbox'][1], row['bbox'][0]))
    if diagnostics is not None:
        body = [r for r in rows if r['region'] == 'body']
        steps = [b['bbox'][1] - a['bbox'][1] for a, b in zip(body, body[1:])
                 if b['bbox'][1] > a['bbox'][1]]
        typical = median(steps) if steps else 0
        diagnostics.update(
            gutters=list(gutters), detected_lines=len(lines), cropped_lines=len(rows),
            flags=[
                *(['no-lines'] if not rows else []),
                *(['lines-without-crops'] if len(rows) < len(lines) * 0.9 else []),
                *(['large-body-line-gap'] if len(steps) >= 12 and max(steps) > 2.8 * typical else []),
                *(['multiple-columns'] if gutters else []),
            ],
        )
    return rows, image_sha, image_size


def recognize(model, image, records):
    direction = 'horizontal-lr'
    regions = [BBoxLine(id=r['id'], bbox=r['bbox'], text_direction=direction) for r in records]
    layout = Segmentation(type='bbox', imagename=None, text_direction=direction,
                          script_detection=False, lines=regions)
    if not records:
        return []
    with Image.open(image) as source, torch.inference_mode():
        predictions = list(model.net.predict(im=source.convert('RGB'), segmentation=layout))
    return [{**row, 'prediction': prediction.prediction}
            for row, prediction in zip(records, predictions, strict=True)]


def dump(path, payload):
    scratch = path.with_suffix('.tmp')
    scratch.write_text(json.dumps(payload, ensure_ascii=False) + '\n')
    scratch.replace(path)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--root', type=Path, default=Path.cwd())
    parser.add_argument('--weights', default='base-small.safetensors')
    parser.add_argument('--output', default='stock')
    parser.add_argument('--line-batch-size', type=int, default=8)
    parser.add_argument('--batch-pages', type=int, default=12)
    parser.add_argument('--device', default='cuda:0')
    parser.add_argument('--layout-mode', choices=('pilot', 'adaptive'), default='pilot')
    parser.add_argument('witness_ranges', nargs='+', help='MDZ id:first:last, inclusive')
    args = parser.parse_args()
    root = args.root.resolve()
    cache = root / 'intake'
    output = root / 'out' / args.output
    output.mkdir(parents=True, exist_ok=True)
    weights = root / args.weights
    with weights.open('rb') as stream:
        model_sha = file_digest(stream, 'sha256').hexdigest()
    model = None
    for interval in args.witness_ranges:
        witness, first, last = interval.split(':')
        destination = output / witness
        destination.mkdir(exist_ok=True)
        pages = []
        for scan in range(int(first), int(last) + 1):
            checkpoint = destination / f'{scan:05d}.json'
            if not checkpoint.exists():
                pages.append(scan)
                continue
            data = json.loads(checkpoint.read_bytes())
            if (data['model_sha256'] != model_sha or data['scan'] != scan or data['witness'] != witness
                    or data.get('layout_mode', 'pilot') != args.layout_mode):
                raise ValueError(f'Checkpoint for {witness}:{scan} uses different inputs')
            image = cache / witness / f'{scan:05d}.jpg'
            if image.exists():
                with image.open('rb') as binary:
                    if file_digest(binary, 'sha256').hexdigest() != data['image_sha256']:
                        raise ValueError(f'Image changed for cached {witness}:{scan}')
        if pages and model is None:
            model = RecognitionTaskModel.load_model(weights)
            accelerator, devices = to_ptl_device(args.device)
            config = model.resolve_config(RecognitionInferenceConfig(accelerator=accelerator, device=devices,
                batch_size=args.line_batch_size, num_line_workers=0, bidi_reordering='L'))
            model.net.prepare_for_inference(config)
        for start in range(0, len(pages), args.batch_pages):
            candidates = pages[start:start + args.batch_pages]
            prepared = []
            with ThreadPoolExecutor(max_workers=8) as executor:
                requests = [executor.submit(acquire, (witness, scan, cache)) for scan in candidates]
                for scan, request in zip(candidates, requests, strict=True):
                    try:
                        files = request.result()
                        diagnostics = {}
                        lines, image_sha, image_size = crop_page(witness, scan, files, args.layout_mode, diagnostics)
                        prepared.append((scan, files[0], files[2], lines, image_sha, image_size, diagnostics))
                    except Exception as exc:
                        dump(destination / f'{scan:05d}.error', {'scan': scan, 'error': str(exc)})
                        print(f'{witness} {scan} intake failed {exc}', flush=True)
            for scan, image, layout, lines, image_sha, image_size, diagnostics in prepared:
                rows = recognize(model, image, lines)
                dump(destination / f'{scan:05d}.json', dict(scan=scan, witness=witness, layout=layout,
                     source_url=f'https://www.digitale-sammlungen.de/en/view/{witness}?page={scan}',
                     image_sha256=image_sha, image_size=image_size, model_sha256=model_sha, lines=rows,
                     layout_mode=args.layout_mode, layout_diagnostics=diagnostics))
                (destination / f'{scan:05d}.error').unlink(missing_ok=True)
            print(f'{witness} {args.output} {candidates[0]}–{candidates[-1]} complete: '
                  f'{len(prepared)} pages, {sum(len(page[3]) for page in prepared)} lines', flush=True)


if __name__ == '__main__':
    main()
