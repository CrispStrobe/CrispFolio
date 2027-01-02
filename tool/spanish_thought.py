#!/usr/bin/env python3
"""Makes TEI of printed volumes of Spanish philosophy, theology and political thought, and of old Spanish translations,
that the volunteers of the Spanish Wikisource compared with the scans, with the printed numbers and the notes.

The input is a JSON file {title: wikitext} of the scanned pages from the dump of es.wikisource.org; the volumes are
listed in spanish_thought_works.json. Each page is first written with the templates that french_thought.py knows; it
makes the TEI. Left out are running heads, pictures and tables of contents.

    python3 tool/spanish_thought.py <pages.json> <folder for the TEI files> [id…]
"""
import json
import os
import re
import sys
from collections import Counter
from multiprocessing import Pool

import french_thought
import wikisource_tei
from early_tei import HERE, escape
from french_thought import LINE, OF, SPEAKER, VERSE, WORDS, heading, verse

# Pictures, lists of contents, and what only moves or is there for the volunteers.
EMPTY = set('''icp|índice con puntos|página imagen|enlace auxiliar|modernización automática|listaref|div col|div col end|fi|zw|cp|cabecerapágina|rh|bloque bastardilla/c
bloque bastardilla/f|anteportada|#tag:references|iwpage|nr'''.replace('\n', '|').split('|'))
PARAGRAPH = set('''np|{np|nop|línea|línea adornada|raya|altura|bloque centro/c|bloque centro/f|bc/c|bc/f|c/c|c/f|margen izquierdo/f'''.split('|'))
CENTRED = {'c', 'centrar'}
# One paragraph, at the right or in the middle, or with its first line further out.
BLOCKS = {'d', 'derecha', 'bloque derecha', 'firma', 'bloque centro', 'bc', 'bd', 'sc', 'fd', 'lista simple'}
SPACE = {'brecha', 'gap', '0'}
WHOLE = set('''may|asc|menor|x-menor|xx-menor|grande|x-grande|xx-grande|xxx-grande|xxxx-grande|xxxxx-grande|xxxxxx-grande|rojo|sup|mo|gótica|small|versalita|griego|ditto'''.split('|'))
# A link, and the words that are printed.
LINKS = {'qid', 'qid obra', 'dicc lsb', 'anclaje', 'ref', 'nota'}
SIGNS = {'=': '=', 'ae': 'æ', '...': '…', '--': '—', 's': 's', 'versiculus': '℣.', 'respuesta': '℟.', 'ilegible': '[…]'}
unknown = Counter()


def local(name, given):
    name = name.strip()
    one, two, three = (given.get(k, '') for k in '123')
    if name in EMPTY or name.startswith((':', 'página:')):
        return ''
    if name in PARAGRAPH:
        return '\n\n'
    if name == 'título':
        # A title page: {+} and {_} say how large the letters are and how far apart the lines.
        return heading(re.sub(r'\s*\n\s*', LINE, re.sub(r'\{[^{}]*\}|<br\s*/?>', '\n', re.sub(r"'''", '', one)).strip()))
    if name in CENTRED:
        if given.get('clase') == 'dialogo' or re.fullmatch(r'\s*(?:CREYENTE|RACIONALISTA)\s*', one):
            return f'\n\n{SPEAKER[0]}{one.strip()}{SPEAKER[1]}\n\n'
        return heading(one)
    if re.fullmatch(r't\d', name):
        return heading(one + (LINE + given['sub'] if given.get('sub') else ''))
    if name in BLOCKS:
        return f'\n\n{one}\n\n'
    if name == 'flotador derecha':
        return ' ' + one
    if name in ('sangría', 'margen izquierdo'):
        return f'\n\n{two}\n\n'
    if name in ('ppoem', 'poema', 'poem', '#tag:poem'):
        return one if VERSE[0] in one else verse(re.sub(r'</?poem[^>]*>', '', one))
    if name in ('guión', 'guion'):
        # The whole word stands where it begins, before the next page.
        return two
    if name in ('corr', 'errata'):
        # A misprint as the volunteers corrected it.
        return two
    if name == 'vers':
        return '\n\n' + (given.get('v') or two).strip() + ' '
    if name == 'biblia':
        return three or two
    if name == 'lsb':
        return given.get('6') or given.get('5') or f'{two} {three}, {given.get("4", "")}'
    if name in ('lang', 'latín'):
        code, words = (one.strip(), two) if name == 'lang' else ('la', one)
        return f'{WORDS[0]}{code}{OF}{words}{WORDS[1]}' if re.fullmatch('[a-z]{2,3}', code) and code != 'es' else words
    if name == 'frac':
        return f'{one} {two}/{three}' if three else f'{one}/{two}'
    if name == 'uc':
        return re.sub(r'(?:^|(?<=>))[^<]*', lambda m: m[0].upper(), one)
    if name == 'espaciado':
        return two or one
    if name in ('grandeinicial', 'gota', 'gi'):
        # The first letter, which is there in italics for itself: ''C''''omo.
        return one.replace("''", '')
    if name in LINKS:
        return two
    if name in SIGNS:
        return SIGNS[name]
    if name in SPACE:
        return ' '
    if name in WHOLE:
        return one if one.strip() else two
    unknown[name] += 1
    return None


