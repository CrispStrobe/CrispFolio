"""TEI of the German translations of the Bibliothek der Kirchenväter, from the text pages of bkv.unifr.ch.

    python3 tool/bkv_tei.py FOLDER OUT [id…]

FOLDER has over.json, what the overview of each edition says with its table of contents, and in d/KEY__SLUG/N.gz the
page of each division. tool/bkv_works.json says which editions, and for some how their passages are numbered:

    pages   which divisions of the table of contents, as a pattern of their titles; the others are left out
    skip    a pattern of titles that are left out with all that is under them
    level   how many levels of the table of contents count, from the bottom: 1 for the chapters alone
    inside  False: the numbers at the beginning of paragraphs are not places
    prefix  what stands before the numbers, where the original is cited by others
    parts   several editions of the site that are one work here, as letters: [place, key, slug]

The notes of the editors, and the pages of the print, are left out.
"""
import gzip
import html
import json
import os
import re
import sys
from xml.sax.saxutils import escape

HERE = os.path.dirname(os.path.abspath(__file__))
ORDINALS = 'erst zweit dritt viert fünft sechst sieb(?:en)?t acht neunt zehnt elft zwölft dreizehnt vierzehnt fünfzehnt sechzehnt siebzehnt achtzehnt neunzehnt zwanzigst'.split()
KIND = r'(?:(?:cap|kap|caput|kapitel|capitel|nr|num|ps|psalm|logion|§|brief|buch|homilie|rede|predigt|hauptstück|abschnitt)\b\.?\s*)?'
BEFORE = re.compile(r'\W*(?:vorwort|vorrede|proömium|prooemium|prolog|einleitung|eingang)', re.I)
INTRODUCTION = re.compile(r'\W*(?:einleitung (?:des übersetzers|zu)|allgemeine einleitung|inhaltsverzeichnis|vorbemerkung(?:en)? des übersetzers|titelseite|titel\b|impressum|register\b|literatur)', re.I)


def roman(s):
    if not re.fullmatch('(?=.)C{0,4}(?:XC|XL|L?X{0,4})(?:IX|IV|V?I{0,4})', s):
        return None
    values = [dict(I=1, V=5, X=10, L=50, C=100)[c] for c in s]
    return sum(-v if v < max(values[i:]) else v for i, v in enumerate(values))


def squeeze(s):
    return re.sub(r'\s+', ' ', s).strip()


def plain(s):
    return squeeze(html.unescape(re.sub(r'<[^>]+>', ' ', s)))


def number(title):
    """The number that a title begins with, `pr` for a preface, or None."""
    t = plain(title)
    if m := re.match(rf'[\W_]*{KIND}(\d+)(?!\d)', t, re.I):
        return m[1]
    if (m := re.match(rf'[\W_]*(?i:{KIND})([IVXLC]+)(?:\W|$)', t)) and (n := roman(m[1])):
        return str(n)
    for i, o in enumerate(ORDINALS):
        if re.match(rf'\W*(?:(?:der|die|das) )?{o}(?:e[rsn]?)?\b', t, re.I):
            return str(i + 1)
    return 'pr' if BEFORE.match(t) else None


def alone(title):
    """Whether a title is only a number: `12.`, `IV. Kapitel`."""
    return bool(re.fullmatch(rf'(?i)\W*{KIND}(?:\d+|[IVXLC]+)\W*(?:kapitel|cap|kap|buch|abschnitt)?\W*', title))


def content(page):
    """The headings and paragraphs of a page: ('h', text) and ('p', markup)."""
    i = page.find('<div class="">')
    if i < 0:
        return []
    s = page[i + 14:]
    s = s[:min([m.start() for m in re.finditer(r'<div class="(?:footnotes|ornament)|</div>', s)] or [len(s)])]
    s = re.sub(r'<sup id="fnref.*?</sup>', '', s, flags=re.S)
    s = re.sub(r'<a [^>]*/scans/[^>]*>.*?</a>', '', s, flags=re.S)
    s = re.sub(r'(?i)\[(?:Hrsg|Anm|Forts\.)[^\]]*\]', '', s)
    out = []
    for m in re.finditer(r'<(h\d|p|li|td|blockquote)\b[^>]*>(.*?)</\1>', s, re.S):
        t = re.sub(r'<br\s*/?>', '\n', m[2])
        t = re.sub(r'<(?:em|i)>(.*?)</(?:em|i)>', '\x02\\1\x03', t, flags=re.S)
        t = html.unescape(re.sub(r'<[^>]+>', '', t)).replace('\xa0', ' ').replace('\xad', '')
        t = '\n'.join(filter(None, (squeeze(x) for x in t.split('\n'))))
        t = re.sub('\x02\\s*\x03', '', t).replace(' \x03 ', '\x03 ').replace('\x03\x02', ' ').strip()
        if re.search(r'\w', t):
            out.append(('h' if m[1][0] == 'h' else 'p', t))
    return out


