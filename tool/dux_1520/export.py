#!/usr/bin/env python3
"""Export page OCR as CrispFolio-compatible ALTO and searchable reading text."""
import argparse
from collections import Counter
from datetime import datetime, timezone
import json
from pathlib import Path
import re
from statistics import median
import unicodedata
from xml.etree import ElementTree as ET


REGIONS = {
    'running-head': 'RunningTitle',
    'body': 'MainZone',
    'index-1': 'MainZone',
    'index-2': 'MainZone',
    'index-3': 'MainZone',
    'colophon': 'MainZone',
    'margin-left': 'MarginLeft',
    'margin-right': 'MarginRight',
    'gathering-signature': 'BottomMargin',
}
ALTO = 'http://www.loc.gov/standards/alto/ns-v4#'
PAGE = 'http://schema.primaresearch.org/PAGE/gts/pagecontent/2019-07-15'


def geometry(boxes):
    x = min(b[0] for b in boxes)
    y = min(b[1] for b in boxes)
    return {'HPOS': str(x), 'VPOS': str(y),
            'WIDTH': str(max(b[2] for b in boxes) - x),
            'HEIGHT': str(max(b[3] for b in boxes) - y)}


def reading_order(rows, table=False):
    if not table or not rows:
        return rows
    row_tolerance = median(r['bbox'][3] - r['bbox'][1] for r in rows) * 0.32
    center = lambda r: (r['bbox'][1] + r['bbox'][3]) / 2
    physical_rows = []
    for row in sorted(rows, key=center):
        if not physical_rows or center(row) - center(physical_rows[-1][0]) > row_tolerance:
            physical_rows.append([])
        physical_rows[-1].append(row)
    return [cell for group in physical_rows for cell in sorted(group, key=lambda r: r['bbox'][0])]


def reading_text(lines):
    text = '\n'.join(lines).replace('ſ', 's')
    joined = re.sub(r'[¬\-⸗]\s*\n\s*(?=[a-zæęœ])', '', text)
    return unicodedata.normalize('NFC', ' '.join(joined.split()))


def apply_review(pages, corrections):
    by_id = {row['id']: row for data in pages.values() for row in data['lines']}
    for correction in corrections:
        row = by_id.get(correction['id'])
        if row is None:
            raise ValueError(f'No line for reviewed correction {correction["id"]}')
        before = correction['before']
        if row['prediction'].count(before) != 1:
            raise ValueError(f'Review differs from machine output on {correction["id"]}')
        row['prediction'] = row['prediction'].replace(before, correction['after'], 1)
        if 'region' in correction:
            row['region'] = correction['region']


def write_page_xml(path, image, size, groups):
    root = ET.Element('PcGts', xmlns=PAGE)
    metadata = ET.SubElement(root, 'Metadata')
    ET.SubElement(metadata, 'Creator').text = 'CrispFolio witness OCR'
    timestamp = datetime.now(timezone.utc).isoformat(timespec='seconds')
    ET.SubElement(metadata, 'Created').text = timestamp
    ET.SubElement(metadata, 'LastChange').text = timestamp
    page = ET.SubElement(root, 'Page', imageFilename=image, imageWidth=str(size[0]), imageHeight=str(size[1]))
    if groups:
        order = ET.SubElement(ET.SubElement(page, 'ReadingOrder'), 'OrderedGroup', id='reading-order')

    def coords(parent, box):
        x0, y0, x1, y1 = box
        ET.SubElement(parent, 'Coords', points=f'{x0},{y0} {x1},{y0} {x1},{y1} {x0},{y1}')

    for index, (region, rows) in enumerate(groups):
        rid = f'region-{region}'
        ET.SubElement(order, 'RegionRefIndexed', index=str(index), regionRef=rid)
        node = ET.SubElement(page, 'TextRegion', id=rid, custom=f'structure {{type:{REGIONS[region]};}}')
        boxes = [row['bbox'] for row in rows]
        coords(node, (min(b[0] for b in boxes), min(b[1] for b in boxes),
                      max(b[2] for b in boxes), max(b[3] for b in boxes)))
        for row in rows:
            line = ET.SubElement(node, 'TextLine', id=row['id'])
            coords(line, row['bbox'])
            text = ET.SubElement(line, 'TextEquiv')
            ET.SubElement(text, 'Unicode').text = row['prediction']
    ET.indent(root)
    ET.ElementTree(root).write(path, encoding='utf-8', xml_declaration=True)


