"""Measure proposed punctuation drafts without changing the saved transcription."""

import argparse
import json
from pathlib import Path
import re

from historical_audit import distance, norm
from ocr_benchmark import benchmark


def by_page(document):
    pages = {}
    for page in document['pages']:
        key = Path(page['image']).stem
        if key in pages:
            raise ValueError(f'Duplicate page: {key}')
        pages[key] = page
    return pages


def score_review(refs, source, review, notes=None):
    scans, reports = by_page(source), by_page(review)
    if scans.keys() != reports.keys() or scans.keys() != refs.keys():
        raise ValueError('Reference, source and review pages must match')
    before, after = {}, {}
    decisions, unaligned = [], []
    for key, page in scans.items():
        report = reports[key]
        if (report['image'] != page['image'] or not page['sha256']
                or report['sha256'] != page['sha256']):
            raise ValueError(f'Scan mismatch: {key}')
        rows = page.get('ocr', page)['lines']
        lines = [row['text'] for row in rows]
        before[key] = after[key] = '\n'.join(lines)
        if not report['aligned']:
            unaligned.append(key)
            continue
        if len(report['lines']) != len(lines):
            raise ValueError(f'Line count mismatch: {key}')
        ref = norm(refs[key])
        original = distance(ref, norm(before[key]))
        proposed = lines.copy()
        for i, item in enumerate(report['lines']):
            if (item['line'] != i + 1 or item['original'] != lines[i]
                    or item.get('id') != rows[i].get('id')):
                raise ValueError(f'Stale line: {key}/{i + 1}')
            if 'punctuation' not in item:
                continue
            draft = item['punctuation']
            if re.sub('[,.;:!?،؛؟]', '', lines[i]) != re.sub('[,.;:!?،؛؟]', '', draft):
                raise ValueError(f'Non-punctuation change: {key}/{i + 1}')
            # Evaluate each suggestion alone against the unchanged page.
            trial = lines.copy()
            trial[i] = proposed[i] = draft
            delta = distance(ref, norm('\n'.join(trial))) - original
            decisions.append(dict(page=key, line=i + 1, original=lines[i],
                                  draft=draft, delta=delta, bbox=rows[i].get('bbox')))
        after[key] = '\n'.join(proposed)
    report = benchmark(refs, {'primary': before, 'proposed': after}, notes)
    report['unaligned'] = unaligned
    report['suggestions'] = decisions
    report['outcomes'] = dict(better=sum(d['delta'] < 0 for d in decisions),
                              equal=sum(d['delta'] == 0 for d in decisions),
                              worse=sum(d['delta'] > 0 for d in decisions))
    return report


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('references', type=Path)
    parser.add_argument('source', type=Path, help='Browser export or native replay JSON')
    parser.add_argument('review', type=Path, help='Output from compare_page_ocr.dart')
    parser.add_argument('--footnotes', type=Path)
    args = parser.parse_args()
    try:
        refs = {f.stem: f.read_text(encoding='utf-8') for f in args.references.glob('*.txt')}
        result = score_review(refs, json.loads(args.source.read_bytes()),
                              json.loads(args.review.read_bytes()),
                              json.loads(args.footnotes.read_bytes()) if args.footnotes else None)
        print(json.dumps(result, indent=2, ensure_ascii=False))
    except (OSError, KeyError, TypeError, ValueError) as error:
        parser.error(str(error))


if __name__ == '__main__':
    main()
