#!/usr/bin/env python3
"""Makes TEI of the older English translations of early Christian and Jewish writings.

The input is the folder of EPUB volumes that SermonIndex made of public domain books (<volume>.epub); the works are
listed in early_works.json. Its introductions, its numbers of sections and the editors' notes are left out; the
chapters and verses are those printed in the text.

    python3 tool/early_tei.py <folder of volumes> <folder for the TEI files> [id…]
"""
import html
import json
import os
import re
import sys
import xml.etree.ElementTree as ET
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
X = '{http://www.w3.org/1999/xhtml}'
LETTERS = [''] + [x + y for x in ['', 'z', 'zz', 'zzz', 'zzzz', 'zzzzz'] for y in 'bcdefghijklmnopqrstuvwxy']
UNIT = r'(?:chapter|chap\.?|book|letter|ode|psalm|prayer|gate|section|homily|statute)'
NUMBER = re.compile(rf'\b{UNIT},?\s+(\d+(?:\.\d+)?|[ivxlc]+)\b', re.I)
LEADING = re.compile(r'^\W*([IVXLC]+)\.\s')
BOOK = re.compile(r'^\W*book\s+(\d+|[ivxlc]+)\W+(?=chapter)', re.I)
NOTES = re.compile(r'\[[^\[\]]*\b(?:foot|end)?notes\b[^\[\]]*\]', re.I)
CREDIT = re.compile(r'^\W*(?:\[(?:Translated|By|English translation) [^\]]*\]\s*)+')
BEFORE = r'(?:^|(?<=[.?!;:,”’"\'\])—–/*\n-])[ \n]*|(?<=\s))'
ROMAN = re.compile(r'(?:^|(?<=[.?!;:,”’"\'\])—/*\n]\s)|(?<=\n))([IVXLC]{1,8})\.\s*(?=[\[(“‘"\'\x02A-Z0-9*…«À-ÖØ-ÞŒ])')
SUMMARY = re.compile(r'(?:\b[IVXLC]+\.?(?:\s?\d+)?(?:[-–,.\s]+))+(?:[A-Z][^.]*\.\s*)?$')
VERSES = {'dot': re.compile(BEFORE + r'\(?(\d{1,3})\s?(?:[ab]\s?)?\.\)?\s+(?=[\[(“‘"\'A-Za-zÀ-ÖØ-öø-ÿŒœ«*…<\d])'),
          'bare': re.compile(r'(?:^|(?<=[.?!;:,”’"\'\])—/*\n]\s)|(?<=\n))(\d{1,3})\s?[ab]?\s+(?=[\[(“‘"\'A-Za-z*…<])'),
          'round': re.compile(BEFORE + r'\((\d{1,3})\)\s+(?=\S)'),
          'raised': re.compile(r'(?:^|(?<=\s))(\d{1,2})(?=[A-Z“‘"\[(])'),
          # Only at the beginning of a paragraph.
          'beginning': re.compile(r'(?:^|(?<=\n))(\d{1,3})\s?\.\s+(?=\S)')}


def roman(s):
    if s.isdigit():
        return int(s)
    value = {'i': 1, 'v': 5, 'x': 10, 'l': 50, 'c': 100}
    total, last = 0, 0
    for c in reversed(s.lower()):
        total += value[c] if value[c] >= last else -value[c]
        last = max(last, value[c])
    return total


def tag(e):
    return e.tag.split('}')[-1]


def text(e):
    """The text of a block; \\x01 stands for the number SermonIndex put before a section."""
    s = e.text or ''
    for c in e:
        if tag(c) == 'b' and '.78em' in c.get('style', ''):
            s += '\x01'
        elif tag(c) == 'br':
            s += ' / '
        else:
            s += text(c)
        s += c.tail or ''
    return s


class Volumes:
    def __init__(self, folder):
        self.folder, self.known = folder, {}

    def files(self, volume):
        """The documents of a volume in reading order, each with its title."""
        if volume not in self.known:
            with zipfile.ZipFile(os.path.join(self.folder, volume + '.epub')) as z:
                opf = z.read('EPUB/content.opf').decode()
                names = {}
                for m in re.finditer(r'<item\b[^>]*>', opf):
                    a = dict(re.findall(r'(\S+?)="([^"]*)"', m[0]))
                    names[a['id']] = a['href']
                spine = [names[i] for i in re.findall(r'<itemref[^>]*idref="([^"]+)"', opf)]
                self.known[volume] = {h: ET.fromstring(z.read('EPUB/' + h)) for h in spine if h.endswith('xhtml')}
        return self.known[volume]

    def blocks(self, volume, names):
        """The headings and paragraphs of the documents, without what SermonIndex put before the text."""
        out = []
        for i, name in enumerate(names):
            begun, told = i > 0, False
            for e in self.files(volume)[name].find(X + 'body'):
                kind, s = tag(e), text(e).strip()
                if kind in ('h1', 'h2') or not s:
                    continue
                alone = len(e) == 1 and tag(e[0]) == 'em' and not (e.text or '').strip() and not (e[0].tail or '').strip()
                if alone and s == 'continued':
                    continue
                if not begun and kind == 'p' and not told:
                    told = not alone
                    continue
                begun = True
                out.append(('em' if alone else kind, s))
        return out


