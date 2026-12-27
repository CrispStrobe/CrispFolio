#!/usr/bin/env python3
"""Turns the volumes of Schaff's Fathers, in the Theological Markup Language (ThML), into one TEI
file for each work, as tool/fathers_works.json lists them.

    python3 tool/fathers_tei.py FOLDER_OF_VOLUMES OUTPUT_FOLDER

Books, chapters, homilies and letters become `<div type="textpart">` with the number by which they
are cited. Paragraphs that begin with the number of a section ("4. Those impostors") become its
division, so that a place is the same as in the Latin or Greek: Confessions 4.3.4. A long chapter
without such numbers is divided into its paragraphs, `p1`, `p2`: nobody cites by those, so they
must not look like sections. Prefaces, essays and indexes of the editors are left out, and what is
left out is reported.
"""

import argparse
import collections
import json
import os
import re
import sys
import xml.etree.ElementTree as ET
from concurrent.futures import ProcessPoolExecutor
from xml.sax.saxutils import escape, quoteattr

HERE = os.path.dirname(os.path.abspath(__file__))
KINDS = (r'chapter|chap\.?|homily|letter|epistle|book|psalm|sermon|tractate|lecture|oration|canon|hymn|'
         r'demonstration|section|sec\.?|conference|dialogue|discourse|instruction|fragment|testimony|part')
NUMBERED = re.compile(rf'^\W*(?:the )?(?:{KINDS})\s+([ivxlc]+|\d+)\b', re.I)
# What the editors wrote themselves.
EDITORS = re.compile(
    r'^\W*(title page|note on the penitential|note\.?$|introduct(ion|ory)\b(?! discourse)|translator|editor|index|indexes|elucidation|'
    r'general note|notes? by|contents|advertisement|additional (note|introduction)|excursus|'
    r'preface to (the (benedictine|oxford|edinburgh)|volume|part)|appendix [ivx]+\. note|'
    r'general literature|regula pastoralis \(notes|registrum epistolarum \(notes|prefatory notice)', re.I)
# The heading of a chapter may stand right before the number of its first section, "Chapter 4.—5. Further".
RUN_IN = re.compile(rf'^((?:<[^>]*>|\s)*)(?:{KINDS})\.?\s+(?:[ivxlc]+|\d+)\b\.?(?:\s*\[[IVXLC]+\.?\]\.?)?\s*[.—–-]+\s*(?=§?\s*\[?\d+\.)', re.I)
# Lines of the title page of a work, which stand in its first chapter.
TITLES = re.compile(r'^\W*(\[?translated (by|from)\b.*|(chapter|homily|letter|book)\s+(i|1)\.?(\s*\(\d+\)\.?)?(\s*[—–-]+.*)?)$', re.I)
# From here to the end of a chapter the editors speak.
REMARK = re.compile(r'^\W*(general note|note by the american editor|note|elucidations?)\W*$', re.I)
# Greek in an old font, with letters of the code page 1252 for those with accents.
FONT = str.maketrans('€™ž‡šˆ›ƒ‚œ‹Ž', 'άέἔἀὲἄἑἁᾶἕᾳᾷ')
GREEK = re.compile(r'[€™ž‡šˆ›ƒ‚œ‹Ž\u0370-\u03ff\u1f00-\u1fff]+')
SECTION = re.compile(r'^\s*(?:§+\s*)?(\[?)(\d{1,3})(?:\.\]?|\](?:\.)?)\s*(?=\S)')
ROMAN = re.compile(r'^\s*(?:§+\s*)?([IVXLC]+)\.\s*(?=\S)')
# A heading within the text of a part: "Chap. II."
INNER = re.compile(r'^\W*(?:chap(?:ter)?|sec(?:tion)?|§)\.?\s*([ivxlc]+|\d+)\b\.?', re.I)
# Words of the editors in the place of a letter that they do not translate.
ONLY_SUMMARY = re.compile(r'^\W*(this letter|omitted\b|\(?another letter|a letter (from|of|in))', re.I)
LONG = 600


