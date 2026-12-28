#!/usr/bin/env python3
"""Makes TEI for this program of English translations printed before 1701, from the files of the Text Creation Partnership.

The input is a folder with a copy of github.com/textcreationpartnership/<number> for each work, all of which are in the
public domain (CC0). The works are listed in early_english_works.json. The notes, prefaces, summaries and indexes of the
translators are left out, the spelling is that of the print.

    python3 tool/early_english_tei.py <folder of the copies> <folder for the TEI files> [id…]

A work says which kinds of divisions of the file it is cited by, from the outermost ("by": ["book", "chapter"]). Those in
OUT are left out and those in THROUGH only hold others; any other kind has to be named in the work, so that nothing is
lost unseen.
"""
import collections
import glob
import json
import os
import re
import sys
import unicodedata
import xml.etree.ElementTree as ET

from early_tei import HERE, divided, escape, roman, squeeze
from wikisource_tei import HEAD, LINE, prose, shorter

T = '{http://www.tei-c.org/ns/1.0}'
OUT = set('''notes note commentary argument epitome table_of_contents index errata illustration illustrations title_page dedication
to_the_reader translators_preface half_title encomium summary editors_addition index_of_names authors_note'''.split())
THROUGH = set('text treatise history epistles letters lives biographies body_of_book idylls Martials_epigrams part poem'.split())
# What is not of the text, or stands where the page and not the text needs it.
SILENT = {'note', 'argument', 'figure', 'pb', 'milestone', 'trailer', 'byline', 'dateline', 'fw', 'bibl', 'back', 'front'}
BLOCKS = {'p', 'l', 'lg', 'q', 'list', 'item', 'table', 'row', 'sp', 'opener', 'closer', 'floatingText', 'body', 'text', 'group', 'div', 'postscript', 'head',
          'argument', 'salute', 'signed', 'date', 'cell', 'label', 'stage', 'speaker'}
NUMERAL = r'(?:\d+|[ivxlcj]+)'
ORDINAL = r'(?:first|seconde?|third|thyrde?|fourth|fo[uv]?rthe?|fift[he]*|sixt[he]*|seu?venth|seauenth|eight[he]*|nin(?:e|)th|tenthe?|last)'
NUMBERED = re.compile(rf'(?i)^\W*(?:the[\s.]+)?(?:(?:cap|chap|chapter|capit|capi|chapiter|book|booke|lib|ep|epist|epistle|letter|idyllium|elegie|elegy|elegia|eleg|ode|epode|sect|epig)\b[\s.,]*(?:the\s+)?(?:\.?{NUMERAL}\b|{ORDINAL}\b)|{ORDINAL}\s+(?:chapter|booke?|elegie|elegy|epistle|acte?)|{NUMERAL}(?=\W*$)|{NUMERAL}\.\s*(?:chap(?:ter)?\b)?)[\s.:,]*')
ABOVE = {('y', 'e'): 'the', ('y', 't'): 'that', ('Y', 'e'): 'The', ('Y', 't'): 'That', ('y', 'at'): 'that', ('y', 'u'): 'thou', ('w', 't'): 'with', ('w', 'th'): 'with',
         ('w', 'ch'): 'which', ('W', 't'): 'With', ('W', 'ch'): 'Which', ('y', 'm'): 'them', ('y', 'n'): 'then', ('y', 'ē'): 'them', ('y', 'is'): 'this', ('y', 'ou'): 'thou', ('y', 'r'): 'your'}
LETTERS = {'ſ': 's', 'ꝙ': 'quod', 'ꝑ': 'per', 'ꝓ': 'pro', 'ꝰ': 'us', 'ꝭ': 'es', '❧': '', '¶': '', '☞': '', '❀': '', '⸬': '', '⸫': '', '⁂': '', '†': '', '‡': '', '‖': '',
           '\u00a0': ' ', '⁎': '', '∣': '', '`': '', '☉': ''}
BEGIN = 'The|And|But|He|It|In|For|This|These|They|When|Then|If|So|Now|After|Thus|At|There|Whereupon|Therefore|Yet|She|We|As|Of|To|Upon|What|Who|How|Why'
LETTERS_OF = [''] + list('bcdefghijklmnopqrstuvwxyz')
STROKE = '\u0304'


