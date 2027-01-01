#!/usr/bin/env python3
"""Score uncropped PAGE XML predictions against a frozen folio panel."""

import argparse
from collections import defaultdict
from hashlib import sha256
from itertools import combinations
import json
from pathlib import Path
import re
from xml.etree import ElementTree as ET

from htr_benchmark import levenshtein, normalize_text, parse_xml_gt


def page_lines(data):
    root = ET.fromstring(data)
    pages = [e for e in root.iter() if e.tag.rsplit('}', 1)[-1] == 'Page']
    if len(pages) != 1:
        raise ValueError('Expected one image and page per folio XML file')
    page = pages[0]
    width = int(page.get('imageWidth') or page.get('WIDTH') or '0')
    height = int(page.get('imageHeight') or page.get('HEIGHT') or '0')
    if width <= 0 or height <= 0:
        raise ValueError('A page needs positive image dimensions')
    return parse_xml_gt(data.decode('utf-8')), (width, height)


def boxes(lines, size):
    width, height = size
    result = {}
    for index, line in enumerate(lines):
        if line.bbox and line.bbox[2] > 0 and line.bbox[3] > 0:
            x, y, w, h = line.bbox
            result[index] = (x / width, y / height, (x + w) / width, (y + h) / height)
    return result


def overlap(a, b):
    w = min(a[2], b[2]) - max(a[0], b[0])
    h = min(a[3], b[3]) - max(a[1], b[1])
    if w <= 0 or h <= 0:
        return 0
    inter = w * h
    return inter / ((a[2] - a[0]) * (a[3] - a[1]) + (b[2] - b[0]) * (b[3] - b[1]) - inter)


