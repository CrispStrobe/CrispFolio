"""Prepare the pinned Ennius fragments for local morphology checks.

CIRCSE Quintus Ennius opera omnia (CC BY-NC-SA 4.0). Strip the LiLa link
column, screen prior texts and write the remaining CoNLL-U to stdout.
"""
import argparse
from pathlib import Path
import sys
from latin_authors import CIRCSE218, WORKS
from latin_holdout import checked, overlaps, sentences, verses

DIGEST = 'e4ca62e490ed7478b5c4c0ff5fd319f0a5e009b1a04896f9d7a356a46a60b368'


ANNALES = '111269a71dc3edfa6e8838b549e78cf3ae8056f663f3a29d8eade7cedbab2430'


def fragments(raw):
    for block in raw.strip().split('\n\n'):
        rows = []
        for line in block.splitlines():
            if line.startswith('#'):
                continue
            fields = line.split('\t')
            if len(fields) != 11:
                raise ValueError('Expected CoNLL-U and LiLa link')
            rows.append('\t'.join(fields[:10]))
        for words in sentences(rows):
            yield words, '\n'.join(rows)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('tragedy', 'ud', 'gold', 'circse', 'newer', 'authors', 'vulgate'):
        parser.add_argument(name, type=Path)
    parser.add_argument('--annales', type=Path, help='Evaluate the Annales, excluding tragedy overlaps')
    args = parser.parse_args()
    blocks = list(fragments(checked(args.tragedy, DIGEST).read_text(encoding='utf-8')))
    tragedies = [words for words, _ in blocks]
    if args.annales:
        blocks = list(fragments(checked(args.annales, ANNALES).read_text(encoding='utf-8')))
    sample = [words for words, _ in blocks]
    prior = [checked(args.newer, CIRCSE218)]
    for name, (_, digest) in WORKS.items():
        prior.append(checked(args.authors / (name + '.conllu'), digest))
    for line in Path(__file__).with_name('latin_holdout.sha256').read_text().splitlines():
        digest, name = line.split()
        path = args.circse if name == 'circse.conllu' else (
            args.gold if name.endswith('.done.conllu') else args.ud) / name
        prior.append(checked(path, digest))
    excluded = overlaps(sample, verses(args.vulgate))
    if args.annales:
        excluded.update(overlaps(sample, tragedies))
    for path in prior:
        with path.open(encoding='utf-8') as f:
            excluded.update(overlaps(sample, sentences(f)))
    kept = [block for words, block in blocks if words not in excluded]
    if not kept:
        raise ValueError('Empty sample')
    print(f'Retained {len(kept)} of {len(blocks)} blocks', file=sys.stderr)
    sys.stdout.buffer.write(('\n\n'.join(kept) + '\n\n').encode())


if __name__ == '__main__':
    main()