def roman(s):
    if s.isdigit():
        return int(s)
    values, total, last = dict(i=1, v=5, x=10, l=50, c=100), 0, 0
    for c in reversed(s.lower()):
        v = values[c]
        total += v if v >= last else -v
        last = max(last, v)
    return total


def is_div(e):
    return isinstance(e.tag, str) and re.fullmatch(r'div\d', e.tag) is not None


def squeeze(s):
    return re.sub(r'\s+', ' ', s or '').strip()


def letters(s):
    return re.sub(r'\W+', '', s or '').lower()


def title_of(div):
    return squeeze(div.get('title'))


def bible(ref):
    """`Bible:Hos.12.1` as it is, without the name of the scheme."""
    return re.sub(r'\bBible:', '', ref or '').strip()


def greek(s):
    return GREEK.sub(lambda m: m[0].translate(FONT) if re.search(r'[\u0370-\u03ff\u1f00-\u1fff]', m[0]) else m[0], s)


def is_editors(div):
    """A part that the editors wrote, by its title. A numbered chapter called `Introductory. The
    Apostle Paul Himself Not the Preacher of a New God` is the author's."""
    title = title_of(div)
    if (div.get('type') or '').lower() in ('chapter', 'homily', 'book') and div.get('n') and re.match(r'^\W*introduct', title, re.I):
        return False
    return EDITORS.match(title) is not None


def psalm(n):
    """The number that a psalm has in the Latin Bible."""
    if n < 10:
        return str(n)
    if n == 10:
        return '9b'
    if n == 116:
        return '114'
    return str(n - 1) if n < 147 else str(n)