def kind(e):
    return e.tag.replace(T, '')


def inline(e):
    """The text of an element without its notes. \\x02 and \\x03 stand around italics, as the other importers have them."""
    name = kind(e)
    if name in ('gap', 'figure'):
        said = ''.join(e.itertext()).strip()
        return said if re.fullmatch('•+', said) else '[…]' if name == 'gap' and e.get('extent') != '1 page' else ''
    if name == 'g':
        ref = e.get('ref', '')
        return {'char:EOLhyphen': '\x1f', 'char:EOLunhyphen': '\x1f', 'char:abque': 'que', 'char:aber': 'er', 'char:punc': '▪', 'char:cmbAbbrStroke': STROKE,
                'char:V': 'Ʋ'}.get(ref, '' if ref in ('char:leaf', 'char:dtristar', 'char:cross') else (e.text or ''))
    if name == 'expan':
        return ''.join(inline(c) if kind(c) == 'ex' else '' if kind(c) == 'am' else inline(c) for c in e) if len(e) and not (e.text or '').strip() else inner(e)
    if name in SILENT:
        return ''
    s = inner(e)
    if name == 'hi':
        if e.get('rend') == 'sup':
            return f'\x1c{s.strip()}\x1d'
        return f'\x02{s}\x03' if re.search(r'\w', s) else s
    if name in BLOCKS:
        return f' {s} '
    return s


def inner(e):
    # The files are set out with blanks before the first child, which are not of the text.
    s = '' if len(e) and not (e.text or '').strip() and '\n' in (e.text or '') else e.text or ''
    for c in e:
        s += inline(c) + (c.tail or '')
    return s


class Words:
    """How often each word stands in the files, to write out abbreviations."""

    def __init__(self, texts):
        self.written = collections.Counter(w for s in texts for w in re.findall(r'[A-Za-z]+', s.replace('ſ', 's')))
        self.count = collections.Counter()
        for w, n in self.written.items():
            self.count[w.lower()] += n

    def begun(self, s):
        """I Know and I Ulianus at the beginning, where a large I stands before a second capital: I know, Iulianus."""
        m = re.match('([\x02\x03\\s"“\'(\\[]*)([IAO]) ([A-Z])([a-z]+)', s)
        if not m:
            # Isuppose, where nothing stands between them.
            m = re.match('([\x02\x03\\s"“\'(\\[]*)([IO])([a-z]{2,})\\b', s)
            if m and self.count[(m[2] + m[3]).lower()] < 5 and self.count[m[3]] > 50:
                return f'{m[1]}{m[2]} {m[3]}{s[m.end():]}'
            return s
        whole, word, name = (m[2] + m[3] + m[4]).lower(), m[3].lower() + m[4], m[3] + m[4]
        if self.count[whole] > 3 * self.count[word]:
            return m[1] + m[2] + word + s[m.end():]
        return m[1] + m[2] + ' ' + (word if self.written[word] > 3 * self.written[name] else name) + s[m.end():]

    def full(self, word):
        """A word with strokes for n or m: frō is from. One that can be two words stays as it is."""
        ways = ['']
        for i, c in enumerate(word):
            ways = [w + x for w in ways for x in ('nm' if c == STROKE else c)]
        ways.sort(key=lambda w: -self.count[w.lower()])
        best, other = self.count[ways[0].lower()], self.count[ways[1].lower()]
        return ways[0] if best >= 3 and best >= 20 * other else unicodedata.normalize('NFC', word).replace(STROKE, '')


