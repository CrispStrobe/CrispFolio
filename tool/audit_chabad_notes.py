"""Reproduce the two Hebrew commentary indices using local pinned Sefaria files.

Only the source addresses are generated. Never infer equivalence from numerical
position: the reference volumes use page numbers, the texts use discourses.
"""
import argparse
from collections import defaultdict, Counter
import hashlib
import html
import json
from pathlib import Path
import re

from tc_supplement_paths import address, leaves, NOTES

HERE = Path(__file__).parent
OUTPUT = HERE.parent / 'packages/folio_tools/lib/src/chabad_notes.g.dart'
REPORT = HERE / 'chabad_notes_review.json'
PAIRS = [('f2cf82c8728e', '7c85740e436b'), ('7ae771c3e65b', 'f0a0186c470e')]


def words(s):
    s = html.unescape(re.sub('<[^>]+>', ' ', NOTES.sub(' ', s)))
    s = re.sub(r"""[\u0591-\u05bd\u05bf\u05c1\u05c2\u05c4\u05c5\u05c7׳״'"]""", '', s)
    return tuple(re.findall('[א-ת]+', s))


def match(texts, notes):
    # A note's full bold incipit must occur without omissions in a single
    # paragraph. Require independent nearby evidence for the order too.
    index = defaultdict(list)
    for i, (_, s) in enumerate(texts):
        tokens = words(s)
        for j in range(len(tokens)-2):
            index[tokens[j:j+3]].append((i, j, tokens))
    counts = Counter()
    hits = {}
    pending = {}
    for n, (path, s) in enumerate(notes):
        m = re.match(r'^\s*<b>([^<>]+):\s*</b>', s)
        if not m or re.search(r'\.\s*\.|…|—|\d', m[1]):
            counts['missing_or_abridged'] += 1
            continue
        w = words(m[1])
        if len(w) < 3 or sum(map(len, w)) < 10:
            if len(w) == 2 and sum(map(len, w)) >= 10:
                pending[n] = ('short', w)
            counts['short'] += 1
            continue
        candidates = {i for i, j, tokens in index.get(w[:3], ()) if tokens[j:j+len(w)] == w}
        if len(candidates) != 1:
            if candidates:
                pending[n] = ('ambiguous', w)
            counts['ambiguous' if candidates else 'unmatched'] += 1
            continue
        hits[n] = (candidates.pop(), w)
    accepted = {}
    for n, (i, w) in hits.items():
        neighbors = [(k, dest) for k in range(n-5, n+6) if k in hits and k != n
                     for dest, quote in [hits[k]] if w != quote and notes[k][0][:-1] == notes[n][0][:-1]]
        if not neighbors or any((k-n)*(dest-i) < 0 or abs(dest-i) > 5 for k, dest in neighbors):
            counts['order_or_isolation'] += 1
            continue
        accepted[n] = i
    # Freeze independently accepted anchors. Short or repeated complete
    # quotations never corroborate one another. Only resolve whole runs.
    resolved = {}
    for start, first in accepted.items():
        end = start + 1
        while end in pending and end <= start + 3:
            end += 1
        last = accepted.get(end)
        if end == start + 1 or last not in (first, first + 1):
            continue
        if any(notes[k][0][:-1] != notes[start][0][:-1]
               or notes[k][0][-1] != notes[start][0][-1] + k - start
               for k in range(start+1, end+1)):
            continue
        if first != last and (texts[first][0][:-1] != texts[last][0][:-1]
                              or texts[last][0][-1] != texts[first][0][-1]+1):
            continue
        quotes = [hits[start][1], *(pending[k][1] for k in range(start+1, end)), hits[end][1]]
        if len(set(quotes)) != len(quotes):
            continue
        window = [(i, words(texts[i][1])) for i in range(first, last+1)]
        positions = []
        for quote in quotes:
            matches = [(i, j) for i, tokens in window for j in range(len(tokens))
                       if tokens[j:j+len(quote)] == quote]
            if len(matches) != 1:
                break
            positions.append(matches[0])
        if len(positions) != len(quotes):
            continue
        if any((i, j+len(q)) > nxt for (i,j), q, nxt in zip(positions, quotes, positions[1:])):
            continue
        for n, (i, _) in enumerate(positions[1:-1], start+1):
            resolved[n] = i
            counts[pending[n][0]] -= 1
    links = [(address(texts[i][0]), address(notes[n][0]))
             for n, i in sorted((accepted | resolved).items())]
    counts['linked'] = len(links)
    return links, counts