class Writer:
    def __init__(self, work=None):
        self.work = work or {}
        self.out, self.notes, self.words, self.renumbered = [], 0, 0, 0
        self.left, self.odd = [], collections.Counter()

    # The text of a paragraph, with its notes, pages and references to the Bible.
    def inline(self, e, note=False):
        parts = [escape(e.text or '')]
        for c in e:
            tag = c.tag if isinstance(c.tag, str) else ''
            if tag == 'note':
                if not note:
                    self.notes += 1
                    text = squeeze(self.inline(c, note=True))
                    if text:
                        parts.append(f'<note n={quoteattr(c.get("n") or str(self.notes))} place="foot">{text}</note>')
                else:
                    parts.append(' ' + self.inline(c, note=True))
            elif tag == 'pb':
                if not note and c.get('n'):
                    parts.append(f'<pb n={quoteattr(c.get("n"))}/>')
            elif tag == 'scripRef':
                target, inner = bible(c.get('osisRef')), self.inline(c, note)
                parts.append(f'<ref target={quoteattr(target)}>{inner}</ref>' if target and not note else inner)
            elif tag == 'br':
                parts.append(' ')
            elif tag in ('index', 'insertIndex', 'img', 'scripCom', 'hr'):
                pass
            elif tag in ('i', 'em') and not note:
                inner = self.inline(c, note)
                parts.append(f'<hi rend="italic">{inner}</hi>' if inner.strip() else inner)
            elif tag in ('p', 'l', 'li', 'td', 'tr'):
                parts.append(' ' + self.inline(c, note) + ' ')
            else:
                parts.append(self.inline(c, note))
            parts.append(escape(c.tail or ''))
        return ''.join(parts)

    def blocks(self, e, skip_divs=True):
        """The paragraphs and verses right in a division, as (kind, plain text, TEI)."""
        for c in e:
            if not isinstance(c.tag, str) or (is_div(c) and skip_divs):
                continue
            if c.tag in ('verse', 'ul', 'ol', 'table', 'div'):
                if c.tag == 'div':
                    yield from self.blocks(c)
                    continue
                lines = [x for x in c.iter() if x.tag in ('l', 'li', 'tr')]
                tei = [squeeze(self.inline(x)) for x in lines]
                plain = squeeze(' '.join(self.plain(x) for x in lines))
                if plain:
                    yield 'lg', plain, ' '.join(f'{t}<lb/>' for t in tei if t)
            elif c.tag in ('p', 'h1', 'h2', 'h3', 'h4', 'h5', 'h6', 'cite', 'span'):
                plain = squeeze(self.plain(c))
                if re.search(r'[^\W_]', plain):
                    yield c.tag, plain, squeeze(self.inline(c))
                else:
                    # A page may begin in an empty paragraph.
                    for page in c.iter('pb'):
                        if page.get('n'):
                            yield 'pb', '', f'<pb n={quoteattr(page.get("n"))}/>'
            elif c.tag == 'pb' and c.get('n'):
                yield 'pb', '', f'<pb n={quoteattr(c.get("n"))}/>'

    def plain(self, e):
        out = [e.text or '']
        for c in e:
            if c.tag != 'note':
                out.append(self.plain(c) if isinstance(c.tag, str) else '')
            out.append(c.tail or '')
        return ''.join(out)

    def open(self, kind, n):
        self.out.append(f'<div type="textpart" subtype={quoteattr(kind)} n={quoteattr(n)}>')

    def close(self):
        self.out.append('</div>')

    def division(self, e, state, top=False):
        """What is in a division: its own text, then its parts."""
        title = title_of(e)
        # Headings: what repeats the title, and whatever stands before the first sentence.
        body, heading, begun = [], [], False
        blocks = list(self.blocks(e))
        own = next((i for i, b in enumerate(blocks) for text in self.work.get('begin', []) if re.match(text, b[1])), None)
        if own is not None:
            # The introduction of the translators is not marked as such.
            self.left.append((f'introduction to {title}', sum(len(re.findall(r'\w+', b[1])) for b in blocks[:own])))
            blocks = blocks[own:]
            begun = True
        end = next((i for i, b in enumerate(blocks) if i and len(b[1]) < 60 and REMARK.match(b[1])), None)
        if end is not None:
            self.left.append((f'{blocks[end][1]} {title}', sum(len(re.findall(r'\w+', b[1])) for b in blocks[end:])))
            blocks = blocks[:end]
        lines = [i for i, b in enumerate(blocks[:9]) if i and b[0] != 'lg' and len(b[1]) < 400 and TITLES.match(b[1])]
        if lines and own is None and all(len(b[1]) < 700 for b in blocks[:lines[-1]]):
            above = blocks[:lines[-1] + 1]
            # "Peter to James, the lord and bishop of the holy Church, wishes peace always" is text.
            greeting = [b for b in above if re.search(r'\bpeace\b', b[1])]
            above = [b for b in above if b not in greeting]
            self.left.append((f'title lines of {title}', sum(len(re.findall(r'\w+', b[1])) for b in above)))
            notes = [n for b in above for n in re.findall(r'<note .*?</note>|<pb [^>]*/>', b[2])]
            blocks = greeting + blocks[lines[-1] + 1:]
        else:
            notes = []
        bare = re.fullmatch(r'chapter (\d+)', title, re.I)
        for kind, plain, tei in blocks:
            if bare and not begun and len(plain) > 300 and re.match(rf'^{re.escape(title)}\W', plain):
                # The number of the chapter, but none of a section.
                plain, tei = plain[len(title):].lstrip('.—– '), re.sub(rf'^((?:<[^>]*>|\s)*){re.escape(title)}[.—– ]+', r'\1', tei)
            if not begun and kind != 'pb':
                run_in = RUN_IN.match(tei)
                if kind.startswith('h') and (m := INNER.match(plain)) and not NUMBERED.match(title) and not e.get('n'):
                    begun = True
                    body.append(('sec', m[1], tei))
                    continue
                if run_in:
                    tei, plain = run_in[1] + tei[run_in.end():], RUN_IN.sub('', plain)
                elif (letters(plain) and (letters(plain) in letters(title) or letters(title) and letters(title) in letters(plain)
                                          and len(plain) < 2 * len(title) + 60)
                        or kind.startswith('h') or NUMBERED.match(plain) and len(plain) < 400
                        or len(plain) < 90 and not re.search(r'[a-z][.!?”’"]$', plain) and kind != 'lg'
                        or re.match(r'^\W*argument\.?\W*—', plain, re.I) and kind != 'lg'):
                    if re.search(r'\w', plain):
                        heading.append((plain, tei))
                    continue
                begun = True
            elif kind.startswith('h') and (m := INNER.match(plain)) and any(k == 'sec' for k, _, _ in body):
                body.append(('sec', m[1], tei))
                continue
            elif kind.startswith('h') and len(plain) < 200:
                body.append(('h', plain, tei))
                continue
            body.append((kind, plain, tei))
        real = [i for i, b in enumerate(body) if b[1] and b[0] != 'h']
        if real and not top and (self.work.get('summaries') or len(real) == 1 and ONLY_SUMMARY.match(body[real[0]][1])):
            # What the editors say of a letter is not its text.
            _, plain, tei = body.pop(real[0])
            heading.append((plain, tei))
            if len(real) == 1:
                self.left.append((f'only a summary: {title}', len(re.findall(r'\w+', plain))))
        if top:
            # The title of the work itself needs no heading; its notes are kept.
            self.out.extend(n for _, t in heading for n in re.findall(r'<note .*?</note>', t))
        elif len(letters(' '.join(p for p, _ in heading))) >= len(letters(title)) * 0.8:
            self.out.append(f"<head>{' '.join(t for _, t in heading)}</head>")
        else:
            self.out.append(f'<head>{escape(title)}</head>')
            self.out.extend(n for _, t in heading for n in re.findall(r'<note .*?</note>', t))
        self.out.extend(notes)
        self.words += 0 if top else sum(len(re.findall(r'\w+', p)) for p, _ in heading)
        kept = []
        for c in e:
            if not is_div(c):
                continue
            if is_editors(c):
                self.left.append((title_of(c), len(re.findall(r'\w+', self.plain(c)))))
            else:
                kept.append(c)
        size = sum(len(re.findall(r'\w+', p)) for k, p, _ in body if k != 'sec')
        if not kept:
            return self.leaf(body, state)
        if size > 25 and not (top and size < 90):
            self.open('preface', 'pr')
            self.leaf(body, {'last': None})
            self.close()
        self.parts(kept)

    def parts(self, divs):
        numbers = self.numbers(divs)
        state = {'last': None}
        for c, n in zip(divs, numbers):
            if not re.search(r'\w', self.plain(c)):
                continue
            kind = (c.get('type') or 'chapter').lower()
            self.open(kind, n)
            inner = state if not any(is_div(x) for x in c) else {'last': None}
            self.division(c, inner)
            self.close()

    def numbers(self, divs):
        out, seen = [], set()
        found = []
        for d in divs:
            title, n = title_of(d), (d.get('n') or '').strip()
            m = NUMBERED.match(title)
            number = None
            if d.get('type') and re.fullmatch(r'[ivxlc]+|\d+', n, re.I):
                number = roman(n)
            elif m:
                number = roman(m[1])
            elif re.fullmatch(r'[IVXLC]+\.?', title):
                number = roman(title.rstrip('.'))
            found.append(number)
        pattern = self.work.get('number')
        if pattern:
            # The number in the original, which the editors give with the heading.
            given = [re.search(pattern, squeeze(' '.join(''.join(p.itertext()) for p in d if not is_div(p))[:600])) for d in divs]
            self.renumbered += sum(m is not None for m in given)
            if self.renumbered:
                return self.unlike([str(roman(m[1])) if m else psalm(n) if self.work.get('psalms') and n else f'x{n or i + 1}'
                                    for i, (m, n) in enumerate(zip(given, found))])
        for i, (d, number) in enumerate(zip(divs, found)):
            title = title_of(d)
            opening = (re.match(r'^\W*(the )?(author.s )?(preface|prologue|prooemium|argument)', title, re.I)
                       and not self.work.get('plain') and not d.get('type'))
            if number is None and opening:
                name = 'pr'
            elif number is None:
                before = next((x for x in reversed(found[:i]) if x is not None), 0 if not any(found) else None)
                after = next((x for x in found[i + 1:] if x is not None), None)
                count = 1
                j = i - 1
                while j >= 0 and found[j] is None:
                    count, j = count + 1, j - 1
                if not any(x is not None for x in found):
                    name = str(i + 1 - out.count('pr'))
                elif before is not None and (after is None or after > before + count):
                    name = str(before + count)
                else:
                    name = f'a{i + 1}'
            else:
                name = str(number)
            out.append(name)
        return self.unlike(out)

    def unlike(self, names):
        """The names with a letter where one comes again."""
        out = []
        for base in names:
            name, k = base, 0
            while name in out:
                name, k = f'{base}{chr(98 + k)}' if base[-1].isdigit() else f'{base}{k + 2}', k + 1
                self.odd['number twice'] += 1
            out.append(name)
        return out

    def leaf(self, body, state):
        """The text of a chapter, in the sections by which it is cited."""
        pieces, current, used = [], None, set()
        firsts = [int(m[2]) for k, p, _ in body if k == 'p' and (m := SECTION.match(p))]
        romans = [roman(m[1]) for k, p, _ in body if k == 'p' and (m := ROMAN.match(p))]
        # "I." may be a word, but not if II. and III. follow.
        by_roman = not firsts and len(romans) > 1 and romans[0] <= 2 and all(0 < b - a < 4 for a, b in zip(romans, romans[1:]))
        first = firsts[0] if firsts else romans[0] if by_roman else None
        inner = any(k == 'sec' for k, _, _ in body)
        if inner:
            first = 1
        for kind, plain, tei in body:
            m = SECTION.match(plain) if kind == 'p' and not inner else None
            if kind == 'sec':
                current = str(roman(plain))
                while current in used:
                    current += 'b'
                used.add(current)
                pieces.append((current, [('h', plain, tei)]))
                continue
            if by_roman and kind == 'p' and (m := ROMAN.match(plain)):
                current = str(roman(m[1]))
                used.add(current)
                tei = re.sub(r'^((?:\s|<pb [^>]*/>|<hi[^>]*>)*)(?:§+\s*)?[IVXLC]+\.\s*', r'\1', tei, count=1)
                pieces.append((current, []))
                m = None
            if m:
                n, last = int(m[2]), state['last']
                fits = str(n) not in used and (n == 1 or n == 2 and current is None or last is None or last < n <= last + 6)
                if fits:
                    state['last'] = n
                    current = str(n)
                    used.add(current)
                    pieces.append((current, []))
                    # The number is in the division now. Marks may stand before it.
                    tei = re.sub(r'^((?:\s|<pb [^>]*/>|<hi[^>]*>)*)(?:§+\s*)?\[?\d{1,3}(?:\.\]?|\](?:\.)?)\s*', r'\1', tei, count=1)
            if current is None:
                if kind == 'pb' and not pieces:
                    pieces.append((None, []))
                elif not pieces or pieces[-1][0] is None:
                    if not pieces:
                        pieces.append((None, []))
            pieces[-1][1].append((kind, plain, tei))
        numbered = [p for p in pieces if p[0] is not None]
        if numbered:
            for n, blocks in pieces:
                if n is None:
                    if not any(p for _, p, _ in blocks):
                        self.out.extend(t for _, _, t in blocks)
                        continue
                    n = 'pr' if first == 1 or str(first - 1) in used else str(first - 1)
                self.open('section', n)
                self.paragraphs(blocks)
                self.close()
            return
        blocks = [b for p in pieces for b in p[1]]
        size = sum(len(re.findall(r'\w+', p)) for _, p, _ in blocks)
        real = [b for b in blocks if b[1] and b[0] != 'h']
        if size > LONG and len(real) > 1:
            count = 0
            for b in blocks:
                if b[1] and b[0] != 'h':
                    count += 1
                    self.open('paragraph', f'p{count}')
                    self.paragraphs([b])
                    self.close()
                else:
                    self.paragraphs([b])
        else:
            self.paragraphs(blocks)

    def paragraphs(self, blocks):
        for kind, plain, tei in blocks:
            self.words += len(re.findall(r'\w+', plain))
            if kind == 'pb':
                self.out.append(tei)
            elif kind == 'h':
                self.out.append(f'<head>{tei}</head>')
            else:
                self.out.append(f'<p>{tei}</p>')