def clean(s, words):
    s = re.sub(r'[ \t\r\n]+', ' ', s)
    s = re.sub('\\s*\x1f\\s*', '', s)
    s = re.sub('(?<![A-Za-z])([A-Za-z])(?:\x03)? ?\x1c([^\x1d]*)\x1d', lambda m: ABOVE.get((m[1], m[2].strip('\x02\x03')), m[1] + m[2]), s)
    s = re.sub('[\x1c\x1d]', '', s)
    s = ''.join(LETTERS.get(c, c) for c in s)
    # Ʋ is U before a consonant and after q, else V.
    s = re.sub('Ʋ', lambda m: 'V' if re.match('[AEIOUYaeiouy]', s[m.end():m.end() + 1]) and s[m.start() - 1:m.start()] not in tuple('Qq') else 'U', s)
    s = re.sub(r'(?<![IXLCDMivxlcdm])VV(?=[A-Za-z])', 'W', s)
    s = re.sub(r'(?<![ivxlc])vv(?=[a-z])|(?<=[a-z])vv\b', 'w', s)
    s = re.sub(f'[A-Za-z{STROKE}]*{STROKE}[A-Za-z{STROKE}]*', lambda m: words.full(m[0]), s)
    # A stop that could not be read: a full stop at the end and before a word that begins a sentence, else it is left out.
    s = re.sub(rf'\s*▪(?=\s*$|\s+(?:{BEGIN})\b)', '.', s).replace('▪', '')
    s = re.sub('\\s+([,;:.?!)])', r'\1', s)
    # A star points to a note, a row of them is a gap.
    s = re.sub(r'(?<!\*)(?<!\* )\*(?! ?\*)', '', s)
    s = re.sub('\x02(\\s*)\x03', r'\1', s)
    return re.sub(' {2,}', ' ', s).strip()


def initial(s):
    """WHen, THE and VVhen at the beginning of a paragraph, after a large first letter."""
    m = re.match('((?:1\\. )?[\x02\x03\\s"“\'(\\[]*)([A-Z]{2,})([a-z\u00c0-\u024f]*)(?=([^A-Za-z]*)(\\w*))', s)
    if not m or (not m[3] and (m[5].isupper() and len(m[5]) > 1 or re.fullmatch('[IVXLCDM]+', m[2]) and m[2] not in ('I', 'DID', 'MILD'))):
        return s
    word = m[2] + m[3]
    if m[3] and len(m[2]) > 2 and not m[2].startswith('VV'):
        return s
    word = re.sub('^VV', 'W', word)
    # Capitals have V for U, too: MVSES.
    return m[1] + word[0] + re.sub('v(?![aeiouy])', 'u', word[1:].lower()) + s[m.end(3):]


def heading(s):
    """A heading without the number, or nothing if it says no more."""
    s = re.sub('[\x02\x03]', '', s)
    s = re.sub(rf'(?i)^\W*the[\s.]+{NUMERAL}[\s.]*$', '', NUMBERED.sub('', s, count=1))
    s = re.sub(rf'(?i)[\s.,]*\b(?:the\s+)?(?:cap|chap|chapter|capit|capi|chapiter)\b[\s.,]*(?:\.?{NUMERAL}\b)?[\s.]*$|\s*\bthe\s+\S+\s+chapter[\s.]*$', '', s)
    s = squeeze(s).strip(' .,:')
    s = re.sub(r'[,;]?(?:\s*\b(?:or|and))?\s*\[…\][\s.]*$', '', s)
    return s if len(re.findall(r'[^\W\d_]', s)) > 2 else ''


def counting(given):
    """The numbers of the divisions in a row. Those that rise are kept; one that does not fit has the place between its neighbours, or 7b."""
    best = []
    for i, n in enumerate(given):
        ways = [(best[j][0] + 1, -(n - given[j]), j) for j in range(i) if n is not None and best[j] and given[j] < n]
        best.append(max([(1, -n, None), *ways], key=lambda w: w[:2]) if n is not None and n > 0 else None)
    keep, at = set(), max((i for i, b in enumerate(best) if b), key=lambda i: best[i][:2], default=None)
    while at is not None:
        keep.add(at)
        at = best[at][2]
    out, last, letters = [], 0, 0
    for i, n in enumerate(given):
        after = next((given[j] for j in range(i, len(given)) if j in keep), None)
        if i in keep:
            last, letters = n, 0
        elif after is None or last + 1 < after:
            last, letters = last + 1, 0
        else:
            letters += 1
        out.append(f'{last}{LETTERS_OF[letters]}')
    return out


