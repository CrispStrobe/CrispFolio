#!/usr/bin/env python3
"""Find agreement and disagreement across equivalent pages of three printed copies."""
import argparse
import json
from pathlib import Path
import unicodedata


WITNESSES = ('bsb11396763', 'bsb10140241', 'bsb11059947')
TRANSLITERATE = str.maketrans({'ſ': 's', 'æ': 'ae', 'œ': 'oe'})


def line_key(text):
    folded = unicodedata.normalize('NFKD', text.casefold()).translate(TRANSLITERATE)
    return ''.join(char for char in folded if char.isalnum())


def body_rows(path):
    return body_rows_of(json.loads(path.read_text(encoding='utf-8')))


def body_rows_of(data):
    rows = []
    for row in data['lines']:
        if row['region'] != 'body':
            continue
        key = line_key(row['prediction'])
        if len(key) < 30:
            continue
        trigrams = {key[i:i + 3] for i in range(len(key) - 2)}
        evidence = {'id': row['id'], 'text': row['prediction'],
                    'source': data['source_url'], 'bbox': row['bbox']}
        for field in ('image_sha256', 'model_sha256', 'source_sha256'):
            if field in data:
                evidence[field] = data[field]
        rows.append((key, trigrams, evidence))
    return rows


def paired(first, second):
    matches = {}
    used = set()
    for i, (_, grams, _) in enumerate(first):
        ranked = sorted(((len(grams & other) / len(grams | other), j)
                         for j, (_, other, _) in enumerate(second)), reverse=True)
        if not ranked:
            continue
        best, j = ranked[0]
        runner = ranked[1][0] if len(ranked) > 1 else 0
        if best >= 0.72 and best - runner >= 0.12 and j not in used:
            matches[i] = second[j]
            used.add(j)
    return matches


def crosswalk(out, main, scans):
    bamberg, munich, regensburg = scans
    batches = [body_rows(main / f'{bamberg:05d}.json')]
    for witness, scan in zip(WITNESSES[1:], (munich, regensburg), strict=True):
        fast = out / 'fast' / witness / f'{scan:05d}.json'
        stock = out / 'stock' / witness / f'{scan:05d}.json'
        batches.append(body_rows(fast if fast.exists() else stock))
    first, second, third = batches
    a, b = paired(first, second), paired(first, third)
    for index in sorted(a.keys() & b.keys()):
        group = [first[index], a[index], b[index]]
        keys = [item[0] for item in group]
        yield {'scans': scans, 'copies': [item[2] for item in group],
               'folded_agreement': max(keys.count(key) for key in keys)}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('remote_out', type=Path)
    parser.add_argument('bamberg', type=Path)
    parser.add_argument('output', type=Path)
    parser.add_argument('scan_trios', nargs='+', help='Bamberg:Munich:Regensburg scan numbers')
    args = parser.parse_args()
    with args.output.open('w', encoding='utf-8') as stream:
        for trio in args.scan_trios:
            scans = tuple(map(int, trio.split(':')))
            for row in crosswalk(args.remote_out, args.bamberg, scans):
                stream.write(json.dumps(row, ensure_ascii=False) + '\n')


if __name__ == '__main__':
    main()
