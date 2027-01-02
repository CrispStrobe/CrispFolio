#!/usr/bin/env python3
"""Choose the checked Bamberg results from successive recognition passes."""
import argparse
import json
from pathlib import Path


WITNESS = 'bsb11396763'


def run_for(scan):
    if scan in (21, 22):
        return 'reviewed-layout'
    if 1 <= scan <= 25 or scan == 227:
        return 'clean'
    if scan == 77:
        return 'fast'
    if scan == 243:
        return 'colophon'
    if 237 <= scan <= 244:
        return 'clean-index'
    return 'stock'


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('remote_out', type=Path)
    parser.add_argument('destination', type=Path)
    parser.add_argument('--last', type=int, default=244)
    args = parser.parse_args()
    sources = [(scan, run_for(scan)) for scan in range(1, args.last + 1)]
    pages = []
    for scan, run in sources:
        path = args.remote_out / run / WITNESS / f'{scan:05d}.json'
        data = json.loads(path.read_text(encoding='utf-8'))
        if data['scan'] != scan or data['witness'] != WITNESS:
            raise ValueError(f'Unexpected identity in {path}')
        pages.append({**data, 'recognition_run': run})
    args.destination.mkdir(parents=True, exist_ok=True)
    for page in pages:
        path = args.destination / f'{page["scan"]:05d}.json'
        path.write_text(json.dumps(page, ensure_ascii=False) + '\n', encoding='utf-8')
    print(f'{len(pages)} scan results assembled')


if __name__ == '__main__':
    main()
