"""Score frozen Latin previews on Kirtland's Ritchie and Hypotactic book 4.

David Chamberlain, https://hypotactic.com/latin/ (CC BY 4.0).
Only aggregate comparisons leave the temporary directory.
"""
import argparse
from hashlib import sha256
import json
from pathlib import Path
import re
import subprocess
from tempfile import TemporaryDirectory

from latin_evidence import observations
from latin_holdout import checked, normalize, windows
from latin_stem_lengths import DIGEST
from prepare_caesura import BOOKS, key, reference
from web_crispnlp import FILES

RITCHIE = '22fd887a8ac997e6acadf0c7660a7eec28641afaa68acb5459b15b932e9473a2'
VERSE = {
    'silius4': 'b18727e31c1482093545c809c9edc55ee901a61d414750b1520f5c0eb08e73dd',
    'thebaid4': 'fb9ceda47c0da487685fc73d6a5415588e81910972cf2ccb9dca559ccef0d012',
    'vflaccus4': 'a8e86bd462549e75c98c561c52fbe04294ca8432c1550759bf2b4e967a4711dd',
}
ACUTE = 'áéíóúýÁÉÍÓÚÝ'
PLAIN = str.maketrans(ACUTE, 'aeiouyAEIOUY')
TOKEN = re.compile('[a-zA-Z' + ACUTE + ']+')


def prose(text):
    body = text.split('1. _THE ARK_', 1)[1].split('\nNOTES\n', 1)[0]
    for para in re.split(r'\n{2,}', body):
        # Exclude numbered titles, English introductions, illustrations and
        # indented verse quotations. The print heading for section 11 is II.
        if not para.strip() or para.startswith((' ', '_', '[')) or para.isupper():
            continue
        para = ' '.join(para.split())
        for sentence in re.split(r'(?<=[.!?])\s+', para):
            words = list(TOKEN.finditer(sentence))
            if not words:
                continue
            yield sentence.translate(PLAIN), [
                [m.start(), m.end(), m.group().lower()] for m in words
            ]


def verse(path, seen):
    data = checked(path, VERSE[path.stem]).read_text(encoding='utf-8')
    for line in data.splitlines():
        if not line.startswith('<div class="line'):
            continue
        row = reference(line, 'la')
        if row is None:
            continue
        identity = key(row['text'])
        if identity in seen:
            continue
        seen.add(identity)
        yield from observations(line)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('folder', 'dooge', 'model'):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    for name, digest in FILES.items():
        checked(Path('build/crispnlp') / name, digest)
    training = checked(args.dooge, DIGEST).read_text(encoding='utf-8')
    prior = set(windows(tuple(map(normalize, re.findall(r'[^\W\d_]+', training)))))
    reader = checked(args.folder / 'pg8997.txt', RITCHIE).read_text(encoding='utf-8')
    sections = list(prose(reader))
    kept = [(s, w) for s, w in sections
            if not prior.intersection(windows(tuple(normalize(t[2]) for t in w)))]
    if not kept or any(not s.isascii() for s, _ in kept):
        raise ValueError('Expected plain ASCII text after removal of editorial lengths')
    if any(set(VERSE).intersection(books) for books in BOOKS.values()):
        raise ValueError('Book already used in scansion splits')
    with TemporaryDirectory() as tmp:
        folder = Path(tmp)
        plain = folder / 'sentences.txt'
        plain.write_text('\n'.join(s for s, _ in kept), encoding='utf-8')
        predictions = subprocess.check_output(
            ['node', 'tool/latin_predict.mjs', plain, args.model, '--sentences'], text=True)
        docs = [json.loads(row) for row in predictions.splitlines()]
        if len(docs) != len(kept) or any(doc['text'] != s for doc, (s, _) in zip(docs, kept)):
            raise ValueError('Sentence mismatch')
        seen = set()
        sample = dict(prose=[[doc, w] for doc, (_, w) in zip(docs, kept)],
                      verse={name: list(verse(args.folder / (name + '.html'), seen))
                             for name in VERSE})
        data = folder / 'sample.json'
        data.write_text(json.dumps(sample), encoding='utf-8')
        scores = json.loads(subprocess.check_output(
            ['dart', 'tool/latin_macrons.dart', data], text=True))
    print(json.dumps(dict(reader=RITCHIE, excluded=len(sections)-len(kept),
                          sentences=len(kept), books=VERSE, model=sha256(args.model.read_bytes()).hexdigest(),
                          scores=scores), indent=2))


if __name__ == '__main__':
    main()
