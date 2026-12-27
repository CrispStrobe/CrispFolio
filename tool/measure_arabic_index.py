"""Recompute the coverage index against immutable public HF files."""
import argparse
from concurrent.futures import ThreadPoolExecutor
import json
from pathlib import Path
import re
import time
from urllib.request import urlopen
from arabic_coverage import INDEX, entry, measure, encode, sha


def rebuild(revision, output):
    if not re.fullmatch('[a-f0-9]{40}', revision):
        raise ValueError('Provide an immutable dataset revision')
    base = f'https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/{revision}/'
    rows = list(map(json.loads, INDEX.read_text().splitlines()))

    def read(row):
        path = row['path']
        if not path.startswith('authors/') or '..' in path:
            raise ValueError(path)
        for attempt in range(4):
            try:
                with urlopen(base + path, timeout=180) as response:
                    data = response.read()
                break
            except OSError:
                if attempt == 3:
                    raise
                time.sleep(5 * (attempt + 1))
        counts = measure(data, path.rsplit('.', 1)[-1], row['sha256'])
        if any(row[key] != value for key, value in counts.items() if key in row):
            # The legacy Thaqalayn archive used a narrower alphabet.
            # Report all count migrations after checking the exact source SHA.
            delta = {k: (row[k], v) for k, v in counts.items() if k in row and row[k] != v}
            print('REVIEW', row['reader'], delta, flush=True)
        return entry(row['reader'], row, counts)

    with ThreadPoolExecutor(max_workers=4) as pool:
        items = {x['reader']: x for x in pool.map(read, rows)}
    if len(items) != len(rows):
        raise ValueError('duplicate reader')
    data = encode(items)
    output.write_bytes(data)
    print(len(items), sha(data))


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('revision')
    parser.add_argument('output', type=Path)
    args = parser.parse_args()
    rebuild(args.revision, args.output)
