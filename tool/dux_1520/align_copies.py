#!/usr/bin/env python3
"""Propose same-print scan correspondences and a disagreement queue."""

import argparse
from collections import Counter
import json
from pathlib import Path

from collate import body_rows, line_key, paired


def load(directory):
    pages = {}
    for path in sorted(directory.glob('*.json')):
        page = json.loads(path.read_bytes())
        words = ''.join(line_key(line['prediction']) for line in page['lines']
                        if line['region'] == 'body' or line['region'].startswith('index-'))
        # Very short pages are ambiguous even when all detected text agrees.
        keys = {words[i:i + 5] for i in range(len(words) - 4)} if len(words) >= 300 else set()
        pages[page['scan']] = (path, keys, page)
    return pages


def candidates(base, witness, offset, radius, anchors):
    floor = 0
    current_offset = offset
    results = {}
    for scan, (_, key, _) in base.items():
        if scan in anchors:
            target, label = anchors[scan]
            if target not in witness or target <= floor:
                raise ValueError(f'Cannot apply reviewed correspondence {scan} to {target}')
            results[scan] = {'scan': target, 'status': 'reviewed', 'printed_folio': label}
            floor = target
            current_offset = target - scan
            continue
        ceiling = next((anchors[s][0] for s in sorted(anchors) if s > scan), max(witness) + 1)
        low = max(floor + 1, scan + current_offset - radius)
        high = min(ceiling, scan + current_offset + radius + 1)
        ranked = []
        if key:
            for other in range(low, high):
                _, keys, _ = witness.get(other, (None, set(), None))
                if keys:
                    ranked.append((len(key & keys) / len(key | keys), other))
        ranked.sort(reverse=True)
        best, target = ranked[0] if ranked else (0, None)
        next_best = ranked[1][0] if len(ranked) > 1 else 0
        if best >= 0.48 and best - next_best >= 0.08:
            results[scan] = {'scan': target, 'status': 'candidate', 'score': round(best, 4)}
            floor = target
            current_offset = target - scan
        else:
            results[scan] = {'scan': None, 'status': 'unresolved', 'best_candidate': target,
                             'score': round(best, 4)}
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('base', type=Path)
    parser.add_argument('output', type=Path)
    parser.add_argument('--copy', action='append', required=True, help='Witness ID:scan offset:output folder')
    parser.add_argument('--anchors', type=Path, help='Reviewed pairs keyed by witness and base scan')
    parser.add_argument('--radius', type=int, default=8)
    args = parser.parse_args()
    base = load(args.base)
    if not base:
        parser.error('No base OCR found')
    base_name = next(iter(base.values()))[2]['witness']
    known = json.loads(args.anchors.read_bytes()) if args.anchors else {}
    comparison = {}
    others = {}
    for raw in args.copy:
        name, offset, directory = raw.split(':', 2)
        pages = load(Path(directory))
        if not pages or name == base_name or name in others:
            parser.error(f'Missing or duplicate witness {name}')
        anchors = {int(scan): (pair['scan'], pair['printed_folio'])
                   for scan, pair in known.get(name, {}).items()}
        comparison[name] = candidates(base, pages, int(offset), args.radius, anchors)
        others[name] = pages
    args.output.mkdir(parents=True, exist_ok=True)
    counts = {name: Counter(row['status'] for row in rows.values()) for name, rows in comparison.items()}
    outcomes = Counter()
    with (args.output / 'line-review.jsonl').open('w', encoding='utf-8') as queue:
        for scan, (path, _, _) in base.items():
            lines = body_rows(path)
            aligned = {}
            for name, source in others.items():
                target = comparison[name][scan]['scan']
                if target is not None:
                    aligned[name] = paired(lines, body_rows(source[target][0]))
            if not aligned:
                continue
            for index, (key, _, row) in enumerate(lines):
                matches = {name: items[index] for name, items in aligned.items() if index in items}
                disagreement = any(other_key != key for other_key, _, _ in matches.values())
                missing = len(matches) < len(aligned)
                kind = 'unmatched' if missing else 'disagreement' if disagreement else 'agreement'
                outcomes[kind] += 1
                if kind != 'agreement':
                    queue.write(json.dumps({
                        'base_scan': scan, 'kind': kind,
                        'lines': {base_name: row, **{n: m[2] for n, m in matches.items()}},
                        'pages': {n: comparison[n][scan] for n in aligned},
                    }, ensure_ascii=False) + '\n')
    report = {'base': base_name, 'counts': counts, 'comparison': comparison, 'line_outcomes': outcomes}
    (args.output / 'scan-crosswalk.json').write_text(json.dumps(report, indent=2) + '\n')
    print(json.dumps({'counts': counts, 'line_outcomes': outcomes}, indent=2))


if __name__ == '__main__':
    main()