def titled(s):
    """A page whose templates and pictures have the names that french_thought.py looks for, before it reads any."""
    s = re.sub(r'(?i)(<noinclude>.*?)\{\{\s*(?:cp|cabecerapágina|rh)\s*\|', r'\1{{nr|', s, count=1, flags=re.S)
    s = re.sub(r'(?i)\[\[\s*(?:Archivo|Imagen)\s*:', '[[File:', s)
    # The signs of notes that nobody has typed.
    s = re.sub(r'(?i)<ref\b[^>]*>\s*\{\{zw\}\}\s*</ref>', '', s)
    s = re.sub(r'(?i)<(/?)refn\b', r'<\1ref', s)
    # Verse in which the names of the speakers stand between the lines.
    s = re.sub(r'(?is)<poem\b[^>]*>.*?</poem>', lambda m: re.sub(r'(\{\{c\|\{\{menor\|(?:CREYENTE|RACIONALISTA)\}\}\}\})', r'</poem>\n\n\1\n\n<poem>', m[0]), s)
    s = re.sub(r'(?i)</\s*br\s*>', '<br />', s)
    s = re.sub(r'(?i)</?(?:ruby|rp|rt|big)>', '', s)
    # A heading in the middle of the page: of several lines, or with signs of its own.
    s = re.sub(r'(?is)<center>\s*<poem>(.*?)</poem>\s*</center>', lambda m: '{{c|' + re.sub(r'\s*\n\s*', '<br />', m[1].strip()) + '}}' if len(m[1]) < 900 else m[0], s)
    return re.sub(r'(?is)<center>(.*?)</center>', lambda m: '<center>' + re.sub(r'(?m)^=+\s*(.*?)\s*=+\s*$', r'\1<br />', m[1]) + '</center>', s)


def joined(scans):
    """The pages with the words of a note at its sign: <ref name="a"></ref> … <ref follow="a">words</ref>."""
    order = sorted((t for t in scans if t.rsplit('/', 1)[1].isdigit()), key=lambda t: int(t.rsplit('/', 1)[1]))
    for i, t in enumerate(order):
        for name in re.findall(r'(?i)<ref\s+name\s*=\s*"?([^">/]+?)"?\s*>\s*</ref>', scans[t]):
            for later in order[i:i + 2]:
                m = re.search(rf'(?is)<ref\s+follow\s*=\s*"?{re.escape(name)}"?\s*>(.*?)</ref>', scans[later])
                if m and m[1].strip():
                    scans[later] = scans[later].replace(m[0], '', 1)
                    scans[t] = re.sub(rf'(?i)(<ref\s+name\s*=\s*"?{re.escape(name)}"?\s*>)\s*(</ref>)', lambda k: k[1] + m[1] + k[2], scans[t], count=1)
                    break
    return scans


def header(work):
    people = ''.join(f'<editor role="translator">{escape(p)}</editor>' for p in work.get('translators', []))
    people += ''.join(f'<editor>{escape(p)}</editor>' for p in work.get('editors', []))
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0">
<teiHeader><fileDesc>
<titleStmt><title>{escape(work['title'])}</title><author>{escape(work['author'])}</author>{people}</titleStmt>
<publicationStmt><availability><licence target="https://creativecommons.org/publicdomain/mark/1.0/">Public domain</licence></availability></publicationStmt>
<sourceDesc><bibl>{escape(work['edition'])}</bibl><bibl>Transcribed and proofread by the volunteers of Spanish Wikisource: https://es.wikisource.org/wiki/Índice:{escape(work['index'].replace(' ', '_'))}</bibl></sourceDesc>
</fileDesc>
<encodingDesc><p>Made by tool/spanish_thought.py of CrispFolio from the dump of es.wikisource.org of 1 December 2026.
Running heads, pictures and tables of contents are left out.{' [página no corregida] stands for a printed page that nobody has compared with the scan.' if work.get('missing') else ''}</p></encodingDesc>
</teiHeader>
<text xml:lang="spa"><body>
'''


def make(job):
    work, scans, path = job
    wikisource_tei.LOCAL = local
    unknown.clear()
    scans = {t.replace('Página:', 'Page:', 1): titled(s) for t, s in scans.items()}
    scans = joined(scans)
    for n in work.get('missing', []):
        scans[f"Page:{work['index']}/{n}"] = re.sub(r'(?s)(</noinclude>).*', r'\1[página no corregida]', scans[f"Page:{work['index']}/{n}"], count=1)
    text, notes, left, agree = french_thought.volume(work, scans)
    s = header(work) + french_thought.tei(work, text, notes) + '\n</body></text>\n</TEI>\n'
    rest = re.findall(r'\[\[.{0,40}|<ref.{0,30}|&lt;/?[a-z].{0,20}|[\ue000-\ue008\x02-\x08\x0b-\x1f].{0,20}', s)
    s = re.sub(r'[\ue000-\ue008\x02-\x08\x0b\x0c\x0e-\x1f]', '', s)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    open(path, 'w', encoding='utf8').write(s)
    return work['id'], len(s.encode()), dict(left), dict(agree), dict(unknown), rest


def main():
    source, out, only = sys.argv[1], sys.argv[2], sys.argv[3:]
    works = json.load(open(f'{HERE}/spanish_thought_works.json', encoding='utf8'))['works']
    scans = {}
    for t, s in json.load(open(source, encoding='utf8')).items():
        scans.setdefault(t[7:].rsplit('/', 1)[0], {})[t] = s
    jobs = [(w, scans[w['index']], f"{out}/{w['file']}") for w in works if not only or w['id'] in only]
    with Pool(4) as pool:
        for done in pool.imap(make, jobs):
            print(json.dumps(done, ensure_ascii=False))


if __name__ == '__main__':
    main()
