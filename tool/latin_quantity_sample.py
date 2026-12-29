"""Stream Latin vowel observations from local held-out Hypotactic books.

Example: python3 tool/latin_quantity_sample.py silius2.html thebaid2.html juvenal2.html
Each JSON line records a plain form, zero-based letter index and macron or
breve letter. Keep token frequency and disagreements. Deduplicate valid lines
within this sample. The latin_quantity and latin_evidence book sets are
both outside the training splits used by latin_evidence.py.

Derived from David Chamberlain, https://hypotactic.com/latin/ (CC BY 4.0).
Retain attribution and transformation notes with any redistributed sample.
"""
import argparse
import hashlib
import json
from pathlib import Path
import sys

from latin_evidence import observations
from prepare_caesura import BOOKS, key, reference


def sample(paths):
    seen = set()
    for path in paths:
        expected = (BOOKS['latin_quantity'].get(path.stem)
                    or BOOKS['latin_evidence'].get(path.stem))
        if expected is None:
            raise ValueError(f'Not a latin_quantity or latin_evidence book: {path}')
        data = path.read_bytes()
        if hashlib.sha256(data).hexdigest() != expected:
            raise ValueError(f'Unexpected edition: {path}')
        for line in data.decode('utf-8').splitlines():
            if not line.startswith('<div class="line'):
                continue
            row = reference(line, 'la')
            if row is None:
                continue
            identity = key(row['text'])
            if identity in seen:
                continue
            seen.add(identity)
            for form, index, mark in observations(line):
                yield dict(form=form, index=index, mark=mark)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('books', type=Path, nargs='+')
    args = parser.parse_args()
    sys.stdout.reconfigure(encoding='utf-8')
    for record in sample(args.books):
        print(json.dumps(record, ensure_ascii=False))