def two_column_order(lines, size, direction):
    geometry = boxes(lines, size)
    if len(geometry) != len(lines):
        return lines
    starts = sorted((box[0] if direction == 'ltr' else -box[2], index)
                    for index, box in geometry.items())
    minimum = max(4, len(lines) // 5)
    gap, split = max(((starts[i][0] - starts[i - 1][0], i)
                      for i in range(minimum, len(starts) - minimum + 1)), default=(0, 0))
    if gap < 0.08:
        return lines
    # Keep every line, including a merged crop that crosses the gutter. Its
    # leading edge identifies the column containing the start of the line.
    return [lines[i] for band in (starts[:split], starts[split:])
            for _, i in sorted(band, key=lambda pair: (geometry[pair[1]][1], pair[1]))]


def layout_scores(reference, predicted, reference_size, prediction_size):
    gold, found = boxes(reference, reference_size), boxes(predicted, prediction_size)
    candidates = []
    for i, a in gold.items():
        for j, b in found.items():
            score = overlap(a, b)
            if score >= 0.3:
                candidates.append((-score, i, j))
    matches, used = {}, set()
    for _, i, j in sorted(candidates):
        if i not in matches and j not in used:
            matches[i] = j
            used.add(j)
    order = [matches[i] for i in sorted(matches)]
    return {
        'geometry_reference_pages': int(bool(gold)),
        'geometry_reference_lines': len(gold), 'geometry_prediction_lines': len(found),
        'geometry_matched_lines': len(matches),
        'unmatched_reference_boxes': len(gold) - len(matches),
        'unmatched_prediction_boxes': len(found) - len(matches) if gold else 0,
        'reading_order_pairs': len(order) * (len(order) - 1) // 2,
        'reading_order_inversions': sum(x > y for x, y in combinations(order, 2)),
    }


def manuscript_reading(folder, lines, data, reading):
    if reading == 'primary':
        return [line.text for line in lines]
    report = json.loads((folder / 'report.json').read_bytes())
    if report['page_sha256'] != sha256(data).hexdigest():
        raise ValueError(f'{folder.name}: prediction PAGE checksum differs from report')
    alternatives = {row['id']: row['alternative'] for row in report['lines']}
    if set(alternatives) != {line.id for line in lines} or any(not isinstance(text, str) for text in alternatives.values()):
        raise ValueError(f'{folder.name}: expected an alternate reading for every PAGE line')
    return [alternatives[line.id] for line in lines]


def rates(row):
    return {f'{mode}_cer': row[f'{mode}_edits'] / row[f'{mode}_reference_characters']
            for mode in ('nfc', 'nfd')}


def score_panel(panel_file, predictions, reading='primary', order='page-xml'):
    summaries = defaultdict(lambda: defaultdict(int))
    results, seen = [], set()
    for item in json.loads(panel_file.read_bytes())['pages']:
        key = item['id']
        if not re.fullmatch(r'[A-Za-z0-9][A-Za-z0-9._-]*', key) or key in seen:
            raise ValueError(f'Invalid or repeated page ID: {key!r}')
        seen.add(key)
        scope, split = item['scope'], item['split']
        if scope not in ('whole-page', 'annotated-text') or split not in ('held-out', 'in-domain', 'unverified'):
            raise ValueError(f'{key}: expected a reference scope and training-exposure split')
        reference_file = panel_file.parent / item['reference']
        reference_bytes = reference_file.read_bytes()
        if sha256(reference_bytes).hexdigest() != item['sha256']:
            raise ValueError(f'{key}: reference checksum failed')
        if reference_file.suffix == '.txt':
            reference, reference_size = [], (1, 1)
            expected_lines = [line for line in reference_bytes.decode('utf-8').splitlines()
                              if line.strip()]
        else:
            reference, reference_size = page_lines(reference_bytes)
            expected_lines = [line.text for line in reference]
        folder = predictions / key
        prediction = folder / 'page.xml'
        if prediction.is_file():
            data = prediction.read_bytes()
            lines, prediction_size = page_lines(data)
            if order != 'page-xml':
                lines = two_column_order(lines, prediction_size, order.rsplit('-', 1)[-1])
            output = manuscript_reading(folder, lines, data, reading)
        else:
            lines, prediction_size, output = [], reference_size, []
        metrics = {'pages': 1, 'missing_pages': int(not prediction.is_file()),
                   'reference_lines': len(expected_lines), 'prediction_lines': len(lines),
                   **layout_scores(reference, lines, reference_size, prediction_size)}
        for mode in ('nfc', 'nfd'):
            expected = normalize_text(' '.join(expected_lines), mode)
            actual = normalize_text(' '.join(output), mode)
            if not expected:
                raise ValueError(f'{key}: no reference text')
            metrics[f'{mode}_reference_characters'] = len(expected)
            metrics[f'{mode}_edits'] = levenshtein(expected, actual)
        results.append({'id': key, 'scope': scope, 'split': split, **metrics, **rates(metrics)})
        for field, value in metrics.items():
            summaries[(scope, split)][field] += value
    if not results:
        raise ValueError('The reference panel has no folios')
    return {'reading': reading, 'order': order, 'layout_match': 'greedy normalized bounding-box IoU ≥ 0.3',
            'pages': results, 'summaries': [{'scope': scope, 'split': split, **row, **rates(row)}
                                             for (scope, split), row in sorted(summaries.items())]}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('references', type=Path, help='JSON inventory of pinned PAGE, ALTO or plain-text references')
    parser.add_argument('predictions', type=Path, help='Worker directory with <page-id>/page.xml')
    parser.add_argument('--reading', choices=('primary', 'alternative'), default='primary')
    parser.add_argument('--order', choices=('page-xml', 'two-column-ltr', 'two-column-rtl'),
                        default='page-xml', help='Compare a geometric two-column reading order')
    parser.add_argument('--out', type=Path)
    args = parser.parse_args()
    report = score_panel(args.references, args.predictions, args.reading, args.order)
    output = json.dumps(report, ensure_ascii=False, indent=2)
    if args.out:
        args.out.write_text(output + '\n', encoding='utf-8')
    print(output)


if __name__ == '__main__':
    main()