TEI = '{http://www.tei-c.org/ns/1.0}'


def renamed(work, path, count):
    """The place of a passage as the original counts, by what the table says of the work."""
    ref = '.'.join(path)
    if 'count' in work:
        return str(int(work['count']) + count) if ref != 'pr' else str(int(work['count']) - 1)
    if 'add' in work and path[0] in work['add'] and len(path) > 1:
        return '.'.join([str(int(path[1]) + work['add'][path[0]]), *path[2:]])
    if work.get('twice') and len(path) > 1 and path[-1] == path[-2]:
        path = path[:-1]
        ref = '.'.join(path)
    if ref in work.get('places', {}):
        return work['places'][ref]
    for part, firsts in work.get('chapters', {}).items():
        # Of a book, or of the whole work, the first section of each chapter.
        if '.'.join(path[:-1]) == part and path[-1].isdigit():
            chapter = sum(first <= int(path[-1]) for first in firsts)
            ref = '.'.join([*path[:-1], str(chapter), path[-1]])
    for part, moves in work.get('shift', {}).items():
        # From a chapter on, by how much the original counts differently.
        at = part.count('.') + 1 if part else 0
        if '.'.join(path[:at]) == part and len(path) > at and path[at].isdigit():
            by = [by for first, by in moves if first <= int(path[at])]
            if by:
                ref = '.'.join([*path[:at], str(int(path[at]) + by[-1]), *path[at + 1:]])
    for pattern, new in work.get('as', []):
        ref = re.sub(pattern, new, ref)
    return ref