def squeeze(s):
    s = re.sub(r'\s*-{3,}\s*', '—', re.sub(r'~~|\\\*|\\', '', s))
    return re.sub(r'\s+', ' ', s).strip()


class Chapter:
    def __init__(self, head=None, n=None):
        self.head, self.n, self.blocks = head, n, []


def chapters(work, blocks):
    """The chapters by the headings, or the whole text as one."""
    by_italics = re.compile(work['chapters']) if 'chapters' in work else None
    out, title = [Chapter()], None
    if 'within' in work:
        # Chapters whose heading was read as part of the text.
        blocks = [b for kind, s in blocks for i, t in enumerate(re.split(work['within'], s))
                  for b in ([('h4', squeeze(t))] if i % 2 else [(kind, t)] if t.strip() else [])]
    for kind, s in blocks:
        if by_italics and kind == 'em' and (m := by_italics.match(s)):
            if title and not out[-1].blocks and out[-1].head == title:
                out.pop()
            out.append(Chapter(s, m[1]))
            out[-1].book = title
        elif kind == 'h4' and work.get('join'):
            continue
        elif kind == 'h4':
            title = s
            out.append(Chapter(s))
        elif kind == 'h3':
            continue
        else:
            out[-1].blocks.append((kind, s))
    out = [c for c in out if c.blocks]
    drop = re.compile(work['without']) if 'without' in work else None
    return [c for c in out if not (drop and c.head and drop.search(c.head))]


def number(work, parts):
    """The numbers of the chapters: as printed where they say it and are all different, else counted."""
    found, by_italics = [], 'chapters' in work
    for prefix, cs in parts:
        book, last = None, 0
        for c in cs:
            h, n = c.head or '', None
            if c.n:
                b = NUMBER.search(getattr(c, 'book', None) or '')
                n = f'{roman(b[1])}.{roman(c.n)}' if b else str(roman(c.n))
            else:
                if m := BOOK.search(h):
                    book, h = roman(m[1]), h[m.end():]
                m = list(NUMBER.finditer(h))
                m = m[0] if m else LEADING.search(h)
                if m:
                    n = m[1] if '.' in m[1] else str(roman(m[1]))
                    last = n
                    if book:
                        n = f'{book}.{n}'
                elif re.match(r'(the )?(prologue|preface|exordium|author)', h, re.I) and not last:
                    n = 'pr'
            if by_italics and n and not c.n:
                n += '.0'
            found.append((prefix, c, n))
    named = [n for _, _, n in found if n]
    different = len(set(named)) == len(named)
    if len(named) < 2 or len(named) < len(found) * .6 or (not different and len(parts) == 1) or work.get('counted'):
        for i, (_, c, _) in enumerate(found):
            c.n = str(i + 1)
        return
    seen, last = set(), '0'
    for prefix, c, n in found:
        if n is None and last == '0':
            n = 'pr' if '1' in named or '1.1' in named else '1'
        if n is None or (n == 'pr' and (f'{prefix}.{n}' if not different else n) in seen):
            stem = last if last != '0' else 'pr'
            n = next(stem + x for x in 'abcdefghijklmnopq' if (f'{prefix}.{stem}{x}' if not different else stem + x) not in seen)
        last = n.rstrip('abcdefghijklmnopq') if not n.startswith('pr') else '0'
        c.n = f'{prefix}.{n}' if not different else n
        assert c.n not in seen, (work['id'], c.n, c.head)
        seen.add(c.n)


def runs(found, start=1, sure=()):
    """Those of the numbers that count on: the longest row that rises, with few and small gaps.

    The program that read the pages lost some numbers and misread others.
    """
    best = []
    for i, (value, _) in enumerate(found):
        worth = 4 if i in sure else 1
        ways = [(worth - .2 * abs(value - start), None)] if start <= value <= start + 5 else []
        for j in range(max(0, i - 60), i):
            jump = value - found[j][0]
            if best[j] and 0 < jump <= 30:
                ways.append((best[j][0] + worth - min(.2 * (jump - 1), 2.5), j))
        best.append(max(ways, key=lambda w: w[0]) if ways else None)
    at = max((i for i, b in enumerate(best) if b), key=lambda i: best[i][0], default=None)
    out = []
    while at is not None:
        out.append(found[at])
        at = best[at][1]
    return out[::-1]


