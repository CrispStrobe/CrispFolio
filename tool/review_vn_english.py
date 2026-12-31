"""Reproduce B07 English overlap counts from a revision/path HF mirror.

Supply a second directory with pg76464.txt, pg1584.txt and pg1635.txt
from https://www.gutenberg.org/cache/epub/<id>/pg<id>.txt and the six
held <slug>.en.xml exports. Only counts and digests enter the report.
"""
import argparse
import json
from pathlib import Path
import re

from review_vn_sections import bodies
from vetera_library_index import ROOT, digest, pins, record

READER = 'f6bef505cf1e977965a31dbbe545a1c726bb13e1'


def phrases(text):
    words = re.findall('[a-z]+', text.lower())
    return set(zip(*(words[i:] for i in range(5))))


def compare(mirror, cache, report):
    raw = (ROOT / 'vetera_library_releases/20261229-b07.json').read_bytes()
    revision = pins()[digest(raw)]
    editions = {w['slug']: w for w in json.loads(raw)['works']}
    for slug, row in report['aristotle'].items():
        work = editions[slug]
        en = mirror / revision / record(work)['variants']['path']
        other = (mirror / READER / row['reader_file']).read_bytes()
        if digest(other) != row['reader_sha256'] or work['metadata']['sha256'] != row['vn_sha256']:
            raise ValueError(f'wrong edition for {slug}')
        left = phrases(' '.join(t['text'] for t in json.loads(other)))
        right = phrases(' '.join(bodies(en, row['vn_sha256'], 'en').values()))
        if (len(left), len(right), len(left & right)) != (
                row['reader_unique'], row['vn_unique'], row['shared']):
            raise ValueError(f'overlap changed for {slug}')
    for slug, row in report['plato'].items():
        vn = phrases(' '.join(bodies(cache / (slug + '.en.xml'), row['vn_sha256'], 'en').values()))
        for book, match in row['comparisons'].items():
            data = (cache / f'pg{book}.txt').read_bytes()
            if digest(data) != match['sha256'] or len(vn) != row['vn_unique'] or (
                    len(vn & phrases(data.decode())) != match['shared']):
                raise ValueError(f'overlap changed for {slug}, PG {book}')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('mirror', type=Path)
    parser.add_argument('cache', type=Path)
    args = parser.parse_args()
    compare(args.mirror, args.cache, json.loads(Path(__file__).with_suffix('.json').read_bytes()))
    print('Verified English overlap counts')