def places(e, path=()):
    parts = [c for c in e if c.tag == TEI + 'div']
    for c in parts:
        yield from places(c, (*path, c.get('n')))
    if not parts:
        yield path


def twice(text):
    """Whether the parts have one section each, with the number of the part."""
    found = [p for p in places(ET.fromstring(text.encode()).find(f'.//{TEI}body')[0]) if p[-1:] != ('pr',)]
    pairs = [p for p in found if len(p) > 1 and p[-1].isdigit() and p[-2].isdigit()]
    return len(pairs) > 3 and all(p[-1] == p[-2] for p in pairs)


def renumber(work, text):
    """The divisions again, by the numbers of the original."""
    ET.register_namespace('', TEI[1:-1])
    root = ET.fromstring(text.encode())
    work = {**work, 'twice': twice(text)}
    top = root.find(f'.//{TEI}body')[0]
    leaves, pending, left = [], [], []

    def walk(e, path):
        if any(re.fullmatch(d, '.'.join(path)) for d in work.get('drop', [])):
            left.append((f"introduction {'.'.join(path)}", len(re.findall(r'\w+', ' '.join(spoken(e))))))
            return
        parts = [c for c in e if c.tag == TEI + 'div']
        own = [c for c in e if c.tag != TEI + 'div']
        if parts:
            pending.extend(own)
            for c in parts:
                walk(c, path + [c.get('n')])
        else:
            leaves.append((path, e.get('subtype'), pending + own))
            pending.clear()

    walk(top, [])
    for c in list(top):
        top.remove(c)
    count, last = 0, None
    for path, kind, content in leaves:
        if path != ['pr'] and 'count' in work:
            count += 1
        new = renamed(work, path, count - 1).split('.')
        if new != last:
            at = top
            for i, n in enumerate(new):
                below = [c for c in at if c.tag == TEI + 'div']
                if below and below[-1].get('n') == n and i < len(new) - 1:
                    at = below[-1]
                else:
                    at = ET.SubElement(at, TEI + 'div', type='textpart', subtype=kind if i == len(new) - 1 else 'part', n=n)
            last = new
        at.extend(content)
    return '<?xml version="1.0" encoding="UTF-8"?>\n' + ET.tostring(root, encoding='unicode') + '\n', left