def picked(root, name, first, last=None, open_=False):
    """The file with only some of its divisions of a kind, the first being 1: one Life of all the Lives. Where the work is
    cited by the divisions within one, that one is opened."""
    found = [x for x in root.iter(T + 'div') if x.get('type') == name][first - 1:last or first]
    assert len(found) == (last or first) - first + 1, name
    new = ET.Element(T + 'TEI')
    body = ET.SubElement(ET.SubElement(new, T + 'text'), T + 'body')
    body.extend([x for x in found[0] if kind(x) != 'head'] if open_ and not last else found)
    return new


class Work:
    def __init__(self, work, root, words):
        root = picked(root, *work['pick'], open_=bool(work['by'])) if 'pick' in work else root
        self.work, self.root, self.words, self.found, self.unknown = work, root, words, [], collections.Counter()
        self.out = (OUT | set(work.get('out', []))) - set(work.get('in', []))
        self.by = [set(x.split('|')) for x in work['by']]
        self.parents = {x: e for e in root.iter() for x in e}
        text = root.find(T + 'text')
        for c in text.findall(f'{T}front/{T}div') if 'front' in work else []:
            # A preface of the author's own stands with those of the translator.
            if re.search(work['front'], c.get('type') + ' ' + self.said(c)):
                self.leaf(c, ['pr'])
        self.numbers = {}
        self.walk(text, [], 0)

    def said(self, c):
        """What stands above a division."""
        return re.sub('[\x02\x03]', '', clean(' '.join(inline(h) for h in c.findall(T + 'head')), self.words))

    def blocks(self, e, out):
        """The blocks below an element: ('head' | 'p' | 'l', text), and the divisions as they are."""
        for c in e:
            name = kind(c)
            if name in ('div',):
                out.append(('div', c))
            elif name == 'head':
                s = clean(inline(c), self.words)
                if s and self.work.get('heads') != 'out':
                    out.append(('head', s))
            elif name not in self.work.get('in', []) and (name in SILENT or name in self.work.get('silent', []) or name == 'epigraph'):
                continue
            elif name == 'epigraph':
                self.blocks(c, out)
            elif name == 'l':
                out.append(('l', clean(inline(c), self.words)))
            elif name == 'lg' and self.work.get('leaf') == 'stanzas' and (c.get('n') or '').isdigit():
                out.append(('stanza', c.get('n')))
                self.blocks(c, out)
            elif name == 'sp':
                said = [clean(inline(x), self.words) for x in c if kind(x) == 'speaker']
                inside = self.blocks([x for x in c if kind(x) != 'speaker'], [])
                if said and inside and inside[0][0] != 'div':
                    inside[0] = (inside[0][0], f'\x02{said[0]}\x03 {initial(inside[0][1])}')
                out += inside
            elif name in ('lg', 'floatingText', 'body', 'text', 'group', 'list', 'table', 'q', 'postscript') and any(kind(x) in BLOCKS for x in c):
                self.blocks(c, out)
            elif name == 'p' and any(kind(x) in ('l', 'lg', 'list', 'floatingText') or kind(x) == 'q' and any(kind(y) in ('l', 'lg', 'p') for y in x) for x in c):
                # Verses and lists within a paragraph.
                held, n = c.text or '', c.get('n')
                for x in c:
                    if kind(x) in ('l', 'lg', 'list', 'floatingText', 'q') and any(kind(y) in BLOCKS for y in ([x] if kind(x) == 'l' else x)):
                        self.paragraph(held, out, n)
                        held, n = '', None
                        self.blocks([x] if kind(x) == 'l' else x, out)
                    else:
                        held += inline(x)
                    held += x.tail or ''
                self.paragraph(held, out, n)
            else:
                self.paragraph(inline(c), out, c.get('n'))
        return out

    def paragraph(self, s, out, n=None):
        s = clean(s, self.words)
        if re.search(r'\w', s):
            out.append((f'p{n}' if n and self.work.get('numbered') and n.isdigit() else 'p', s))

    def walk(self, e, ref, depth):
        """Goes down through the divisions to those by which the text is cited."""
        for c in e:
            name = kind(c)
            if name in ('text', 'group', 'body', 'floatingText'):
                self.walk(c, ref, depth)
            elif name == 'div':
                self.division(c, ref, depth)

    def division(self, c, ref, depth):
        t = c.get('type')
        if t in self.out or 'only' in self.work and self.outermost(c) is c and not re.search(self.work['only'], self.said(c)):
            return
        if depth == 0 and self.contains(c):
            self.walk(c, ref, depth)
        elif not self.by:
            self.leaf(c, [])
        elif depth < len(self.by) and t in self.by[depth]:
            n = self.number(c, depth)
            here = self.moved(ref + [n])
            if not depth and int(re.sub(r'\D', '', n) or 0) > self.work.get('upto', 999):
                return
            if depth + 1 == len(self.by) or not any(x.get('type') in self.by[depth + 1] for x in c.iter(T + 'div')):
                self.leaf(c, here)
            else:
                blocks = []
                for x in c:
                    if kind(x) not in ('div', 'head'):
                        self.blocks([x], blocks)
                if any(re.search(r'\w', s) for k, s in blocks if k != 'div') and not self.work.get('loose') == 'out':
                    self.found.append((self.moved(here + ['pr']), blocks))
                self.walk(c, here, depth + 1)
        elif t in self.work.get('before', []):
            self.leaf(c, ref + ['pr'], self.by[depth])
            self.walk(c, ref, depth)
        elif t in THROUGH or t in self.work.get('through', []):
            if not any(x.get('type') in self.by[depth] for x in c.iter(T + 'div')):
                self.unknown[f'nothing in: {t}'] += 1
            self.walk(c, ref, depth)
        else:
            self.unknown[t] += 1

    def number(self, c, depth):
        """The number of a division: that of the file, unless it is misprinted, else the next one."""
        for pattern, name in self.work.get('names', {}).items() if not depth else []:
            if re.search(pattern, self.said(c)):
                return name
        if c not in self.numbers:
            above = self.above(c, depth)
            together = [x for x in above.iter(T + 'div') if x.get('type') in self.by[depth] and not self.passed(x, above, depth)]
            given = [x.get('n') or '' for x in together]
            given = [int(n) if n.isdigit() else roman(n) if re.fullmatch('(?i)[ivxlc]+', n) else None for n in given]
            if 'signs' in self.work and depth + 1 == len(self.by):
                # Verse and prose are counted each for itself: m1, p1.
                given = [None if x.get('type') != c.get('type') else n for x, n in zip(together, given)]
                together, given = zip(*[(x, n) for x, n in zip(together, given) if x.get('type') == c.get('type')])
            if depth in self.work.get('counted', []):
                given = [None] * len(given)
            told = counting(given)
            self.unknown.update(f'{x.get("n")} is {n}' for x, g, n in zip(together, given, told) if g is not None and str(g) != n)
            self.numbers.update(zip(together, told))
        return (self.work.get('units', [''] * 9)[depth] or '') + self.work.get('signs', {}).get(c.get('type'), '') + self.numbers[c]

    def moved(self, ref):
        """The number in use today, where the old edition counted otherwise: [old, new] or [first, last, by how many]; new
        names the book, too, if they belong to another one, and there it is a fourth thing in the list."""
        for rule in self.work.get('moved', []):
            first, *above = reversed(rule[0].split('.'))
            if ref[:-1] == above[::-1] and (len(rule) == 2 and ref[-1] == first or len(rule) > 2 and ref[-1].isdigit() and int(first) <= int(ref[-1]) <= rule[1]):
                if len(rule) == 2:
                    return rule[1].split('.') if '.' in rule[1] else ref[:-1] + [rule[1]]
                return (rule[3:] or ref[:-1]) + [str(int(ref[-1]) + rule[2])]
        return ref

    def above(self, c, depth):
        """The division in which those of this depth are counted."""
        if not depth:
            return self.root
        while (c := self.parents[c]).get('type') not in self.by[depth - 1]:
            pass
        return c

    def passed(self, x, above, depth):
        """Whether a division stands within one that is left out, or within another of its kind."""
        here = x
        while here is not above:
            if here.get('type') in self.out or here is not x and here.get('type') in self.by[depth] and not self.contains(here) or here.tag in (T + 'front', T + 'back'):
                return True
            here = self.parents[here]
        return above is self.root and 'only' in self.work and not re.search(self.work['only'], self.said(self.outermost(x)))

    def contains(self, c):
        """Whether a division only holds the numbered ones, although it is called like them."""
        return 'container' in self.work and bool(re.search(self.work['container'], self.said(c)))

    def outermost(self, e):
        while True:
            up = self.parents[e]
            while up is not self.root and up.tag != T + 'div':
                up = self.parents[up]
            if up is self.root:
                return e
            e = up

    def leaf(self, c, ref, but=()):
        found = []

        def down(e):
            for k, s in self.blocks(e, []):
                if k != 'div':
                    found.append((k, s))
                    continue
                t = s.get('type')
                if t in self.out or t in but:
                    continue
                if t not in THROUGH and t not in self.work.get('within', []):
                    self.unknown[f'within: {t}'] += 1
                down(s)
        down(c)
        self.found.append((ref, found))

    def passages(self):
        """(reference, text) of all passages."""
        out, seen = [], set()
        for ref, blocks in self.found:
            heads, body, begun = [], [], False
            for k, s in blocks:
                if k == 'stanza':
                    body.append((k, s))
                elif k == 'head':
                    h = heading(s) if not begun else squeeze(re.sub('[\x02\x03]', '', s))
                    # The title of the book, where the whole book is the division.
                    title = not begun and (self.work.get('untitled') or self.by and 'book' in self.by[-1] and re.search(r'(?i)\bbooke?s?\b|\blib\b', s) or h.isupper() and not self.by)
                    if h and not title:
                        body.append(('head', h))
                else:
                    if not begun:
                        s, begun = self.words.begun(initial(s)), True
                    elif k != 'l':
                        s = self.words.begun(initial(s))
                    body.append((k, s))
            if self.work.get('marks'):
                body = unmarked(body)
            if self.work.get('strokes'):
                body = [x for k, s in body for x in ([(k, t) for t in at_strokes(s)] if k == 'p' else [(k, s)])]
            way = self.work.get('leaf', 'whole')
            for n, s in {'whole': whole, 'paragraphs': paragraphs, 'flowing': flowing, 'numbered': numbered, 'given': lambda b: given(b, self.work['starts']), 'chapters': chapters, 'roman': in_roman, 'verses': verses, 'lines': lines, 'stanzas': stanzas}[way](body):
                name = '.'.join(x for x in ref + [n] if x).replace('.+', '')
                if name in seen:
                    # 15b is the second chapter 15 of the print, and also the second part of a long one.
                    stem = re.sub('(?<=[0-9r])[a-z]?$', '', name)
                    name = next(stem + x for x in LETTERS_OF[1:] if stem + x not in seen)
                seen.add(name)
                out.append((name, s))
        return out


