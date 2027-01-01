#!/usr/bin/env python3
"""Propose same-print scan correspondences and a disagreement queue."""

import argparse
from collections import Counter, defaultdict
from contextlib import ExitStack
import json
from pathlib import Path
from xml.etree import ElementTree as ET

from collate import body_rows_of, line_key, paired
from consensus import line_consensus


def provider_pages(path):
    bundle = json.loads(path.read_bytes())
    pages = {p['id']: p for p in bundle['pages']}
    for artifact in bundle['result']['artifacts']:
        if artifact['format'] != 'alto' or len(artifact['pages']) != 1:
            raise ValueError('Provider comparison requires one ALTO document per scan')
        page = pages[artifact['pages'][0]]
        xml = ET.fromstring(artifact['xml'])
        lines = []
        for line in xml.iter():
            if line.tag.rsplit('}', 1)[-1] != 'TextLine':
                continue
            terms = [word.get('CONTENT', '') for word in line
                     if word.tag.rsplit('}', 1)[-1] == 'String']
            x, y, w, h = (int(float(line.get(key, '0'))) for key in ('HPOS', 'VPOS', 'WIDTH', 'HEIGHT'))
            lines.append({'id': line.get('ID', f'{page["id"]}-l{len(lines)+1}'),
                          'bbox': [x, y, x + w, y + h], 'prediction': ' '.join(terms),
                          # The provider has not classified these lines into editorial zones.
                          'region': 'body'})
        yield {'scan': page['scan'], 'source_url': artifact.get('source') or page['canvas'],
               'source_sha256': artifact.get('source_sha256') or artifact['sha256'],
               'witness': bundle['witness']['id'], 'lines': lines}


def load(source):
    rows = provider_pages(source) if source.is_file() else (
        json.loads(path.read_bytes()) for path in sorted(source.glob('*.json'))
    )
    pages = {}
    for page in rows:
        words = ''.join(line_key(line['prediction']) for line in page['lines']
                        if line['region'] == 'body' or line['region'].startswith('index-'))
        # Very short pages are ambiguous even when all detected text agrees.
        keys = {words[i:i + 5] for i in range(len(words) - 4)} if len(words) >= 300 else set()
        pages[page['scan']] = (keys, page)
    return pages


def candidates(base, witness, offset, radius, anchors, min_score, min_gap):
    floor = 0
    current_offset = offset
    results = {}
    for scan, (key, _) in base.items():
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
                keys, _ = witness.get(other, (set(), None))
                if keys:
                    ranked.append((len(key & keys) / len(key | keys), other))
        ranked.sort(reverse=True)
        best, target = ranked[0] if ranked else (0, None)
        next_best = ranked[1][0] if len(ranked) > 1 else 0
        if best >= min_score and best - next_best >= min_gap:
            results[scan] = {'scan': target, 'status': 'candidate', 'score': round(best, 4)}
            floor = target
            current_offset = target - scan
        else:
            results[scan] = {'scan': None, 'status': 'unresolved', 'best_candidate': target,
                             'score': round(best, 4)}
    return results


