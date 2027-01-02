"""Score authored minimal contrasts independently of the natural prose panels."""
import argparse
from collections import Counter
import csv
from hashlib import sha256
import json
from pathlib import Path
import re
from unicodedata import normalize

from arabic_contrasts import predict

PATH = Path(__file__).with_name('data') / 'arabic_controlled.tsv'
SHA = '9b67c901d9a02765d023a80fec8142d49994a4d0c2d4e8fa09b736ba0dda18fd'


def panel():
    data = PATH.read_bytes()
    if sha256(data).hexdigest() != SHA:
        raise ValueError('Controlled panel changed')
    rows = list(csv.DictReader(data.decode().splitlines(), delimiter='\t'))
    for row in rows:
        word = row['sentence'].split()[int(row['index'])]
        bare = re.sub('[ً-ْٰ]', '', word)
        if word != row['surface'] or bare != re.sub('[ً-ْٰ]', '', row['reading']):
            raise ValueError(row)
        row['word'] = word
    if len(set(r['sentence'] for r in rows)) != len(rows):
        raise ValueError('Duplicate sentence')
    return rows


def score(rows, predictions):
    reference = {r['sentence']: r for r in rows}
    totals, audit = {}, []
    seen = set()
    for sentence, mode, token in predictions:
        row = reference[sentence]
        key = sentence, mode
        if key in seen or token['text'] != row['surface']:
            raise ValueError(key)
        seen.add(key)
        forms, index = token['analyses'], token['selected']
        if type(index) is not int or not -1 <= index < len(forms):
            raise ValueError(index)
        pick = forms[index] if index >= 0 else {}
        exact = normalize('NFC', pick.get('diac', '')) == normalize('NFC', row['reading'])
        stem = pick.get('pos') == row['stem']
        counts = totals.setdefault(mode, {}).setdefault(row['family'], Counter())
        counts.update(total=1, exact=int(exact), stem=int(stem), joint=int(stem and exact),
                      token_pos=int(token['pos'].lower() == row['stem']), missing=int(index < 0))
        audit.append([sentence, mode, token['pos'], pick.get('pos'), pick.get('diac')])
    if not totals or len(seen) != len(reference) * len(totals):
        raise ValueError('Incomplete evaluation')
    return dict(panel=SHA, totals=totals, audit=audit)


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('helper', 'model', 'manifest', 'diacritizer'):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    rows = panel()
    print(json.dumps(score(rows, predict(rows, **vars(args))), ensure_ascii=False, indent=2))