def spoken(e):
    """The text in [e] without its notes."""
    yield e.text or ''
    for c in e:
        if c.tag != TEI + 'note':
            yield from spoken(c)
        yield c.tail or ''


def volume(folder, name):
    s = open(f'{folder}/{name}/{name}.xml', encoding='utf-8').read()
    s = greek(re.sub(r'<!DOCTYPE[^>\[]*(\[.*?\])?>', '', s, flags=re.S))
    root = ET.fromstring(s)
    rights = squeeze(root.findtext('.//DC.Rights'))
    if rights != 'Public Domain':
        raise SystemExit(f'{name}: the rights are {rights!r}')
    return root


def header(work, sources):
    published = '; '.join(sources)
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0">
<teiHeader><fileDesc>
<titleStmt><title>{escape(work['title'])}</title><author>{escape(work['author'])}</author>{
        ''.join(f'<editor role="translator">{escape(name)}</editor>' for name in work.get('translators', []))}</titleStmt>
<publicationStmt><availability><licence target="https://creativecommons.org/publicdomain/mark/1.0/">Public domain</licence></availability></publicationStmt>
<sourceDesc><bibl>{escape(published)}</bibl></sourceDesc>
</fileDesc>
<encodingDesc><p>Made by tool/fathers_tei.py of CrispFolio from the ThML files of the Christian Classics Ethereal
Library, which name the text as public domain. Divisions p1, p2 are paragraphs, counted by the program.</p></encodingDesc>
</teiHeader>
<text xml:lang="eng"><body>
<div type="translation" xml:lang="eng">
'''


def convert(folder, out, name, works):
    """All works that begin in one volume."""
    volumes, report = {}, []
    for work in works:
        w, divs, sources = Writer(work), [], []
        for v, ids in work['from']:
            if v not in volumes:
                root = volume(folder, v)
                volumes[v] = root, {e.get('id'): e for e in root.iter() if is_div(e)}
            root, byid = volumes[v]
            series = re.sub(r'^NPNF(\d)_0*(\d+)$', r'Nicene and Post-Nicene Fathers, series \1, volume \2',
                            re.sub(r'^ANF0*(\d+)$', r'Ante-Nicene Fathers, volume \1', v))
            sources.append(f"{series} ({squeeze(root.findtext('.//printSourceInfo/published'))})")
            divs += [byid[i] for i in ids]
        if len(divs) == 1:
            w.division(divs[0], {'last': None}, top=True)
        elif work.get('join'):
            w.parts([c for d in divs for c in d if is_div(c) and not is_editors(c)])
        else:
            w.parts(divs)
        text = header(work, sources) + '\n'.join(w.out) + '\n</div></body></text></TEI>\n'
        if any(k in work for k in ('count', 'add', 'chapters', 'shift', 'places', 'drop', 'as')) or twice(text):
            text, left = renumber(work, text)
            w.left += left
            w.words -= sum(n for _, n in left)
        ET.fromstring(text.encode())
        path = f"{out}/{work['file']}"
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'w', encoding='utf-8') as f:
            f.write(text)
        source = sum(len(re.findall(r'\w+', w.plain(d))) for d in divs)
        report.append(dict(id=work['id'], words=w.words, source=source, left=w.left, odd=dict(w.odd), size=len(text.encode())))
    return report


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    p.add_argument('folder')
    p.add_argument('out')
    p.add_argument('--works', default=HERE + '/fathers_works.json')
    p.add_argument('--report', action='store_true')
    a = p.parse_args()
    by_volume = collections.defaultdict(list)
    for w in json.load(open(a.works, encoding='utf-8'))['works']:
        if 'from' in w:
            by_volume[w['from'][0][0]].append(w)
    with ProcessPoolExecutor(4) as pool:
        jobs = [pool.submit(convert, a.folder, a.out, v, ws) for v, ws in by_volume.items()]
        rows = [r for j in jobs for r in j.result()]
    if a.report:
        json.dump(rows, sys.stdout, ensure_ascii=False)
    print(f"{len(rows)} works, {sum(r['words'] for r in rows):,} words, {sum(r['size'] for r in rows) / 1e6:.1f} MB", file=sys.stderr)


if __name__ == '__main__':
    main()