def join(blocks):
    """The paragraphs as one text: \\n between them, \\x02…\\x03 round lines in italics."""
    return '\n'.join(f'\x02{s}\x03' if kind == 'em' else s for kind, s in blocks)


def pieces(pattern, s, value, start=1):
    """(number, text) of a text with numbers in it; the text before the first has the number 0."""
    found = [(value(m[1]), m) for m in pattern.finditer(s)]
    # A chapter that is followed by the first verse is surely one.
    sure = {i for i, (_, m) in enumerate(found) if value is roman and s.startswith('1.', m.end())}
    marks = runs(found, start, sure)
    out, at, n = [], 0, 0
    for v, m in marks:
        out.append((n, s[at:m.start()]))
        n, at = v, m.end()
    out.append((n, s[at:]))
    return [(n, t) for n, t in out if re.search(r'\w', t)]


def divided(found):
    """Passages of more than 600 words are divided at their paragraphs: 38, 38b, 38c."""
    out = []
    for ref, s in found:
        parts = ['']
        for p in s.split('\n'):
            if len(re.findall(r'\w+', parts[-1] + p)) > 600 and re.search(r'\w', re.sub('\x04[^\x05]*\x05', '', parts[-1])):
                parts.append('')
            parts[-1] += ('\n' if parts[-1] else '') + p
        out += [(ref + (LETTERS[i] if i else ''), p) for i, p in enumerate(parts)]
    return out


def sections(work, c):
    """The passages of a chapter: (reference below the chapter, text)."""
    way, s = work.get('numbers', 'paragraphs'), join(c.blocks)
    if 'cut' in work and (m := re.search(work['cut'], s, re.M)):
        s = s[:m.start()]
    if (m := NOTES.search(s)) and m.start() > len(s) * .2:
        s = s[:m.start()]
    s = re.sub(r'\| ?[\divxl]+\b ?', '', s)
    if way == 'paragraphs':
        out, held = [], ''
        for t in re.split(r'\n|\x01', s):
            held += ('\n' if held else '') + t
            if re.search(r'\w', re.sub('\x02[^\x03]*\x03', '', held)):
                out.append(held)
                held = ''
        if held.strip():
            out.append(held) if not out else out.__setitem__(-1, out[-1] + '\n' + held)
        return [(f'p{i + 1}', t) for i, t in enumerate(out)]
    s = s.replace('\x01', '')
    if way == 'roman':
        return [(str(n), t) for n, t in pieces(ROMAN, s, roman)]
    if way == 'roman verses':
        out, above = [], ''
        for n, t in pieces(ROMAN, s, roman):
            head, above = above, ''
            if m := SUMMARY.search(t):
                t, above = t[:m.start()], m[0]
            found = pieces(VERSES['dot'], t, int)
            if len(found) == 1 and found[0][0] == 0:
                found = [(1, found[0][1])]
            elif found and found[0][0] == 0:
                head += found.pop(0)[1]
            head = squeeze(head)
            if not found:
                above = head + ' ' + above
                continue
            if head:
                found[0] = (found[0][0], f'\x04{head}\x05' + found[0][1])
            for v, u in found:
                out.append((f'{n}.{v}', u))
        return out
    found = pieces(VERSES[way], s, int)
    if work.get('through'):
        # A heading goes with the passage after it.
        for i in range(len(found) - 2, -1, -1):
            if '\x04' in found[i][1]:
                stays, goes = found[i][1].split('\x04', 1)
                found[i], found[i + 1] = (found[i][0], stays), (found[i + 1][0], '\x04' + goes + '\n' + found[i + 1][1])
        found = [(n, t) for n, t in found if re.search(r'\w', t)]
    return [(str(n), t) for n, t in found]


def escape(s):
    return html.escape(s, quote=False)


def paragraphs(s):
    """The text of a passage as TEI paragraphs."""
    out = ''
    while m := re.match('\\s*\x04(.*?)\x05', s, re.S):
        out, s = out + f'<head>{escape(squeeze(m[1]))}</head>\n', s[m.end():]
    for p in re.split(r'\n', re.sub('\x04(.*?)\x05', '\n\x02\\1\x03\n', s, flags=re.S)):
        p = squeeze(p)
        if not re.search(r'\w', p):
            continue
        p = escape(p).replace(' / ', '<lb/>').replace('\x02', '<hi rend="italic">').replace('\x03', '</hi>')
        if p.count('<hi') != p.count('</hi>'):
            p = re.sub(r'</?hi[^>]*>', '', p)
        out += f'<p>{p}</p>\n'
    return out