def parts(found, own, inside):
    """The passages of a division: (number of the section or '', headings, paragraphs)."""
    out = [['', [], []]]
    for kind, t in found:
        bare = re.sub('[\x02\x03]', '', t)
        if kind == 'h':
            # The number itself is the place.
            if not alone(bare):
                bare = re.sub(rf'^\W*{re.escape(own or "-")}\.\s+(?=\w)', '', bare)
                out[-1][1 if not out[-1][2] else 2].append(bare if not out[-1][2] else f'\x02{bare}\x03')
            continue
        m = re.match(r'\W*(\d+)\s?[.)]\s+(?=\S)', bare) if inside else None
        n = int(m[1]) if m else 0
        last = int(out[-1][0] or 0)
        if n and (n == last + 1 if last else True) and not (not last and str(n) == own and not out[-1][2]):
            text = re.sub(r'^([\W\x02]*?)\d+\s?[.)]\s+', r'\1', t, count=1)
            if out[-1][2]:
                if not out[-1][0] and n > 1:
                    # The first number is often not printed.
                    out[-1][0] = str(n - 1)
                out.append([str(n), [], [text]])
            else:
                out[-1][0], out[-1][2] = str(n), [text]
        else:
            if n and str(n) == own and not out[-1][2]:
                t = re.sub(r'^([\W\x02]*?)\d+\s?[.)]\s+', r'\1', t, count=1)
            out[-1][2].append(t)
    return [tuple(x) for x in out if x[1] or x[2]]


def passages(work, tree, page):
    """What stands at which place: (reference, headings, paragraphs)."""
    skip = re.compile(work['skip'], re.I) if 'skip' in work else None
    only = re.compile(work['pages'], re.I) if 'pages' in work else None
    path, out, held, away, seen = [], [], [], None, set()
    for i, (depth, title, division) in enumerate(tree):
        if away is not None and depth > away:
            continue
        away = None
        if INTRODUCTION.match(plain(title)) or skip and skip.search(plain(title)) or only and depth == 1 and not only.search(plain(title)):
            away = depth
            continue
        del path[depth:]
        path += [None] * (depth - len(path))
        n = number(title) if depth else None
        path.append(n)
        found = content(page(division)) if division else []
        name = plain(title)
        nested = i + 1 < len(tree) and tree[i + 1][0] > depth
        if nested and depth and not alone(name) and not any(k == 'h' for k, _ in found):
            held.append(name)
        if not found:
            continue
        if nested and sum(len(t.split()) for _, t in found) < 80:
            # A summary above the first section.
            held += [squeeze(re.sub('[\x02\x03\n]', ' ', t)) for _, t in found if not alone(re.sub('[\x02\x03]', '', t))]
            continue
        ref = [x for x in path if x]
        ref = ref[-work['level']:] if 'level' in work else ref
        for sub, heads, texts in parts(found, n, work.get('inside', True)):
            if not texts:
                held += heads
                continue
            whole = '.'.join([*ref, sub] if sub else ref) or ('1' if nested or len(tree) > 1 else '')
            if 'prefix' in work and whole:
                whole = work['prefix'] + whole
            key, k = whole, 1
            while key in seen or not key:
                k += 1
                key = (whole or 'p') + (chr(96 + k) if whole and k < 27 else str(k - (not whole)))
            seen.add(key)
            out.append((key, held + heads, texts))
            held = []
    if held and out:
        out[-1][2].extend(f'\x02{h}\x03' for h in held)
    if len(out) == 1 and len(out[0][2]) > 1:
        # A short letter without numbers: its paragraphs.
        (_, heads, texts), = out
        out = [(f'p{i + 1}', heads if not i else [], [t]) for i, t in enumerate(texts)]
    return out