def audit(root):
    raw = (HERE / 'chabadtext_witnesses.json').read_bytes()
    receipt = json.loads((HERE / 'chabadtext_witnesses_revision.json').read_bytes())
    if hashlib.sha256(raw).hexdigest() != receipt['registry_sha256']:
        raise ValueError('registry drift')
    rows = {r['id']: r for r in json.loads(raw)['works']}
    def load(key):
        row = rows['sefaria-tc-' + key + '-he']
        data = (root / row['path']).read_bytes()
        if hashlib.sha256(data).hexdigest() != row['sha256']:
            raise ValueError('changed payload')
        doc = json.loads(data)
        if (doc['versionTitle'], doc['title'], doc['language']) != (row['version'], row['title'], 'he'):
            raise ValueError('edition mismatch')
        return doc
    report = dict(revision=receipt['revision'], pairs=[])
    lines = ["// Generated by tool/audit_chabad_notes.py. Addresses only.", "// dart format off",
             "part of 'parallel_navigation.dart';", "const _chabadNotes = <String, (String, String)>{"]
    for base, notes in PAIRS:
        a, b = load(base), load(notes)
        if b['title'] != 'Sources and References on ' + a['title']:
            raise ValueError('wrong commentary')
        def sections(doc):
            return {r['enTitle']: r['heTitle'] for r in doc['schema']['nodes']}
        left, right = sections(a), sections(b)
        pairs, counts, skipped = [], Counter(), []
        for key, group in b['text'].items():
            source = 'Megillat Esther' if key == 'Megilat Esther' else key
            # Reviewed spelling variants and the longer 'Discourses for ...'
            # heading. No transliteration or similarity fallback.
            alias = (base, key, left.get(source), right.get(key)) in {
                ('f2cf82c8728e', 'Shemini Atzeret', 'דרושים לשמיני עצרת', 'שמיני עצרת'),
                ('7ae771c3e65b', 'Megilat Esther', 'מגלת אסתר', 'מגילת אסתר'),
            }
            if source not in a['text'] or not left.get(source) or (left[source] != right.get(key) and not alias):
                skipped.append(key)
                continue
            def items(node, name):
                return [(p, s) for p,s in leaves(node, (name,)) if s.strip()]
            links, stats = match(items(a['text'][source],source), items(group,key))
            pairs.extend(links)
            counts.update(stats)
        if not pairs or len(set(y for x,y in pairs)) != len(pairs):
            raise ValueError('empty or repeated note identity')
        data = '\n'.join(x+'|'+y for x,y in pairs)
        if any(c in data for c in ("'''", "\r", "~")) or data.count('|') != len(pairs):
            raise ValueError('unsafe address')
        report['pairs'].append(dict(title=a['title'], skipped=skipped, counts=dict(counts),
                                   paragraphs=len(set(x for x,y in pairs)), sha256=hashlib.sha256(data.encode()).hexdigest()))
        lines.append(f"  'judaica-etext-b.sefaria-tc-{base}-he': ('judaica-etext-b.sefaria-tc-{notes}-he', r'''{data}'''),")
    return json.dumps(report, indent=2, ensure_ascii=False)+'\n', '\n'.join(lines+['};',''])


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('root', type=Path)
    parser.add_argument('--write', action='store_true')
    args = parser.parse_args()
    for path, output in zip((REPORT, OUTPUT), audit(args.root)):
        if args.write:
            path.write_text(output, encoding='utf8')
        elif path.read_text(encoding='utf8') != output:
            raise ValueError('changed evidence ' + str(path))