def body(work, volumes):
    names = work['files'] if isinstance(work['files'][0], list) else [work['files']]
    parts = []
    for i, files in enumerate(names):
        blocks = [(k, CREDIT.sub('', s)) for k, s in volumes.blocks(work['volume'], files)]
        parts.append((i + 1, blocks))
    if 'from' in work:
        blocks, begin = parts[0][1], re.compile(work['from'])
        at = next((i, m) for i, (_, s) in enumerate(blocks) if (m := begin.search(s)))
        kind, s = blocks[at[0]]
        parts[0] = (1, [b for b in blocks[:at[0]] if b[0] == 'h4'][-1:] + [(kind, s[at[1].start():])] + blocks[at[0] + 1:])
    if 'to' in work:
        blocks, end = parts[-1][1], re.compile(work['to'])
        at = next((i, m) for i, (_, s) in enumerate(blocks) if (m := end.search(s)))
        parts[-1] = (parts[-1][0], blocks[:at[0]] + [(blocks[at[0]][0], blocks[at[0]][1][:at[1].start()])])
    parts = [(i, chapters(work, b)) for i, b in parts]
    every = [c for _, cs in parts for c in cs]
    through = work.get('through', False)
    if len(every) > 1 and not through:
        number(work, parts)
    if through:
        whole, books = Chapter(), []
        for c in every:
            if through == 'books' and (m := BOOK.search(c.head)):
                whole = Chapter(m[0].strip(' —'), str(roman(m[1])))
                c.head = c.head[m.end():]
            if whole not in books:
                books.append(whole)
            head = f'\x04{squeeze(c.head)}\x05' if c.head and through != 'plain' else ''
            whole.blocks += [(kind, head + s if not i else s) for i, (kind, s) in enumerate(c.blocks)]
        every = books
    out = []
    for c in every:
        found = divided(sections(work, c))
        if not found:
            continue
        if len(every) == 1:
            out.append((None, None, found))
        else:
            out.append((c.n, c.head, found))
    return out


def convert(work, volumes):
    out = []
    seen = set()
    for n, head, found in body(work, volumes):
        head = re.sub(r'^Letters \d+-\d+ — ', '', squeeze(head or ''))
        if n:
            out.append(f'<div type="textpart" subtype="chapter" n="{n}">\n<head>{escape(head)}</head>\n')
        i = 0
        while i < len(found):
            ref, s = found[i]
            top, sub = (ref.split('.') + [None])[:2]
            if sub is not None and (i == 0 or found[i - 1][0].split('.')[0] != top):
                out.append(f'<div type="textpart" subtype="chapter" n="{top}">\n')
            whole = f'{n}.{ref}' if n else ref
            assert whole not in seen, (work['id'], whole)
            seen.add(whole)
            p = paragraphs(s)
            if head and not n and i == 0:
                p = f'<head>{escape(head)}</head>\n' + p
            out.append(f'<div type="textpart" subtype="section" n="{sub or ref}">\n{p}</div>\n')
            i += 1
            if sub is not None and (i == len(found) or found[i][0].split('.')[0] != top):
                out.append('</div>\n')
        if n:
            out.append('</div>\n')
    return header(work) + ''.join(out) + '</div>\n</body></text>\n</TEI>\n', len(seen)


def header(work):
    people = ''.join(f'<editor role="translator">{escape(p)}</editor>' for p in work.get('translators', []))
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0">
<teiHeader><fileDesc>
<titleStmt><title>{escape(work['title'])}</title><author>{escape(work['author'])}</author>{people}</titleStmt>
<publicationStmt><availability><licence target="https://creativecommons.org/publicdomain/mark/1.0/">Public domain</licence></availability></publicationStmt>
<sourceDesc><bibl>{escape(work['source'])}</bibl></sourceDesc>
</fileDesc>
<encodingDesc><p>Made by tool/early_tei.py of CrispFolio from the text as {escape(work['copy'])} transcribed it and
SermonIndex put it into volume {work['volume'].lstrip('0')} of its Early Church Fathers. Introductions and notes are left out.
Divisions p1, p2 are paragraphs, counted by the program;
38b, 38c are the parts of a long passage 38.</p></encodingDesc>
</teiHeader>
<text xml:lang="eng"><body>
<div type="translation" xml:lang="eng">
'''


def main():
    folder, target, *only = sys.argv[1:]
    with open(os.path.join(HERE, 'early_works.json')) as f:
        works = json.load(f)['works']
    volumes = Volumes(folder)
    for work in works:
        if only and work['id'] not in only:
            continue
        tei, count = convert(work, volumes)
        ET.fromstring(tei.encode())
        path = os.path.join(target, work['file'])
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'w') as f:
            f.write(tei)
        print(work['id'], count, sep='\t')


if __name__ == '__main__':
    main()
