"""Generate offline quantity hints from pinned, deduplicated Latin training lines.

Derived from David Chamberlain, https://hypotactic.com/latin/ (CC BY 4.0).
"""
import argparse
from collections import defaultdict
import hashlib
import json
from pathlib import Path
import re
from xml.etree import ElementTree as ET

from prepare_caesura import BOOKS, LATIN, key, plain, reference

LONG = 'āēīōū'
SHORT = 'ăĕĭŏŭ'
VOWELS = 'aeiou'
AUTHORS = {'aen': 'Vergil', 'geo': 'Vergil', 'met': 'Ovid',
           'lucan': 'Lucan', 'lucretius': 'Lucretius'}


def observations(line):
    root = ET.fromstring(line)
    final = [s for s in root.iter('span') if 'syll' in s.get('class', '').split()][-1]
    for word in root.iter('span'):
        if 'word' not in word.get('class', '').split():
            continue
        surface = ''.join(word.itertext()).lower().strip(' ,;:.!?-()')
        form = plain(surface)
        if not re.fullmatch('[a-z]+', form) or len(form) != len(surface):
            continue
        parts = [s for s in word.iter('span') if 'syll' in s.get('class', '').split()]
        chunks = [''.join(s.itertext()).lower().strip(' ,;:.!?-()') for s in parts]
        if ''.join(chunks) != surface:
            continue
        offset = 0
        for part, chunk in zip(parts, chunks):
            tags = part.get('class').split()
            # A single nucleus must map to a single, unambiguous letter.
            indices = [i for i, c in enumerate(chunk) if c in VOWELS + LONG + 'y']
            if len(indices) == 1 and 'elided' not in tags:
                i = offset + indices[0]
                c = surface[i]
                if c in LONG and 'long' in tags:
                    yield form, i, c
                elif c in VOWELS and 'short' in tags and part is not final:
                    yield form, i, SHORT[VOWELS.index(c)]
            offset += len(chunk)


def consensus(records):
    votes = defaultdict(lambda: defaultdict(set))
    for author, ref, line in records:
        for form, index, mark in observations(line):
            votes[form, index][mark].add((author, ref))
    hints = {}
    evidence = {}
    for (form, i), marks in sorted(votes.items()):
        if len(marks) != 1:
            continue
        mark, sources = next(iter(marks.items()))
        authors = sorted({a for a, _ in sources})
        if len(sources) < 3 or len(authors) < 2:
            continue
        hints.setdefault(form, list(form))[i] = mark
        evidence[f'{form}.{i}'] = dict(authors=authors, lines=len(sources))
    return {'hints': {w: ''.join(v) for w, v in hints.items()}, 'evidence': evidence}


def training(folder, *, without_vergil=False):
    seen = set()
    for split in LATIN[:LATIN.index('latin_authors')]:
        for book, digest in BOOKS[split].items():
            author = AUTHORS[book.rstrip('0123456789')]
            if without_vergil and author == 'Vergil':
                continue
            data = (folder / (book + '.html')).read_bytes()
            if hashlib.sha256(data).hexdigest() != digest:
                raise ValueError(f'Unexpected edition: {book}')
            number = 0
            for line in data.decode().splitlines():
                if not line.startswith('<div class="line'):
                    continue
                number += 1
                row = reference(line, 'la')
                if row is None:
                    continue
                identity = key(row['text'])
                if identity in seen:
                    continue
                seen.add(identity)
                yield author, f'{book}.{number}', line


def export(result, *, compact=False):
    """Omit per-position counts only. Keep attribution and exclusions."""
    if compact:
        result = {k: v for k, v in result.items() if k != 'evidence'}
        return json.dumps(result, ensure_ascii=False, separators=(',', ':'))
    return json.dumps(result, ensure_ascii=False)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('folder', type=Path)
    parser.add_argument('--without-vergil', action='store_true',
                        help='Hold out the author of the explicitly marked Latin pauses')
    parser.add_argument('--compact', action='store_true',
                        help='Export runtime hints without the training counts')
    args = parser.parse_args()
    result = consensus(training(args.folder, without_vergil=args.without_vergil))
    if args.without_vergil:
        result['excluded'] = ['Vergil']
    result['source'] = 'David Chamberlain, https://hypotactic.com/latin/ (CC BY 4.0)'
    print(export(result, compact=args.compact))