def editions(work):
    return work.get('parts') or [['', work['key'], work['slug']]]


def convert(work, trees, page):
    top, found = {}, []
    for place, key, slug in editions(work):
        for ref, heads, texts in passages(work, trees[key, slug], lambda n: page(key, slug, n)):
            found.append((f'{place}.{ref}' if place else ref, heads, texts))
    for key, heads, texts in found:
        at = top
        *above, last = key.split('.')
        for a in above:
            at = at.setdefault(a, {})
            if '' not in at and not isinstance(at, dict):
                raise ValueError(key)
        at[last] = {**at.get(last, {}), '': (heads, texts)}

    def text(p):
        p = escape(p).replace('\n', '<lb/>')
        p = p.replace('\x02', '<hi rend="italic">').replace('\x03', '</hi>')
        return p if p.count('<hi') == p.count('</hi>') else re.sub(r'</?hi[^>]*>', '', p)

    def write(at, depth):
        out = ''
        for n, x in at.items():
            if n == '':
                continue
            below = [k for k in x if k]
            own = ''
            if '' in x:
                heads, texts = x['']
                own = ''.join(f'<head>{escape(squeeze(h))}</head>\n' for h in dict.fromkeys(heads)) + ''.join(f'<p>{text(t)}</p>\n' for t in texts)
                if below:
                    own = f'<div type="textpart" subtype="section" n="pr">\n{own}</div>\n'
            kind = 'section' if not below else 'book' if not depth else 'chapter'
            out += f'<div type="textpart" subtype="{kind}" n="{n}">\n{own}{write(x, depth + 1) if below else ""}</div>\n'
        return out

    return header(work) + write(top, 0) + '</div>\n</body></text>\n</TEI>\n', len(found)


def header(work):
    people = ''.join(f'<editor role="translator">{escape(p)}</editor>' for p in work.get('translators', []))
    urls = [f'https://bkv.unifr.ch/works/{key}/versions/{slug}' for _, key, slug in editions(work)]
    url = ', '.join(f'<ref target="{u}">{u}</ref>' for u in urls)
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0">
<teiHeader><fileDesc>
<titleStmt><title>{escape(work['title'])}</title><author>{escape(work['author'])}</author>{people}</titleStmt>
<publicationStmt><availability><licence target="https://creativecommons.org/publicdomain/mark/1.0/">Public domain</licence></availability></publicationStmt>
<sourceDesc><bibl>{escape(work['source'])}</bibl><bibl>Digital text: Bibliothek der Kirchenväter, Universität Freiburg (Schweiz), Gregor Emmenegger, {url}</bibl></sourceDesc>
</fileDesc>
<encodingDesc><p>Made by tool/bkv_tei.py of CrispFolio from the text pages of bkv.unifr.ch, read in December 2026 and January 2027.
Introductions, notes and the pages of the print are left out. The numbers are those of the edition; pr is a preface, p1, p2 are paragraphs, counted by the program.</p></encodingDesc>
</teiHeader>
<text xml:lang="deu"><body>
<div type="translation" xml:lang="deu">
'''


def main():
    source, out, only = sys.argv[1], sys.argv[2], sys.argv[3:]
    works = json.load(open(f'{HERE}/bkv_works.json', encoding='utf8'))['works']
    trees = {(o['key'], o['slug']): o['tree'] for o in json.load(open(f'{source}/over.json', encoding='utf8'))}
    for work in works:
        if only and not any(o in work['id'] for o in only):
            continue

        def page(key, slug, n):
            return gzip.open(f'{source}/d/{key}__{slug}/{n}.gz', 'rt', encoding='utf8').read()
        tei, count = convert(work, trees, page)
        path = f"{out}/{work['file']}"
        os.makedirs(os.path.dirname(path), exist_ok=True)
        open(path, 'w', encoding='utf8').write(tei)
        print(work['id'], count, 'passages')


if __name__ == '__main__':
    main()