def export(source, output, witness, first, last, corrections=(), image_sizes=None, page_xml=None):
    output.mkdir(parents=True, exist_ok=True)
    pages = {}
    for path in sorted(source.glob('*.json')):
        page = json.loads(path.read_text(encoding='utf-8'))
        scan = page['scan']
        if page['witness'] != witness or scan in pages:
            raise ValueError(f'Unexpected witness or duplicate scan in {path}')
        if first <= scan <= last:
            pages[scan] = page
    absent = [scan for scan in range(first, last + 1) if scan not in pages]
    if absent:
        raise ValueError(f'Missing scan results: {absent}. Obtain the pages or export an explicit subset.')
    apply_review(pages, corrections)
    if page_xml:
        page_xml.mkdir(parents=True, exist_ok=True)
    tree = ET.Element('alto', {'xmlns': ALTO})
    description = ET.SubElement(tree, 'Description')
    ET.SubElement(description, 'MeasurementUnit').text = 'pixel'
    software = ET.SubElement(ET.SubElement(description, 'Processing', ID='ocr'), 'processingSoftware')
    models = {p.get('model_name', 'Kraken 7.3 / PP-OCRv6 small') for p in pages.values()}
    ET.SubElement(software, 'softwareName').text = ', '.join(sorted(models))
    tags = ET.SubElement(tree, 'Tags')
    for region, label in REGIONS.items():
        ET.SubElement(tags, 'OtherTag', ID=region, LABEL=label)
    layout = ET.SubElement(tree, 'Layout')
    sections, raw = [], []
    receipt = {'witness': witness, 'scans': len(pages), 'lines': 0, 'blank_results': [],
               'layouts': Counter(), 'model_sha256': set(), 'page_sources': [],
               'reviewed_corrections': list(corrections)}
    for scan, data in pages.items():
        key = f'scan-{scan}'
        image = f'https://api.digitale-sammlungen.de/iiif/image/v3/{witness}_{scan:05d}/full/max/0/default.jpg'
        if witness == 'bpt6k8703449v':
            image = data['image_url']
        ET.SubElement(tags, 'OtherTag', ID=key, TYPE='CrispFolioImage', LABEL=image)
        size = data.get('image_size') or (image_sizes or {}).get(f'{witness}:{scan}')
        dimensions = {'WIDTH': str(size[0]), 'HEIGHT': str(size[1])} if size else {}
        page = ET.SubElement(layout, 'Page', ID=f'page-{scan}', PHYSICAL_IMG_NR=str(scan),
                             PRINTED_IMG_NR=str(scan), **dimensions)
        area = ET.SubElement(page, 'PrintSpace')
        header = f'Scan {scan} | {data["source_url"]}'
        raw.append(header)
        receipt['layouts'][data['layout']] += 1
        receipt['model_sha256'].add(data['model_sha256'])
        receipt['page_sources'].append({k: data[k] for k in ('scan', 'source_url', 'image_sha256', 'layout')}
                                       | {'image_size': size, 'recognition_run': data.get('recognition_run')}
                                       | {k: data[k] for k in ('canvas', 'source_pdf', 'registration_sha256')
                                          if k in data})
        unknown = {row['region'] for row in data['lines']} - REGIONS.keys()
        if unknown:
            raise ValueError(f'Scan {scan} contains unknown regions: {sorted(unknown)}')
        reading_blocks, groups = [], []
        if not any(row['prediction'].strip() for row in data['lines']):
            receipt['blank_results'].append(scan)
            raw.append('[No text detected]')
        for region, label in REGIONS.items():
            group = [row for row in data['lines'] if row['region'] == region and row['prediction'].strip()]
            if not group:
                continue
            tabular = region.startswith('index-') or (witness == 'bsb11396763' and region == 'body' and 227 <= scan <= 236)
            group = reading_order(group, table=tabular)
            groups.append((region, group))
            lines = [row['prediction'] for row in group]
            if region in ('body', 'colophon') or region.startswith('index-'):
                reading_blocks.append(reading_text(lines))
            raw.append(f'[{label}]')
            raw.extend(lines)
            block = ET.SubElement(area, 'TextBlock', ID=f'{key}-{region}', TAGREFS=f'{region} {key}',
                                  **geometry([row['bbox'] for row in group]))
            for row in group:
                bounds = geometry([row['bbox']])
                line = ET.SubElement(block, 'TextLine', ID=row['id'], **bounds)
                ET.SubElement(line, 'String', ID=f'{row["id"]}-text', CONTENT=row['prediction'], **bounds)
            receipt['lines'] += len(group)
        if page_xml:
            if not size:
                raise ValueError(f'Cannot write PAGE XML without dimensions for scan {scan}')
            write_page_xml(page_xml / f'{scan:05d}.xml', image, size, groups)
        if reading_blocks:
            sections.append(f'Scan {scan}\n' + '\n\n'.join(reading_blocks))
        raw.append('')
    stem = f'dux-1520-{witness}'
    read_header = ('Moses Maimonides · Dux seu Director dubitantium aut perplexorum\n'
                   f'Paris, Josse Bade, 1520 · {witness}\n'
                   'Machine transcription. Scan numbers refer to MDZ.\n\n')
    if witness == 'bpt6k8703449v':
        read_header = read_header.replace('MDZ', 'the Gallica canvas sequence')
    ET.indent(tree)
    ET.ElementTree(tree).write(output / f'{stem}.alto.xml', encoding='utf-8', xml_declaration=True)
    (output / f'{stem}.txt').write_text(read_header + '\n\n'.join(sections) + '\n', encoding='utf-8')
    (output / f'{stem}.diplomatic.txt').write_text(read_header + '\n'.join(raw), encoding='utf-8')
    receipt['model_sha256'] = sorted(receipt['model_sha256'])
    (output / f'{stem}.json').write_text(json.dumps(receipt, indent=2) + '\n', encoding='utf-8')
    print(f'{witness}: {receipt["scans"]} scans, {receipt["lines"]} nonempty OCR lines; '
          f'no text detected on {receipt["blank_results"]}')


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('source', type=Path)
    parser.add_argument('output', type=Path)
    parser.add_argument('witness')
    parser.add_argument('first', type=int)
    parser.add_argument('last', type=int)
    parser.add_argument('--review', type=Path, help='JSON list of image-verified line corrections')
    parser.add_argument('--image-sizes', type=Path, help='JSON size index for OCR archives without embedded dimensions')
    parser.add_argument('--page-xml', type=Path, help='Write editable PAGE XML per scan alongside ALTO')
    args = parser.parse_args()
    corrections = json.loads(args.review.read_text(encoding='utf-8')) if args.review else ()
    sizes = json.loads(args.image_sizes.read_text(encoding='utf-8')) if args.image_sizes else None
    export(args.source, args.output, args.witness, args.first, args.last, corrections, sizes, args.page_xml)


if __name__ == '__main__':
    main()