def at_strokes(s, length=200):
    """A long paragraph in parts, for the first prints: they have a stroke where later ones have a comma or a full stop."""
    out = ['']
    for t in re.split(r'(?<= /) (?=[\x02(]*[A-Z])', s):
        if len(out[-1].split()) > length:
            out.append('')
        out[-1] += (' ' if out[-1] else '') + t
    return out


def unmarked(blocks):
    """Without the numbers 1, 2, 3 that point to the notes."""
    out, last = [], 0
    for k, s in blocks:
        def mark(m):
            nonlocal last
            n = int(m[1])
            if last < n <= last + 3:
                last = n
                return ''
            return m[0]
        out.append((k, re.sub(r'(?<!\S)\[?(\d+)\]? *(?=[^\W\d]|[\x02(“"])', mark, s) if k != 'head' else s))
    return out


def joined(blocks):
    """The blocks as lines of text: a paragraph is one line, verses are held together by LINE."""
    out, verse = [], False
    for k, s in blocks:
        if k == 'l':
            if verse:
                out[-1] += LINE + s
            else:
                out.append(s)
            verse = True
        else:
            out.append(HEAD % s if k == 'head' else s)
            verse = False
    # A heading stands on the line of what follows it.
    return re.sub('\x05\n', '\x05', '\n'.join(out))