def reordered_candidates(base, witness, min_score, min_gap, anchors=None):
    anchors = anchors or {}
    anchored_scans = {scan for scan, _ in anchors.values()}
    if not anchors.keys() <= base.keys() or not anchored_scans <= witness.keys() or len(anchored_scans) != len(anchors):
        raise ValueError('Invalid or overlapping reviewed scan correspondences')
    by_shingle = defaultdict(list)
    for scan, (keys, _) in witness.items():
        if scan in anchored_scans:
            continue
        for key in keys:
            by_shingle[key].append(scan)
    forward, reverse = {}, defaultdict(list)
    for scan, (keys, _) in base.items():
        if scan in anchors:
            continue
        counts = Counter()
        for key in keys:
            counts.update(by_shingle.get(key, ()))
        ranked = []
        for target, overlap in counts.items():
            score = overlap / (len(keys) + len(witness[target][0]) - overlap)
            ranked.append((score, target))
            best = reverse[target]
            best.append((score, scan))
            best.sort(reverse=True)
            del best[2:]
        forward[scan] = sorted(ranked, reverse=True)[:2]

    def clear(ranked):
        return ranked and ranked[0][0] >= min_score and (
            ranked[0][0] - (ranked[1][0] if len(ranked) > 1 else 0) >= min_gap
        )

    results = {scan: {'scan': target, 'status': 'reviewed', 'printed_folio': label}
               for scan, (target, label) in anchors.items()}
    for scan, ranked in forward.items():
        score, target = ranked[0] if ranked else (0, None)
        back = reverse[target] if target is not None else []
        if clear(ranked) and clear(back) and back[0][1] == scan:
            results[scan] = {'scan': target, 'status': 'candidate', 'score': round(score, 4)}
        else:
            results[scan] = {'scan': None, 'status': 'unresolved', 'best_candidate': target,
                             'score': round(score, 4)}
    return results


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('base', type=Path)
    parser.add_argument('output', type=Path)
    parser.add_argument('--copy', action='append', required=True,
                        help='Witness ID:scan offset:output folder or sealed provider result')
    parser.add_argument('--anchors', type=Path, help='Reviewed pairs keyed by witness and base scan')
    parser.add_argument('--radius', type=int, default=8)
    parser.add_argument('--min-page-score', type=float, default=0.48)
    parser.add_argument('--min-score-gap', type=float, default=0.08)
    parser.add_argument('--allow-reordered', action='store_true',
                        help='Use reciprocal matches without assuming the scan sequences ascend together')
    parser.add_argument('--consensus', action='store_true',
                        help='Write a traceable glyph-level same-print candidate for each matched line')
    parser.add_argument('--recognizer', action='append', default=[], metavar='COPY=FAMILY',
                        help='Group correlated recognizers, using the base witness ID or a --copy name')
    args = parser.parse_args()
    if not 0 < args.min_page_score <= 1 or not 0 <= args.min_score_gap <= 1 or args.radius < 1:
        parser.error('Use page-score thresholds in [0, 1] and a positive search radius')
    base = load(args.base)
    if not base:
        parser.error('No base OCR found')
    base_name = next(iter(base.values()))[1]['witness']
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
        comparison[name] = (
            reordered_candidates(base, pages, args.min_page_score, args.min_score_gap, anchors)
            if args.allow_reordered else
            candidates(base, pages, int(offset), args.radius, anchors, args.min_page_score, args.min_score_gap)
        )
        others[name] = pages
    families = {}
    for assignment in args.recognizer:
        copy, separator, family = assignment.partition('=')
        if not separator or copy not in (base_name, *others) or copy in families or not family.strip():
            parser.error('Each --recognizer requires a unique known COPY and a nonempty FAMILY')
        families[copy] = family.strip()
    if args.consensus and families.keys() != {base_name, *others}:
        parser.error('Supply --recognizer for every copy when requesting a consensus')
    args.output.mkdir(parents=True, exist_ok=True)
    counts = {name: Counter(row['status'] for row in rows.values()) for name, rows in comparison.items()}
    outcomes = Counter()
    with ExitStack() as stack:
        queue = stack.enter_context((args.output / 'line-review.jsonl').open('w', encoding='utf-8'))
        consensus = (stack.enter_context((args.output / 'line-consensus.jsonl').open('w', encoding='utf-8'))
                     if args.consensus else None)
        for scan, (_, page) in base.items():
            lines = body_rows_of(page)
            aligned = {}
            for name, source in others.items():
                target = comparison[name][scan]['scan']
                if target is not None:
                    aligned[name] = paired(lines, body_rows_of(source[target][1]))
            if not aligned:
                continue
            for index, (key, _, row) in enumerate(lines):
                matches = {name: items[index] for name, items in aligned.items() if index in items}
                disagreement = any(other_key != key for other_key, _, _ in matches.values())
                missing = len(matches) < len(aligned)
                kind = 'unmatched' if missing else 'disagreement' if disagreement else 'agreement'
                outcomes[kind] += 1
                evidence = {
                    'base_scan': scan, 'kind': kind,
                    'lines': {base_name: row, **{n: m[2] for n, m in matches.items()}},
                    'pages': {n: comparison[n][scan] for n in aligned},
                }
                if kind != 'agreement':
                    queue.write(json.dumps(evidence, ensure_ascii=False) + '\n')
                if consensus is not None and matches:
                    result = line_consensus(base_name, evidence['lines'], families)
                    consensus.write(json.dumps({**evidence, **result}, ensure_ascii=False) + '\n')
    report = {'base': base_name, 'counts': counts, 'comparison': comparison, 'line_outcomes': outcomes,
              'matching': {'radius': args.radius, 'min_page_score': args.min_page_score,
                           'min_score_gap': args.min_score_gap, 'allow_reordered': args.allow_reordered}}
    if args.consensus:
        report['recognizer_families'] = families
    (args.output / 'scan-crosswalk.json').write_text(json.dumps(report, indent=2) + '\n')
    print(json.dumps({'counts': counts, 'line_outcomes': outcomes}, indent=2))


if __name__ == '__main__':
    main()
