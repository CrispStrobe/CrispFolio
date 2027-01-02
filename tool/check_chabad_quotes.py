"""Cross-check reader addresses against parsed HTML without the generator's matcher."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import unicodedata

from lxml import html

HERE = Path(__file__).parent


def flatten(tree, path=()):
    if isinstance(tree, str):
        yield '.'.join(map(str, path)), tree
    elif tree:
        items = tree.items() if isinstance(tree, dict) else enumerate(tree, 1)
        for key, child in items:
            yield from flatten(child, path + (key,))


def load(root, registry, edition):
    row, = [r for r in registry if r['id'] == edition]
    raw = (root / row['path']).read_bytes()
    if hashlib.sha256(raw).hexdigest() != row['sha256']:
        raise ValueError('edition drift')
    entries = list(flatten(json.loads(raw)['text']))
    if len(dict(entries)) != len(entries):
        raise ValueError('duplicate reader address')
    return dict(entries)


def normalize(s):
    letters = ''.join(c for c in unicodedata.normalize("NFD", s)
                      if unicodedata.category(c) != 'Mn' and c not in "'\"׳״")
    return ' '.join(re.findall('[א-ת]+', letters))


def verify(root):
    registry = json.loads((HERE / 'chabadtext_witnesses.json').read_bytes())['works']
    index = (HERE.parent / 'packages/folio_tools/lib/src/chabad_notes.g.dart').read_text()
    pairs = re.findall(r"'judaica-etext-b\.([^']+)': \('judaica-etext-b\.([^']+)', r'''(.*?)'''", index, re.S)
    if len(pairs) != 2:
        raise ValueError('unexpected commentary index')
    for base, notes, data in pairs:
        texts, comments = load(root, registry, base), load(root, registry, notes)
        seen = set()
        multiple = 0
        for line in data.splitlines():
            target, source = line.split('|')
            note = html.fragment_fromstring(comments[source], create_parent=True)
            quote = normalize(note.xpath('.//b')[0].text_content())
            body = html.fragment_fromstring(texts[target], create_parent=True)
            for tag in body.xpath('.//sup|.//i[@class="footnote"]'):
                tag.drop_tree()
            count = len(re.findall(r'(?=\b' + re.escape(quote) + r'\b)', normalize(body.text_content())))
            if not quote or not count or source in seen:
                raise ValueError(f'check {notes} {source} → {target}')
            seen.add(source)
            multiple += count > 1
        print(base, len(seen), 'matched paragraphs,', multiple, 'with repeated wording')


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('root', type=Path)
    verify(parser.parse_args().root)