def whole(blocks):
    s = shorter(joined(blocks))
    if not re.search(r'\w', re.sub('\x04[^\x05]*\x05', '', s)):
        return []
    # The + says that the letter belongs to the number above.
    return [('+' + n if n else '', t) for n, t in divided([('', s)])]


def paragraphs(blocks):
    out = []
    for line in shorter(joined(blocks)).split('\n'):
        if re.search(r'\w', re.sub('\x04[^\x05]*\x05', '', line)):
            out.append(line)
    return divided([(f'p{i}', s) for i, s in enumerate(out, 1)])


def flowing(blocks):
    """Paragraphs, where one goes on after the verses that it quotes."""
    out = []
    for line in shorter(joined(blocks)).split('\n'):
        said = re.sub('[\x02\x03]', '', re.sub('\x04[^\x05]*\x05', '', line)).strip()
        if not re.search(r'\w', said):
            continue
        if out and (said[0].islower() or LINE in line or not re.search('[.?!][)”"’\']*$', re.sub('[\x02\x03 ]+$', '', out[-1]))):
            out[-1] += '\n' + line
        else:
            out.append(line)
    return divided([(f'p{i}', s) for i, s in enumerate(out, 1)])


def numbered(blocks):
    """Paragraphs with the numbers that the print gives them; what stands before the first is the preface."""
    out = [('pr', [])]
    for k, s in blocks:
        if k == 'p' and (m := re.match(r'(\d+)\. ', s)):
            k += m[1]
        if k[0] == 'p' and k[1:]:
            n, last = int(k[1:]), int(out[-1][0]) if out[-1][0] != 'pr' else 0
            if last < n <= last + 4:
                out.append((str(n), []))
                s = re.sub(r'^\W*\d+\W*', '', s)
                s = initial(s)
        out[-1][1].append((k[0] if k[0] == 'p' else k, s))
    if len(out) == 1:
        return whole(out[0][1])
    if out[1][0] == '2':
        out[0] = ('1', out[0][1])
    return [(n + x.strip('+'), s) for n, b in out if b for x, s in whole(b)]


