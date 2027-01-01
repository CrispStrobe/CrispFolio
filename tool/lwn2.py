"""Convert Latin WordNet 2.0 CSV exports to a Latin→English TEI dictionary.

Source: ThomasK81/latinwordnet2, commit a5620e46e81821d010ea88e1c778a0717f1a8c4f,
CC BY-SA 4.0 (see README.md). Each Latin lemma is linked to its literal synsets
and English glosses. Note: the CSV files have a .bz2 suffix but are uncompressed.

Usage: python3 tool/lwn2.py CSV_DIR output.xml
"""

from __future__ import annotations

import argparse
import csv
import hashlib
import re
from pathlib import Path
from xml.sax.saxutils import escape

EXPECTED_FILES = {
    f'lwn2-{p}-{kind}.csv.bz2'
    for p in ('n', 'v', 'a', 'r')
    for kind in ('lemmas', 'lemmas-synsets', 'synsets')
}
EXPECTED_AGGREGATE = '1c64bb791ecd0254cb730b11db9fbed9841541a6f8ccd5765e82d34b42752c1b'
HEADER = (
    "Latin WordNet 2.0 (ThomasK81/latinwordnet2 commit a5620e46e81821d010ea88e1c778a0717f1a8c4f), "
    "CC BY-SA 4.0 https://creativecommons.org/licenses/by-sa/4.0/. Latin lemmas with "
    "English WordNet-style glosses; generated from the repository CSV exports. "
    "This is a semantic lexicon, not a historical dictionary edition; verify senses "
    "against a classical lexicon."
)
POS_NAMES = {'n': 'noun', 'v': 'verb', 'a': 'adj', 'r': 'adv'}


def read_csv(path: Path) -> list[dict]:
    with path.open(encoding='utf-8', newline='') as f:
        return list(csv.DictReader(f))


def clean(s: str) -> str:
    return re.sub(r'\s+', ' ', s or '').strip()


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument('dir', type=Path)
    ap.add_argument('output', type=Path)
    args = ap.parse_args()
    files = sorted(p.name for p in args.dir.iterdir() if p.name in EXPECTED_FILES)
    if set(files) != EXPECTED_FILES:
        raise SystemExit(f'Missing WordNet files: {sorted(EXPECTED_FILES - set(files))}')
    h = hashlib.sha256()
    for name in files + ['README.md']:
        h.update(name.encode())
        h.update((args.dir / name).read_bytes())
    if h.hexdigest() != EXPECTED_AGGREGATE:
        raise SystemExit('Unexpected Latin WordNet aggregate SHA-256')
    synsets: dict[tuple[str, str], tuple[str, str]] = {}
    for pos in ('n', 'v', 'a', 'r'):
        for row in read_csv(args.dir / f'lwn2-{pos}-synsets.csv.bz2'):
            synsets[(pos, row['OFFSET'])] = (clean(row.get('GLOSS')), clean(row.get('SEMFIELD')))
    entries: dict[str, dict] = {}
    for pos in ('n', 'v', 'a', 'r'):
        lemmas = read_csv(args.dir / f'lwn2-{pos}-lemmas.csv.bz2')
        links = read_csv(args.dir / f'lwn2-{pos}-lemmas-synsets.csv.bz2')
        by_uri = {r['URI']: r for r in links}
        for row in lemmas:
            lemma = clean(row.get('LEMMA'))
            uri = row.get('URI', '')
            link = by_uri.get(uri, {})
            ids = (link.get('LITERAL') or '').split()
            if not ids:
                ids = ((link.get('METONYMIC') or '') + ' ' + (link.get('METAPHORIC') or '')).split()
            defs = []
            for ident in ids:
                if '#' not in ident:
                    continue
                sp, offset = ident.split('#', 1)
                gloss, sem = synsets.get((sp, offset), ('', ''))
                if gloss:
                    label = POS_NAMES.get(sp, sp)
                    if sem:
                        label += f' [{sem}]'
                    defs.append(f'[{label}] {gloss}')
            if not defs:
                continue
            e = entries.setdefault(lemma, {
                'lemma': lemma, 'pos': set(), 'defs': [], 'principal': set(), 'alts': set()
            })
            e['pos'].add(POS_NAMES.get(pos, pos))
            for d in defs:
                if d not in e['defs']:
                    e['defs'].append(d)
            pp = clean(row.get('PRINCIPAL PARTS') or '')
            if pp:
                e['principal'].add(pp)
            alt = clean(row.get('ALTERNATIVE FORMS') or '')
            if alt and alt not in ('[]', '['):
                e['alts'].add(alt)
    with args.output.open('w', encoding='utf-8') as out:
        out.write('<?xml version="1.0" encoding="UTF-8"?>\n')
        out.write('<TEI xmlns="http://www.tei-c.org/ns/1.0">\n')
        out.write('<teiHeader><fileDesc><titleStmt>')
        out.write('<title>Latin WordNet 2.0 (Latin–English glosses)</title>')
        out.write('</titleStmt><sourceDesc><p>')
        out.write(escape(HEADER))
        out.write('</p></sourceDesc></fileDesc></teiHeader>\n<text><body>\n')
        entries_sorted = sorted(entries.values(), key=lambda e: (e['lemma'].casefold(), e['lemma']))
        for n, e in enumerate(entries_sorted, 1):
            head = e['lemma']
            body = '\n'.join(e['defs'])
            notes = [f"POS: {', '.join(sorted(e['pos']))}"]
            if e['principal']:
                notes.append('principal parts: ' + '; '.join(sorted(e['principal'])))
            if e['alts']:
                notes.append('alternative forms: ' + '; '.join(sorted(e['alts'])))
            out.write(
                f'<entry xml:id="lwn2-{n:06d}" n="lwn2-{n:06d}">'
                f'<form><orth xml:lang="la">{escape(head)}</orth></form>'
                f'<sense><def>{escape(body)}</def></sense>'
                f'<note>{escape(" · ".join(notes))} · Latin WordNet 2.0, CC BY-SA 4.0</note>'
                f'</entry>\n'
            )
        out.write('</body></text></TEI>\n')
    print(f'entries={len(entries)}')


if __name__ == '__main__':
    main()
