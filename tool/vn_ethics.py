"""Reproduce the First1K Greek lemma index against CrispFolio's two Ethics readers."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import unicodedata
import xml.etree.ElementTree as ET

HERE = Path(__file__).resolve().parent
DEST = HERE.parent / 'packages/folio_import/lib/src/vn_ethics.g.dart'
PIN = '7d1ceb0a8849a07f79705836bd573917432bd173'
DIGEST = '89ed867f3d0cb6887087e3b42ef8be7580ec104f0303081f3ae4a44d60d53ab7'
ETHICS = 'f6bef505cf1e977965a31dbbe545a1c726bb13e1'
Q = '{http://www.tei-c.org/ns/1.0}'


def words(text):
    return re.findall('[α-ω]+', ''.join(c for c in unicodedata.normalize('NFD', text.casefold())
                                       if not unicodedata.combining(c)))


def columns(raw, pin):
    if hashlib.sha256(raw).hexdigest() != pin['sha256']:
        raise ValueError('Ethics source digest mismatch')
    rows = json.loads(raw)
    result = {r['ref']: r for r in rows if r['text'].strip()}
    if len(result) != len(rows):
        raise ValueError('empty or duplicate Ethics column')
    return result


def line_texts(greek):
    out = {}
    for row in greek.values():
        marks = row['lines']
        for i, mark in enumerate(marks):
            end = marks[i+1]['offset'] if i+1 < len(marks) else len(row['text'])
            if mark['n'] in out or not mark['n'].startswith(row['ref']):
                raise ValueError('ambiguous Greek line')
            out[mark['n']] = row['text'][mark['offset']:end]
    return out


# Two sound Hayduck numbers lead to the end of the preceding sentence
# in Bywater. Check both readings independently before moving the target.
# The separate stems account for τε / τ’ and the broken σχῆ μὰ.
EDITORIAL_STARTS = {
    '1131a9': ('1131a10', 'Ἐπεὶ δ’ ὅ τε ἄδικος ἄνισος καὶ τὸ ἄδικον ἄνισον',
                "Ἐπεὶ δ' ὅ τ' ἄδικος ἄνισος καὶ τὸ ἄδικον ἄνισον"),
    '1133a33': ('1133b1', 'Εἰς σχῆ μὰ δ’ ἀναλογίας οὐ δεῖ ἄγειν',
                 "εἰς σχῆμα δ' ἀναλογίας οὐ δεῖ ἄγειν"),
}


def resolve(raw, lemma, lines):
    if raw in EDITORIAL_STARTS:
        target, printed, bywater = EDITORIAL_STARTS[raw]
        prefix = ''.join(words(bywater))
        hits = [n for n, line in lines.items() if ''.join(words(line)).startswith(prefix)]
        if (hits != [target] or not ''.join(words(lemma)).startswith(''.join(words(printed)))
                or raw not in lines or list(lines).index(target) != list(lines).index(raw) + 1):
            raise ValueError('uncertain edition boundary')
        return target
    if raw != '113a24':
        if raw not in lines:
            raise ValueError('unattested Bekker line')
        return raw
    # The TEI lacks one digit. The entire seven-word lemma is unique and starts
    # on the independently numbered Greek line between 1131a18 and 1131a30.
    phrase = words(lemma)
    candidates = [n for n, line in lines.items()
                  if n.endswith(('a24', 'b24')) and words(line)[-5:] == phrase[:5] and
                  words(lines.get(n[:-2] + '25', ''))[:2] == phrase[5:]]
    if len(phrase) != 7 or candidates != ['1131a24']:
        raise ValueError('uncertain damaged locator')
    return candidates[0]


def generate(source, grc, eng):
    if hashlib.sha256(source).hexdigest() != DIGEST:
        raise ValueError('First1K source digest mismatch')
    book, = [w for w in json.loads((HERE/'aristotle_works.json').read_bytes())['works']
             if w['base_id'] == 'tlg0086.tlg010']
    greek = columns(grc, book['variants']['grc'])
    english = columns(eng, book['variants']['eng'])
    lines = line_texts(greek)
    chapter, = ET.fromstring(source).findall(f'.//{Q}div[@type="textpart"]')
    if chapter.get('n') != '1':
        raise ValueError('unexpected chapter')
    rows = []
    number = 0
    for i, node in enumerate(chapter):
        if node.tag == Q+'p':
            number += 1
        if node.tag != Q+'note' or node.get('type') != 'marginal':
            continue
        label = ''.join(node.itertext()).strip()
        if re.fullmatch(r'\d+[rv]', label):
            continue
        match = re.fullmatch(r'(?:p\.\s*)?(\d+[ab])\s*(\d+)', label)
        if not match or i+1 == len(chapter) or chapter[i+1].tag != Q+'p':
            raise ValueError(f'not a lemma start: {label}')
        lemma = ''.join(chapter[i+1].itertext())
        raw = ''.join(match.groups())
        line = resolve(raw, lemma, lines)
        column = re.sub(r'\d+$', '', line)
        if column not in english or not words(lemma):
            raise ValueError('missing Greek lemma or parallel column')
        rows.append((f'1.p{number+1}', raw, line, lemma))
    if number != 148 or len(rows) != 76 or len({r[2] for r in rows}) != len(rows):
        raise ValueError('unexpected Greek reference count')
    work, = [w for w in json.loads((HERE/'vn_commentary_inventory.json').read_bytes())['works']
             if w['slug'] == 'michael-in-ethica-v']
    links = work['links']
    if len(links) != 13:
        raise ValueError('unexpected VN range count')
    exceptions = {140590: ('1129b25', '1129b26'), 140592: ('1130a5', '1130a6')}
    out = []
    for i, (ref, raw, line, lemma) in enumerate(rows):
        section = '-'
        if i < len(links):
            section = links[i]['section_id']
            start = links[i]['target'].split(':')[1].split('-')[0]
            if section in exceptions:
                if ((line, start) != exceptions[section] or
                        words(lines[line])[-1] != words(lemma)[0] or
                        len(set(words(lines[start])) & set(words(lemma)[1:])) < 4):
                    raise ValueError('cross-line lemma unconfirmed')
            elif start != line:
                raise ValueError('unconfirmed VN link')
        out.append(f'{ref}\t{raw}\t{line}\t{section}')
    return ("// Generated by tool/vn_ethics.py. Michael of Ephesus, Hayduck 1901.\n"
            f"// First1K Greek, CC BY-SA 4.0, {PIN}.\n"
            f"// Aristotle Reader, Greek and English columns, HF {ETHICS}.\n"
            "// First1K paragraph, diplomatic start, resolved start, related VN section.\n"
            "const ethicsLemmaRows = r'''\n" + '\n'.join(out) + "\n''';\n")


if __name__ == '__main__':
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ('michael', 'grc', 'eng'):
        parser.add_argument(name, type=Path)
    args = parser.parse_args()
    DEST.write_text(generate(args.michael.read_bytes(), args.grc.read_bytes(), args.eng.read_bytes()))