def given(blocks, starts):
    """The same by a list of where each number begins, for a print that numbers only some of its paragraphs: {"13": 14}
    is the 14th paragraph. It was made from the numbers of the print and by comparing names and lengths with the original."""
    at = {n: k for k, n in starts.items()}
    out, count = [], 0
    for k, s in blocks:
        if k == 'p':
            count += 1
            if count in at:
                out.append((at[count], []))
                s = initial(re.sub(r'^\W*\d+\W*', '', s))
        out[-1][1].append((k, s))
    return [(n + x.strip('+'), s) for n, b in out for x, s in whole(b)]


def in_roman(blocks):
    """Those of chapters, while the originals are cited by the sections in them: c1."""
    return [('c' + n if n[:1].isdigit() else n, s) for n, s in chapters(blocks)]


def chapters(blocks):
    """The same where the numbers are Roman."""
    return numbered([(k, re.sub(r'^([IVXL]+)\. ', lambda m: f'{roman(m[1])}. ', s) if k == 'p' else s) for k, s in blocks])


def verses(blocks, length=30):
    """Poems in passages of about 30 verses that end with a sentence."""
    out, held = [], []
    for i, (k, s) in enumerate(blocks):
        held.append((k, s))
        rest = sum(k != 'head' for k, _ in blocks[i + 1:])
        n = sum(k != 'head' for k, _ in held)
        if rest > 8 and (n >= length - 6 and re.search('[.?!:][\x03)”"’\']*$', s) or n >= length + 15):
            out.append(held)
            held = []
    if held:
        out.append(held)
    out = [joined(x) for x in out]
    out = [s for s in out if re.search(r'\w', re.sub('\x04[^\x05]*\x05', '', s))]
    return [('', out[0])] if len(out) == 1 else [(f'p{i}', s) for i, s in enumerate(out, 1)]


