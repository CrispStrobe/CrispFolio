"""Align CC0 Plato Reader passages with David Chamberlain's Hypotactic
Homer (CC BY 4.0, https://hypotactic.com/latin/). See docs/HEXAMETER.md.
"""
import argparse
from collections import defaultdict
import hashlib
import json
from pathlib import Path
import re
import unicodedata

from prepare_caesura import reference, tokens


def normalized(word):
    return ''.join(c for c in unicodedata.normalize('NFD', word.lower())
                   if c.isalpha()).replace('ς', 'σ')


def index_lines(rows):
    index = defaultdict(dict)
    for ref, row in rows:
        words = tuple(map(normalized, row['text'].split()))
        if len(words) < 5 or not all(words):
            continue
        index[words[:2]].setdefault(words, {})[ref] = row['scheme']
    return index


def matches(index, title, passage):
    # Never join speeches, sections, foreign insertions or editorial gaps.
    parts = re.split(r'(?<!\w)[Α-Ω]{2,5}\.|[A-Za-z0-9…<>\[\]]+|\.{3,}', passage['text'])
    for turn, part in enumerate(parts):
        words = tokens(part)
        keys = tuple(map(normalized, words))
        spans = {}
        for start in range(len(words)):
            for phrase, sources in index.get(keys[start:start+2], {}).items():
                end = start + len(phrase)
                if keys[start:end] == phrase:
                    spans[start, end] = sources
        for (start, end), sources in spans.items():
            schemes = set(sources.values())
            if len(schemes) != 1:
                continue
            shifts = []
            for delta in (-1, 1):
                a, b = start + delta, end + delta
                if a >= 0 and b <= len(words) and (a, b) not in spans:
                    shifts.append(' '.join(words[a:b]))
            yield dict(ref=f"{title}.{passage['ref']}.{turn}.{start}-{end}",
                       sources=sorted(sources), text=' '.join(words[start:end]),
                       scheme=next(iter(schemes)), shifts=shifts)


def prepare(folder):
    pins = json.loads(Path(__file__).with_name('quotation_sources.json').read_text())
    def read(name):
        data = (folder / name).read_bytes()
        if hashlib.sha256(data).hexdigest() != pins[name]:
            raise ValueError(f'Unexpected edition: {name}')
        return data.decode('utf-8')

    def homer():
        for name in pins:
            if not name.endswith('.html'):
                continue
            lines = (s for s in read(name).splitlines() if s.startswith('<div class="line'))
            for n, line in enumerate(lines, 1):
                row = reference(line, 'grc')
                if row and not re.search('[a-zA-Z]', row['text']):
                    yield f'{Path(name).stem}.{n}', row

    index = index_lines(homer())
    for name in pins:
        if name.endswith('.json'):
            for passage in json.loads(read(name)):
                yield from matches(index, Path(name).stem, passage)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('folder', type=Path)
    for sample in prepare(parser.parse_args().folder):
        print(json.dumps(sample, ensure_ascii=False))