def stanzas(blocks):
    """The stanzas of a poem by their numbers. What stands between or behind them is not of the poet."""
    out = []
    for k, s in blocks:
        if k == 'stanza':
            out.append((s, []))
        elif k == 'l' and out:
            out[-1][1].append((k, re.sub(r'^\d+\s+', '', s) if not out[-1][1] else s))
    return [(n, joined(b)) for n, b in out if b]


def lines(blocks):
    """A poem translated line for line: its passages have the number of their first verse, as the original has."""
    out, at = [], 1
    for n, s in verses(blocks):
        out.append((str(at), s))
        at += s.count(LINE) + 1
    return out


def source(work):
    people = ' and '.join(work.get('translators', []))
    return work['source'] + (f'; tr. {people}' if people else '')


def header(work):
    people = ''.join(f'<editor role="translator">{escape(p)}</editor>' for p in work.get('translators', []))
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0">
<teiHeader><fileDesc>
<titleStmt><title>{escape(work['title'])}</title><author>{escape(work['author'])}</author>{people}</titleStmt>
<publicationStmt><availability><licence target="https://creativecommons.org/publicdomain/zero/1.0/">CC0 1.0</licence></availability></publicationStmt>
<sourceDesc><bibl>{escape(work['source'])}</bibl><bibl>Typed from the print by the Early English Books Online Text Creation Partnership: https://github.com/textcreationpartnership/{work['tcp']}</bibl></sourceDesc>
</fileDesc>
<encodingDesc><p>Made by tool/early_english_tei.py of CrispFolio. Prefaces, summaries and notes of the translators are left out.
The spelling is that of the print, but the long s is s, vv is w, and words divided at the end of a line and most abbreviations are written out.
A dot (•) is a letter that could not be read, […] a word or more. Divisions p1, p2 are paragraphs or groups of verses, counted by the program;
c1, c2 are the chapters of the translation, where the original is cited by other numbers; 38b, 38c are the parts of a long passage 38.</p></encodingDesc>
</teiHeader>
<text xml:lang="eng"><body>
<div type="translation" xml:lang="eng">
'''


def write(found):
    tree = {}
    for ref, s in found:
        at, parts = tree, ref.split('.')
        for part in parts[:-1]:
            at = at.setdefault(part, {})
            assert isinstance(at, dict), ref
        assert parts[-1] not in at, ref
        at[parts[-1]] = s

    def down(at, depth):
        out = ''
        for n, x in at.items():
            if isinstance(x, dict):
                out += f'<div type="textpart" subtype="{"book" if depth == 0 else "chapter"}" n="{n}">\n{down(x, depth + 1)}</div>\n'
            else:
                out += f'<div type="textpart" subtype="section" n="{n}">\n{prose(x)}</div>\n'
        return out
    return down(tree, 0)


def convert(work, folder, words):
    root = ET.parse(glob.glob(f"{folder}/{work['tcp']}/{work['tcp']}.xml")[0]).getroot()
    w = Work(work, root, words)
    found = w.passages()
    for old, new in work.get('replace', []):
        done = 0
        for i, (ref, s) in enumerate(found):
            s, n = re.subn(old, new, s)
            found[i], done = (ref, s), done + n
        assert done, (work['id'], old)
    return header(work) + write(found) + '</div>\n</body></text>\n</TEI>\n', found, w.unknown


def main():
    source, out, only = sys.argv[1], sys.argv[2], sys.argv[3:]
    works = json.load(open(f'{HERE}/early_english_works.json', encoding='utf8'))['works']
    texts = [re.sub(r'<g ref="char:EOL(?:un)?hyphen"/>', '', open(f, encoding='utf8').read()) for f in sorted(glob.glob(f'{source}/*/*.xml'))]
    words = Words([re.sub(rf'\w*<g ref="char:cmb[^>]*>[^<]*</g>\w*|<[^>]*>', ' ', s) for s in texts])
    for work in works:
        if only and not any(o in work['id'] for o in only):
            continue
        tei, found, unknown = convert(work, source, words)
        path = f"{out}/{work['file']}"
        os.makedirs(os.path.dirname(path), exist_ok=True)
        open(path, 'w', encoding='utf8').write(tei)
        print(work['id'], len(found), 'passages', dict(unknown) or '')


if __name__ == '__main__':
    main()
