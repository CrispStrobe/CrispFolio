"""Works of the scanned volumes as TEI: books, chapters with their headings, sections.

    SCANS=FOLDER python3 tool/fraktur_scans/tei.py OUT [part of an id …]

tool/german_scans_works.json says where a work stands and how it is numbered:

    volume    the volume in the Internet Archive; `volumes` tells its printed title and the translator
    books     n, pages (images, not printed numbers), chapters (how many), from (the first), preface, cap (`Cap. IV.` as a line of its own)
    mark      what follows the number of a section: `.` or `)`
    run       the sections are counted through the whole work
    starts    of sermons: number, first page, heading; `end` the last page; `cuts` where one of them holds two; [number, page, heading, top] where one begins within a page; then [page, top] of its end where the next is left out; [page, top] in place of the first top is where its text begins
    opening   of a speech: how the text below the title begins, where it is in the same type
    before    `volume`, `starts` and `end` of an earlier volume, where the sermons run through two
    letters   by volume: number, title, first page and top of the text, last page and its end, how many sections; each section has a heading. With `cap` they are named, `1. Cap.`; a book of such pieces has them too
    summed    what a letter says stands in spaced type below its title and becomes part of it
    speakers  the letters before the speeches of a dialogue, `AB`; every speech is a paragraph
    rites     of `letters`: an order of service; every rubric, answer and prayer is a paragraph, and the numbered headings begin sections
    verses    the text of a chapter may begin with a verse in spaced type like the heading above it
    summary   the same as `summaries` for a book that has neither chapters nor speeches; [page, top] says where the text begins
    until     [page, top] where the text ends, if it ends within a page
    twice     of a volume: images of pages that were photographed again, from … to; they are left out
    shift     added to the numbers of the chapters, for one that the print counts otherwise
    summaries a summary stands between the heading and the text and is left out
    margin    the numbers of the sections stand in the margin; in by_hand/lines.json they are written into the lines, `⟦3⟧`
    psalms    a commentary on the psalms: chapters are psalms and sections verses
    translator  if the work has another than its volume
    lines     every fifth line of the original is numbered in the text, `(5)`; these numbers are left out
    spelled   the chapters are counted in words, before this noun: `Vierte Frage`
"""

import difflib
import json
import os
import re
import statistics as st
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from html import escape as _escape
from chap import TOKEN, chapters, pick, readings
from hocr import page, place  # noqa: E402
from scan import CITE, norm, split, rites, stream, trim

ABBREVIATED = 'dergl vergl Vergl griech latein lat hebr resp bezw ausgew Matth Marc Mark Luc Luk Ephes Koloss Philipp Thess Hebr Offenb Apostelg Chron Exod Deut Levit Jerem Ezech Zach Sprüchw Pred Hohel Weish Eccl Homil Katech Kapit Epist Ausg Iphig scil'.split()
LIST = os.path.join(HERE, '..', 'german_scans_works.json')


def heading(t):
    """Without the words `Frage` and `Antwort`, which stand in every heading of a catechism."""
    t = re.sub(r'^\W*F\w{0,2}rage\. ', '', re.sub(r'(?:^|(?<=[.?!“]))\s*A\w{0,2}ntwort\.$', '', clean(t)))
    t = re.sub(r'\bMartyr er', 'Martyrer', t)
    return t if re.search('[a-zß-ÿ]{2}', t) else ''


def escape(t):
    return _escape(t, False)


def listed():
    with open(LIST, encoding='utf8') as f:
        return json.load(f)


def source(w, volumes):
    """(printed volumes, translator)"""
    V = [volumes[v] for v in used(w)]
    return '; '.join(v['title'] for v in V), w.get('translator') or V[0]['translator']


def used(w):
    if 'letters' in w:
        return list(w['letters'])
    if 'letters' in w.get('books', [{}])[0]:
        return list(dict.fromkeys(v for b in w['books'] for v in b['letters']))
    return list(dict.fromkeys([b.get('volume', w.get('volume')) for b in w.get('books', [*w.get('before', []), {}])]))


def header(w, volumes):
    book, translator = source(w, volumes)
    scans = ''.join(f'<ref target="https://archive.org/details/{v}">{v}</ref>' for v in used(w))
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0">
<teiHeader><fileDesc>
<titleStmt><title>{escape(w['title'])}</title><author>{escape(w['author'])}</author><editor role="translator">{escape(translator)}</editor></titleStmt>
<publicationStmt><availability><licence target="https://creativecommons.org/publicdomain/mark/1.0/">Public domain</licence></availability></publicationStmt>
<sourceDesc><bibl>{escape(book)}</bibl><bibl>Page images: Internet Archive, {scans}</bibl></sourceDesc>
</fileDesc>
<encodingDesc><p>Read by machine from the page images, with Tesseract and the model frak2021 of Mannheim University Library, and not proofread. Misread words were put right where the right word was plain. Made by tool/fraktur_scans of CrispFolio. Introductions and notes are left out. 38b, 38c are the parts of a long passage 38.{' The headings of the sermons are shortened.' if 'starts' in w else ''}</p></encodingDesc>
</teiHeader>
<text xml:lang="deu"><body>
<div type="translation" xml:lang="deu">
'''


FOOT = '</div>\n</body></text>\n</TEI>\n'


def fits(said, want):
    """Whether these digits can be a misreading of the number, with one too many or without the first."""
    said, want = said.translate(str.maketrans('Il', '11', ' ')), str(want)
    if said[1:] == 'Z':
        return len(want) == 1
    said = re.sub(r'\D', '', said)
    within = len(said) <= len(want) + 2 and re.search('.*'.join(want), said)
    return said.endswith(want) or len(want) == 2 and said == want[1] or bool(within)


def sections(paras, mark, last=None, skips=False):
    """[(number, [texts])] of paragraphs that begin with a number and `mark`; what stands before the first has the number None. `skips`: many numbers are left out."""
    Q = []
    for t in paras:
        m = re.match(r"\W{0,3}(\w{1,4})(?: ?\w)?\s?\W?" + re.escape(mark), t)
        if m:
            Q.append((0, 'p', t))
            continue
        m = re.match(r"\W{0,2}([\dIlJ]{1,3})\W? +(?=[A-ZÄÖÜ„])", t)
        if m and not re.match(r'\W?I[mn]?\b', t):
            Q.append((0, 'p', m[1] + ') ' + t[m.end() :]))
            continue
        m = re.match(r"(?:\W{1,3}|[öü&]) *(?=[A-ZÄÖÜ])", t)
        Q.append((0, 'any', t[m.end() :]) if m and not re.match(r'[„(\[—–]', t) else (0, 'x', t))
    top = last or min(400, max([1] + [n for _, k, t in Q if k == 'p' for m in [TOKEN.match(t)] if m for n, s in readings(m[1]).items() if s >= 2]))
    best = pick(Q, top, wild=False)
    # a wrong greatest number draws the others up: 12, 71, 72, 73 for 12, 11, 12, 13
    if not last and not skips and any(y[1] - x[1] > 9 for x, y in zip(best, best[1:])):
        best = pick(Q, top, wild=False, tail=0)
    at = {i: (n, r) for i, n, r in best}
    out = []
    for i, t in enumerate(paras):
        if i in at:
            out.append((at[i][0], [(i, at[i][1])]))
        elif out:
            out[-1][1].append((i, t))
        else:
            out.append((None, [(i, t)]))
    if len(out) > 1 and out[0][0] is None and out[1][0] == 2:
        out[0] = (1, out[0][1])
    # numbers that stand within a paragraph
    res = []
    prev = 0
    for k, (n, T) in enumerate(out):
        res.append((n, list(T)))
        if n:
            prev = n
        nxt = next((m for m, _ in out[k + 1 :] if m), (last or 0) + 1)
        for want in range(prev + 1, nxt):
            for j, (i, t) in enumerate(res[-1][1]):
                m = re.search(rf'(?<=[.!?“”’)—\]]) (?:⟦{want}⟧|\W?{want}\s?\W?(?:{re.escape(mark)})?) ?(?=[„(\[]?[A-ZÄÖÜ])', t)
                if m:
                    rest = res[-1][1][j + 1 :]
                    res[-1] = (res[-1][0], res[-1][1][:j] + [(i, t[: m.start()])])
                    res.append((want, [(i, t[m.end() :])] + rest))
                    break
            else:
                # the only one that is missing may be misread: `I4.`, `442.`, `6 4.`, `1.` for 41
                for j, (i, t) in enumerate(res[-1][1] if nxt - (res[-1][0] or prev) == 2 else []):
                    m = next(
                        (
                            m
                            for m in re.finditer(
                                r'(?:^|(?<=[.!?“”’)—\]W]) )\W?((?:\d ){0,2}[\dIl]{1,4}|\d[„»]{1,2}\d{1,2}|\dZ)\. ?(?=[„(\[]?[A-ZÄÖÜ])', t
                            )
                            if fits(m[1], want)
                        ),
                        None,
                    )
                    # `A.` for 4 and `S.` for 8 at the beginning of a paragraph
                    m = m or j and re.match({4: r'A\. ?(?=[„(\[]?[A-ZÄÖÜ])', 8: r'S\. ?(?=[„(\[]?[A-ZÄÖÜ])'}.get(want, r'(?!)'), t)
                    if m and (j or m.start()):
                        rest = res[-1][1][j + 1 :]
                        res[-1] = (res[-1][0], res[-1][1][:j] + ([(i, t[: m.start()])] if m.start() else []))
                        res.append((want, [(i, t[m.end() :])] + rest))
                        break
    return [(n, [(i, re.sub(r' ?⟦\d+⟧', '', t)) for i, t in T]) for n, T in res]


UNITS = 'ein zwei drei vier fünf sechs sieben acht neun zehn elf zwölf dreizehn vierzehn fünfzehn sechzehn siebzehn achtzehn neunzehn'.split()
TENS = dict(zip(range(20, 100, 10), 'zwanzig dreißig vierzig fünfzig sechzig siebzig achtzig neunzig'.split()))


def ordinal(n):
    """7 -> siebente, 21 -> einundzwanzigste"""
    if n < 20:
        return {1: 'erste', 3: 'dritte', 7: 'siebente', 8: 'achte'}.get(n, UNITS[n - 1] + 'te')
    return (UNITS[n % 10 - 1] + 'und' if n % 10 else '') + TENS[n - n % 10] + 'ste'


def spelled(t, last, noun):
    """`Vierte Srage. Von der Furcht` -> `4. Von der Furcht`; the number and the noun may be misread."""
    m = re.search(rf'(?:^|(?<= ))([A-ZÄÖÜ]\w+(?: \w{{2,9}})?) \W?(?:\w?{noun[1:]})\W* ?', t)
    if not m:
        return t
    said = m[1].lower().replace(' ', '')
    r, n = max((difflib.SequenceMatcher(None, said, ordinal(n)).ratio(), n) for n in range(1, last + 1))
    return f'{n}. {t[m.end() :]}' if r > 0.75 else t


def between(heads, last):
    """From the running heads, {page: number of the psalm}, the least and the greatest number that a page may have. The longest rising row of them is taken as right."""
    pages = sorted(heads)
    best = {}
    for i, p in enumerate(pages):
        n, q = max(((best[q][0], q) for q in pages[:i] if 0 <= heads[p] - heads[q] <= 2 * (p - q)), default=(0, None))
        best[p] = (n + 1, q)
    p = max(pages, key=lambda p: best[p][0], default=None)
    row = {}
    while p:
        row[p], p = heads[p], best[p][1]
    return lambda page: (max([n for p, n in row.items() if p < page], default=1), min([n for p, n in row.items() if p > page], default=last))


def psalms(P):
    """A commentary on the psalms: `XV.` or its misreading above `V. 1.` is the number of a psalm, `V. 2.` that of a verse, whose words stand in large type."""
    one = r'[vVYBbD]?\.? ?[1Il]\. ?(?=\w)'
    parts = []
    for p, k, t in P:
        # a number that was joined with the words before it
        m = re.search(r'(?<=[.“!?)]) (?=[IVXLC]{2,9}\.\W*(?:[vVYBbD]\. ?1\.|$))', t)
        parts += [(p, 'p', t[: m.start()]), (p, 'head', t[m.end() :])] if m else [(p, k, t)]
    out = []
    # verses since the last number of a psalm: the greatest, and how often the first came
    top = ones = 0
    for p, k, t in parts:
        t = re.sub(r'\b[IJ]n ?h ?alt\b', 'Inhalt', t)
        verse = re.match(r'\W{0,3}(?:[VvBbDY]|BV)\W{0,3}([\dIl]{1,3})\s?[.,] ?(?=\W?\w)', t)
        roman = (
            re.match(r'\W?(?:\d\d? )?(?!V\W{1,3}[1Il]\b)([IVXLC(]{1,9}\d?)[.,]*[ ö‚·]*(?:%s|(?:\(.*)?$)' % one, t)
            if k == 'head' or len(t) < 12
            else None
        )
        # the words above a psalm, `V. 1. Zum Ende, ein Psalm Davids. Inhalt.`, are not in quotation marks
        above = (
            re.match(
                r'\W?((?:(?!V\W{1,3}[1Il]\b)[IVXLCW(]{1,9}\b)?)[., ]*(?:%s)?(?!.{0,25}„)(?=.*(?:Psalm|Zum Ende|Allelu|[IJ]n ?h\b|[IJ]n ?hal|Lied|Lobges))'
                % one,
                t,
            )
            if k == 'head'
            else None
        )
        if above and len(t) > 12 and not (roman and not verse and not t[roman.end() :].strip()):
            if not out or out[-1][1] != 'head':
                out.append((p, 'head', f'{above[1]}. Psalm'))
            out.append((p, 'p', '1. ' + t[above.end() :]))
            top = ones = 1
        elif roman and not verse:
            out.append((p, 'head', f'{roman[1]}. Psalm'))
            top = ones = 0
            if t[roman.end() :].strip():
                out.append((p, 'p', '1. ' + t[roman.end() :]))
                ones = 1
        elif verse:
            n = int(verse[1].translate(str.maketrans('Il', '11')))
            # the number of the psalm is missing
            if n == 1 and (top > 1 or ones > 1) or n < 4 and top > n + 3:
                out.append((p, 'head', '. Psalm'))
                top = ones = 0
            top, ones = max(top, n), ones + (n == 1)
            out.append((p, 'p', f'{n}. {t[verse.end() :]}'))
        elif out and out[-1][1] == 'p' and (re.match('[a-zäöüß]', t) or re.search(r'[A-Za-zäöüß,-]$', out[-1][2])):
            q = out[-1][2]
            out[-1] = (out[-1][0], 'p', q[:-1] + t if re.search(r'\w-$', q) and re.match('[a-zäöüß]', t) else q + ' ' + t)
        else:
            out.append((p, 'p', t))
    return out


def parted(C):
    """Chapters whose headings hold a verse with which the text begins, `Von der Welt. „Im Anfange schuf Gott …“`, or lack their last words."""
    for c in C:
        h, T = c[2], c[3]
        m = re.search(r'(?<=[.!?])“? (?=„|Und Gott sprach)', h)
        # the first line of the text, read with the heading
        if not m and T and (re.match('[a-zäöü]', T[0][1]) or len(T[0][1]) > 100):
            m = re.search(
                (
                    r'(?<=[a-zäöüß][.!?-]) (?=[^a-z].*[^.!?“]$)'
                    if re.match('[a-zäöü]', T[0][1])
                    else r'(?<=[a-zäöüß][.!?]) (?=[A-ZÄÖÜ](?:\S* ){4,}\S*[^.!?“]$)'
                ),
                h,
            )
        if m:
            c[2], c[3] = h[: m.end()].strip(), [('p', h[m.end() :])] + T
        elif T and h and not re.search(r'[.!?]\W{0,4}$', h):
            m = re.match(r'((?:\S+ ){0,6}?\S+[.?!])(?: \W?ö(?= |$))?(?: |$)', T[0][1])
            if m:
                c[2] = h[:-1] + m[1] if h.endswith('-') else f'{h} {m[1]}'
                c[3] = [('p', T[0][1][m.end() :])] + T[1:]
    return C


def hidden(C, last):
    """Chapters whose number stands within a paragraph, `zu verdammen. 31. Ferner dürfte man`, are taken out of the chapter before."""
    out = []
    for i, c in enumerate(C):
        out.append(c)
        if not isinstance(c[0], int):
            continue
        end = C[i + 1][0] if i + 1 < len(C) else last + 1
        for want in range(c[0] + 1, end if isinstance(end, int) else 0):
            n, pg, h, T = out[-1]
            for j, (k, t) in enumerate(T):
                m = k == 'p' and re.search(rf'(?<=[.!?“):]) {want}\. ?(?=[„(\[]?[A-ZÄÖÜ])', t)
                if m:
                    out[-1] = [n, pg, h, T[:j] + [(k, t[: m.start()])]]
                    out.append([want, pg, '', [(k, t[m.end() :])] + T[j + 1 :]])
                    break
    return out


def book(v, b, mark, run):
    """{chapter: (page, heading, [(section, [texts])])} of a book given as {pages, chapters, start}"""
    a, z = b['pages']
    part = {}
    if b.get('summary'):
        a, start = after_summary(v, a) if b['summary'] is True else b['summary']
        part[a] = (start, 9**9)
    if b.get('until'):
        z, end = b['until']
        part[z] = (part.get(z, (0,))[0], end)
    P, H = stream(v, a, z, mark == ')', begin=part, plain=b.get('plain', False))
    limits = None
    first = b.get('from', 1)
    out = []
    if b.get('spelled'):
        P = [(p, k, re.sub(r'\s*Antwort\.$', '', spelled(t, b['chapters'], b['spelled'])) if k == 'head' else t) for p, k, t in P if t != 'Antwort.']
    # `Cap. IV.` as a line of its own
    if b.get('cap'):
        Q = []
        for p, k, t in P:
            parts = re.split(r'(?:^|(?<= ))(Ca[pv]\. ?[IVXLC]{1,7}\.?)(?= [A-ZÄÖÜ„]|$)', t)
            Q += [(p, k if j % 2 == 0 and len(parts) == 1 else 'p', x.strip()) for j, x in enumerate(parts) if x.strip()]
        P = Q
    if b.get('cap'):
        P = [
            (
                (p, 'head', f"{re.sub(r'[^A-Za-z0-9]','',m[1]) or 'x'}. Kap")
                if (m := re.match(r'\W?[CE]a[pv]\W{0,3}(\S{1,8})\W*$', t))
                else (p, 'p' if k == 'head' else k, t)
            )
            for p, k, t in P
        ]
    if b.get('psalms'):
        P = psalms(P)
        limits = between({a + i: int(m[1]) for i, h in enumerate(H) if h and (m := re.search(r'des (\d+)\W* ?P', norm(h)))}, b['chapters'])
        # a number that cannot be right may be any
        P = [
            (p, k, '. Psalm') if k == 'head' and not any(limits(p)[0] <= n <= limits(p)[1] for n in readings(t.split('.')[0])) else (p, k, t)
            for p, k, t in P
        ]
    if b.get('chapters'):
        C = chapters(P, b['chapters'], first, mark, limits)
        if not mark:
            C = hidden(C, b['chapters'])
    else:
        # Only what stands above the first paragraph is a title. Below it, a line in spaced type begins a section, or it is the address of a letter.
        i = next((i for i, (_, k, _) in enumerate(P) if k == 'p'), 0)
        C = [[b.get('part'), a, b.get('heading', ''), [('p', t) for _, _, t in P[i:]]]]
    if b.get('verses'):
        C = parted(C)
    if b.get('preface'):
        at = C and C[0][2][:25] or C and C[0][3] and C[0][3][0][1][:25]
        i = next((i for i, x in enumerate(P) if at and x[0] == C[0][1] and at in x[2]), 0)
        # the greeting of a letter may be in spaced type
        pre = [('p', t) for _, k, t in P[:i] if k == 'p' or b['preface'] == 'all']
        if pre:
            C.insert(0, ['pr', a, 'Vorwort', pre])
    for c in C:
        if c[0] and c[0] != 'pr':
            c[0] += b.get('shift', 0)
            # chapters that newer editions number otherwise: {printed: usual}; two of them may be one
            c[0] = b.get('numbers', {}).get(str(c[0]), c[0])
    if mark and run:  # numbers that go on through the chapters
        L = [(i, t) for i, c in enumerate(C) for _, t in c[3]]
        S = sections([t for _, t in L], mark)
        got = {}
        for n, T in S:
            for j, t in T:
                got.setdefault(L[j][0], []).append((n, t))
        for i, c in enumerate(C):
            s = []
            for n, t in got.get(i, []):
                if s and s[-1][0] == n:
                    s[-1][1].append(t)
                else:
                    s.append((n, [t]))
            out.append((c[0], c[1], c[2], s))
    else:
        for c in C:
            out.append(
                (
                    c[0],
                    c[1],
                    c[2],
                    (
                        [(n, [t for _, t in T]) for n, T in sections([t for _, t in c[3]], mark, skips=bool(b.get('psalms')))]
                        if mark
                        else [(None, [t for _, t in c[3]])]
                    ),
                )
            )
    return out


def after_summary(v, a, top=0):
    """Where a letter begins whose title stands above a summary: (page, top). The summary ends at the first wide gap, or with its page."""
    for n in (a, next((n for n in range(a + 1, a + 40) if os.path.exists(place(v, n)) and page(place(v, n))[1]), a + 1)):
        size, L = page(place(v, n))
        L = trim(L, size)
        L = split(L, size)[1] if n > a else [l for l in L if l['top'] >= top]
        # the title and `Inhalt` are in large type
        i = 0
        if n == a:
            said = [j for j, l in enumerate(L[:12]) if re.match(r'\W*[IJ] ?.{0,3}(?:h ?a|b ?a)l? ?t?\b.{0,4}$', l['t'])]
            i = 1 + max(said or [j for j, l in enumerate(L[:9]) if l['w'] > (32 if len(l['t']) > 40 else 30.8)], default=-1)
        for k in range(i + 1, len(L)):
            x, y = L[k - 1 : k + 1]
            # on the second page only if what stands above is in the smaller type of the summary
            if y['top'] - x['top'] > 112 and (
                y['top'] < 0.88 * size[1] if n == a else st.mean(l['w'] for l in L[:k]) < 0.96 * st.mean(l['w'] for l in L[k:])
            ):
                return n, y['top']
    return n, L[0]['top']


def speeches(v, w):
    """Speeches that begin on a page of their own below a printed title; their numbers are given in `starts`: [[number, page, title]]."""
    out = []
    B = w['starts']
    for (n, a, title, *top), nx in zip(B, B[1:] + [[0, w['end'] + 1, '']]):
        # where it ends, if what follows is left out
        if top and isinstance(top[-1], list):
            nx = [0, top[-1][0], '', top.pop()[1]]
        part = {}
        if top and isinstance(top[0], list):
            a, start = top[0]
            part[a] = (start, 9**9)
        elif w.get('summaries'):
            a, start = after_summary(v, a, *top)
            part[a] = (start, 9**9)
        elif top:  # its title and its text begin within a page
            part[a] = (top[1], 9**9)
        if nx[3:]:  # the next one begins on the same page
            part[nx[1]] = (part.get(nx[1], (0,))[0], nx[3])
        P, _ = stream(v, a, nx[1] if nx[3:] else nx[1] - 1, begin=part, near=6 if w.get('summaries') else 0)
        T = []
        begun = False
        for pg, k, t in P:
            if not begun and pg == a and w.get('opening') and (m := re.search(w['opening'], t)):
                t, k, begun = t[m.start() :], 'p', True
            # the title: large type of the first page
            if not begun and not part and (k != 'p' or pg == a and len(t) < 130 and not re.match(r'\W?[1I]{1,2}\. |Geliebteste', t)) and pg == a:
                continue
            begun = True
            if k != 'title':
                T.append(t)
        for m, start in w.get('cuts', {}).get(str(n), []):  # two speeches printed as one
            i = next(i for i, t in enumerate(T) if start in t)
            at = T[i].index(start)
            out.append((n, a, title, [(None, T[:i] + [T[i][:at]])]))
            n, T = m, [T[i][at:]] + T[i + 1 :]
        if w.get('lines'):  # `(5)`: every fifth line of the original is numbered
            T = [re.sub(r' ?\(\d{1,2}[05]\)[.,]?(?= |$)|^\(\d?\d?[05]\)[.,]? ?| ?\(5\)(?= |$)', '', t) for t in T]
        if w.get('margin'):
            S = beside(T)
        elif w.get('mark'):
            S = [(m, [t for _, t in x]) for m, x in sections(T, w['mark'], skips=w.get('skips', False))]
        else:
            S = [(None, T)]
        out.append((n, a, title, S))
    # Chrysologus is printed by subject, with the numbers of the Latin edition
    return sorted(out, key=lambda x: x[0])


def beside(T):
    """[(number, [texts])] of a text whose sections are numbered in the margin, `⟦4⟧`; there `4. So wie er uns` is a verse that is explained."""
    S = [(None, [])]
    for t in T:
        a, *rest = re.split(r'(?:^\W{1,2}| ?)⟦(\d+)⟧ ?', t)
        if a.strip() or not rest:
            S[-1][1].append(a)
        for n, x in zip(rest[::2], rest[1::2]):
            S.append((int(n), [x]))
    if len(S) > 1 and S[1][0] > 1:
        S[0] = (1, S[0][1])
    return [x for x in S if x[1]]


def counted(P, last):
    """The chapters of a letter that are named, `1. Cap. Als ich`, `Cap. 1. Überschrift`, `2. Frage.`; or only counted, after such ones."""
    C = []
    cap, ask = r'[CEG] ?a ?[pv](?:itel)?\b\W{1,3}', r'[FSH][rv]age\b\W{1,3}'
    named = rf'(?:\w{{1,3}}[.,]? ?{cap}|{cap}\w{{1,3}}[.,] ?|\w{{0,3}}[.,]? ?{ask})'
    split = [
        (pg, k if i == 0 or len(x) > 150 else 'head', x)
        for pg, k, t in P
        for i, x in enumerate(re.split(rf'(?<=[.!?“)])(?: [ö„—])? „?(?={named}[A-ZÄÖÜ„(])', t))
    ]
    for i, (pg, k, t) in enumerate(split):
        t = re.sub(r'(?:^|(?<=[.!?“] ))\wntwort\W{0,3}$', '', t)
        m = re.match(rf'\W{{0,3}}(\w{{1,3}})[.,]? ?{cap}|\W{{0,3}}{cap}(\w{{1,3}})[.,] ?|\W{{0,3}}(\w{{0,3}})[.,]? ?{ask}', t)
        n = C[-1][0] + 1 if C else 1
        if not m:
            later = any(re.match(rf'\W{{0,2}}{n}[.,]? ?{cap}', x) for _, _, x in split[i:])
            m = not later and re.match(rf'\W{{0,2}}{n}\. ', t) or not C and re.match(r'\W{0,2}\. (?=[A-ZÄÖÜ])', t)
        if m and n <= last:
            said = next((x for x in m.groups() if x), '')
            if said.isdigit() and n < int(said) <= last and n not in readings(said):
                n = int(said)
            C.append([n, pg, t[m.end() :] if k == 'head' else '', [] if k == 'head' else [('p', t[m.end() :])]])
        elif C and t:
            C[-1][3].append((k, t))
    # the first words of a text may be read as a heading
    return [[n, pg, h, T] if T else [n, pg, '', [('p', h)]] for n, pg, h, T in parted(C)]


def letters(w):
    """Letters whose sections have headings of their own, `2. Von der Demuth.`; the introductions above them are left out."""
    out = []
    for (n, title, a, top, z, end, last), v in sorted(
        ((x, v) for v, L in w['letters'].items() for x in L), key=lambda x: (int(re.match(r'\d*', str(x[0][0]))[0] or 0), str(x[0][0]))
    ):
        if 'rites' in w:
            S = [(None, [])]
            for _, k, t in rites(v, a, z, {a: (top, end)} if a == z else {a: (top, 9**9), z: (0, end)}, last):
                if k == 'head':
                    S.append((len(S), [], re.sub(r'^\d+\. ', '', t)))
                else:
                    S[-1][1].append(t)
            if len(S) != last + 1:
                print('##', w['id'], title, len(S) - 1, 'sections of', last)
            out.append((n, a, title, [x for x in S if x[1]]))
            continue
        P, _ = stream(
            v, a, z, begin={a: (top, end)} if a == z else {a: (top, 9**9), z: (0, end)}, near=6 if w.get('cap') else 0, plain=n in w.get('plain', ())
        )
        # the title of the next letter, but not the names of those who signed
        while P[-1][1] != 'p' and not re.match('Ich .*[.]$', P[-1][2]):
            P.pop()
        # a note whose first mark is misread
        P = [x for x in P if (x[1] != 'title' or w.get('cap') and re.search('[FSH][rv]age', x[2])) and not re.match(r'[2-9]\) ', x[2])]
        S = []
        if last:
            C = counted(P, last) if w.get('cap') else parted(chapters(P, last, 1, '.'))
            i = P.index(next(x for x in P if C[0][2] and C[0][2][:20] in x[2] or C[0][3] and C[0][3][0][1][:20] in x[2]))
            S = [(None, [t for _, _, t in P[:i]])] + [(m, [t for _, t in T], re.sub(r'(?<=[a-zäöüß][.!?]) \d+$', '', h)) for m, _, h, T in C]
        elif w.get('cap'):
            S = numbered([t for _, _, t in P])
        # what it says, in spaced type below its title
        elif 'summed' in w and P[0][1] == 'head':
            title, P = f'{title}. {P[0][2]}', P[1:]
        out.append((n, a, title, [s for s in S if s[1]] or [(None, [t for _, _, t in P])]))
    return out


def numbered(T):
    """The sections of a letter that begin `1. Seit Langem`, `2. (1. Cap.) Ein Diakon darf nicht …`; the numbers may have headings."""
    S = [[None, []]]
    # the chapters of the old collection stand above the number, `Cap. II.`
    T = [t for t in (re.sub(r'(?:^|(?<=[^\W\d])(?=\W*C)|(?<=[.!?“]) (?:ö )?)\W{0,3}C ?a ?p\. ?[IVX]+\W{0,2}$', '', t) for t in T) if t.strip()]
    old = r'(?:\(?\W?(?:\w{1,3}\.? ?(?:u\. \w\. )?)?C ?a ?p\.?\W? ?(?:(?:\d{1,3}|[IVX]{1,4})\b\.? ?|\w{1,3}\. ?)?\)?\W{0,3} ?|\(\w{1,2}\.\) )?'
    start = rf'\. ?{old}(?=\W{{0,2}}(?:[A-ZÄÖÜ]|über)|[ .…]{{3}})'
    while T:
        t = T.pop(0)
        n = (S[-1][0] or 0) + 1
        m = re.match(rf'\W{{0,2}}(\w{{1,3}}){start}', t) or n > 2 and re.match(rf'({n})\. ?(?=[a-zäöü]{{2}})', t)
        k = 0
        if m and (m[1] == str(n) or n in readings(m[1]) and not (m[1].isdigit() or n > 3 and m[1] in ('I', 'II', 'III'))):
            k = n
        # the number before is lost
        elif m and m[1].isdigit() and n < int(m[1]) < n + 4 and not any(re.match(rf'\W{{0,2}}{n}{start}', x) for x in T[:20]):
            k = int(m[1])
        # the number is misread: it stands where only this one is missing
        elif m and n > 1 and (set(m[1]) & set(str(n)) or (m[1], n) == ('S', 8)):
            after = [x for x in T[:12] if re.match(rf'\W{{0,2}}{n + 1}{start}', x)]
            k = n if after and not any(re.match(rf'\W{{0,2}}{n}{start}', x) for x in T[: T.index(after[0])]) else 0
        if k:
            S.append([k, [re.sub('^über', 'Über', t[m.end() :])]])
            t = S[-1][1].pop()
        # the number within a paragraph
        m = re.search(rf'(?<=[.!?“)\]]) {S[-1][0] + 1}{start}', t) if len(S) > 1 else None
        if m:
            T.insert(0, t[m.start() + 1 :])
            t = t[: m.start()]
        S[-1][1].append(t)
    if len(S) < 3:
        return []
    # headings, if most of the sections have one
    short = lambda x: len(x[1]) > 1 and len(x[1][0]) < 260
    named = sum(map(short, S[1:])) * 2 > len(S) - 1
    return [(n, x[1:], x[0]) if n and named and short((n, x)) else (n, x) for n, x in S]


def clean(t):
    """Without what is left of the marks of notes and of stains."""
    if t == 'Kap':
        return ''
    out = ''
    deep = 0
    for i, c in enumerate(t):
        if c == '(':
            deep += 1
        if c == ')':
            if not deep:
                # `Einige?) von`
                if out[-1:] == '?' and re.match(r'\)+ ?[a-zäöü,;.]', t[i:]):
                    out = out[:-1]
                continue
            deep -= 1
        out += c
    # `[er spricht leise:] Denn` and the sign of the cross, `† Herrschaft`
    keep = '„(†[' if re.match(r'[^\]]*\[[^\[]*\]', out) else '„(†'
    t = re.sub(
        r'^[\W_]*(?=\w)',
        lambda m: re.sub('†(?!$)', '† ', ''.join(c for c in m[0] if c in keep) + ('' if '†' not in m[0] else ' ')).replace('  ', ' '),
        out,
    )
    t = re.sub(r'(?<=[.!?“])\s*[ö*·]$', '', t)
    # marks of notes that have lost their bracket, and stains
    t = re.sub(
        r'(?<=[a-zäöüß,“] )(?:\d|½\d?|\d{0,2}[²³]) (?=(?!und|oder|bis|selbst|mal)[a-zäöüß])',
        # `I. Mos. 1, 4 von der Scheidung`
        lambda m: m[0] if re.search(r'[A-Z][a-zäöü]{0,8}\. \d+, $', t[: m.start()]) else '',
        t,
    )
    t = re.sub(r'\s?[*＋◻˙%ᷣ]|(?<!\w)ů(?!\w)', '', t)
    t = re.sub(r'(Ewig\w{2,6}|Herrn)([.!,]?) \W?men\.$', r'\1\2 Amen.', t)
    return stops(re.sub(r'\s+', ' ', t).strip())


def unopened(t, deep=0):
    """The text without closing marks of speech that nothing has opened, `im nächsten Jahre“ stirbt`: they are marks of notes. `deep`: how many are open before; the number at the end is given too."""
    out = ''
    for i, c in enumerate(t):
        if c == '„':
            deep += 1
        elif c == '“' and deep:
            deep -= 1
        elif c == '“' and re.search(r'[a-zäöüß]$', out) and re.match(r' [a-zäöü]', t[i + 1 :]):
            continue
        out += c
    return out, deep


def stops(t):
    """Two stops side by side: the second is a closing mark of speech, `Brod werden.. Der`, or what is left of the mark of a note."""

    def two(m):
        before = t[: m.start()]
        a, b = m[0][0], m[0][1:]
        if a == '.' and re.search(r'(?<!\w)(?:\w{1,3}|[Uu]?sw|dgl|Mos|Kor|Joh|Röm|Matth|Luk|Mark|Kön|Sam|Hebr|Ephes|\d+)$', before):
            return a if b == '.' else m[0]
        said = '“' not in before[before.rfind('„') :] and len(before) - before.rfind('„') < 600 and '„' in before
        if a == '.' and b in ('.', '!', '?', '??') and said and not t[m.end() :].startswith('“'):
            return '.“'
        return ',' if m[0] == '.,' and not said else m[0] if m[0] == '.,' else a

    # a comma read as a stop, `Ich denke. daß`, and a stain, `und. der`
    def small(m):
        w = m[1]
        if w in ('und', 'daß', 'vom', 'zum', 'zur', 'des', 'eine', 'einer', 'eines', 'unter', 'durch'):
            return w
        return m[0] if w in ABBREVIATED or re.fullmatch('[IVXLC]+', w) else w + ','

    t = re.sub(
        r'\b([^\W\d_]{4,}|ist|hat|war|bin|ihn|ihm|ihr|uns|und|daß|vom|zum|zur|des|[DdWw]as|[DdWw]em|[DdWw]en|[Ii]ch|[WwMmDd]ir|[NnTt]un|[Ee]in|aus|ab|auf|vor|her|nur|man|[Ss]ie|[Dd]ie|[Dd]er|See|Tod|Weg|Tag)\.(?= [a-zäöü][a-zäöüß]+)',
        small,
        t,
    )
    t = re.sub(r'\(S (?=[^\W\d]{3,}\W)', '(= ', t)
    t = re.sub(r'(?<!\w)d(?:, h|\. b|, b)\. ', 'd. h. ', re.sub(r'(?<=[ (])3\. B\. ', 'z. B. ', t))
    return re.sub(r'(?<=\w)(?:\.(?:\?\?|[.!?,])(?!\.)|\?\?|,[,.]|[!?]\.(?!\.))(?=[ “]|$)', two, t)


def joined(T):
    """Paragraphs that a page or a stain has cut are put together; what holds no word is left out."""
    out = []
    for t in T:
        if not re.search(r'[A-Za-zÄÖÜäöüß]{2}', t) or re.match(r'\d+ ?(?:vgl|siehe)\b.{0,40}$', t):
            continue
        # the number of a psalm, `LXXIII.`, or a place of Scripture that stood alone below the text
        if re.fullmatch(r'[^a-zäöüß]{1,14}|XXX.{1,8}', t) or len(t) < 18 and CITE.match(t):
            continue
        # `Kap. II.` of the book that is explained begins the paragraph after it
        if out and re.fullmatch(r'Kap\. [IVXL]+\.', out[-1]):
            out[-1] += ' ' + t
            continue
        if out and (re.match('[a-zäöüß]', t) or re.search(r'[A-Za-zäöüß,¬-]$', out[-1])):
            p = out[-1]
            out[-1] = p[:-1] + t if re.search(r'\w[¬-]$', p) and re.match('[a-zäöüß]', t) else p + ' ' + t
        else:
            out.append(t)
    return out


def build(w):
    if 'letters' in w:
        return [(None, letters(w))]
    if 'starts' in w:
        # the speeches of earlier volumes have lists of their own
        return [(None, [c for x in [*w.get('before', []), w] for c in speeches(x['volume'], {**w, **x})])]
    if 'letters' in w['books'][0]:
        return [(b['n'], letters({**w, **b})) for b in w['books']]
    if 'starts' in w['books'][0]:
        return [(b['n'], speeches(w['volume'], {**w, **b})) for b in w['books']]
    books = [(b.get('n'), book(b.get('volume', w.get('volume')), b, w.get('mark'), w.get('run'))) for b in w['books']]
    return books


LETTERS = [''] + [x + y for x in ['', 'z', 'zz'] for y in 'bcdefghijklmnopqrstuvwxy']


def shorter(T):
    """Paragraphs of over 700 words, divided at the end of a sentence."""
    for t in T:
        if len(t.split()) <= 700:
            yield t
            continue
        part, size = [], 0
        for x in re.split(r'(?<=[a-zäöüß“][.?!;:]) (?=[„(]?[A-ZÄÖÜ])', t):
            if size >= 400:
                yield ' '.join(part)
                part, size = [], 0
            part.append(x)
            size += len(x.split())
        yield ' '.join(part)


def spoken(T, who):
    """In a dialogue every speech is a paragraph of its own; `who` are the letters of the speakers, `A. … B. …`."""
    out, now = [], ''
    for t in T:
        at = 0
        for m in re.finditer(rf'(?:^|(?<= )(?<!z\. ))([{who}])\. (?=[„(\[.…]*[A-ZÄÖÜ])', t):
            # only the other one can take the word
            if m.start() and m[1] == now:
                continue
            now = m[1]
            if m.start():
                out.append(t[at : m.start()].strip())
                at = m.start()
        out.append(t[at:])
    return out


def divided(T):
    """Passages of more than 600 words are divided at their paragraphs."""
    out, size = [[]], 0
    for t in T:
        n = len(t.split())
        if size > 60 and size + n > 600:
            out.append([])
            size = 0
        out[-1].append(t)
        size += n
    return out


def tei(w, books):
    s = ''
    many = any(n for n, _ in books)
    # a book that runs through two volumes stands in the list twice
    whole = {}
    for n, B in books:
        whole.setdefault(n, []).extend(B)
    for n, B in whole.items():
        if many:
            s += f'<div type="textpart" subtype="book" n="{n}">\n'
        used = {}
        for c, pg, h, S in B:
            before = used.get(c, 0)
            deep = 0
            if c is not None:
                s += f'<div type="textpart" subtype="chapter" n="{c}{LETTERS[before]}">\n' + (
                    f'<head>{escape(heading(h))}</head>\n' if heading(h) else ''
                )
            for k, T, *title in S:
                T = [t for t in map(clean, shorter(joined(T))) if t]
                if 'speakers' in w:
                    T = spoken(T, w['speakers'])
                for i, t in enumerate(T):
                    T[i], deep = unopened(t, deep)
                parts = [T]
                if k or c is not None and len(S) == 1:
                    parts = divided(T)
                    # a speech without numbers, by its paragraphs
                    if not k and ('starts' in w or 'letters' in w or many and {'starts', 'letters'} & set(w['books'][0])) and len(parts) > 1:
                        k, parts = 'p', [[t] for t in T]
                for i, part in enumerate(parts):
                    p = ''.join(f'<p>{escape(t)}</p>\n' for t in part)
                    if p and not i and title and heading(title[0]):
                        p = f'<head>{escape(heading(title[0]))}</head>\n{p}'
                    if p and k:
                        p = f'<div type="textpart" subtype="section" n="{f"p{i + 1}" if k == "p" else f"{k}{LETTERS[i]}"}">\n{p}</div>\n'
                    elif p and i:
                        p = f'</div>\n<div type="textpart" subtype="chapter" n="{c}{LETTERS[before + i]}">\n{p}'
                    s += p
                used[c] = used.get(c, 0) + len(parts)
            if c is not None:
                s += '</div>\n'
        if many:
            s += '</div>\n'
    return s


def report(w, B):
    """What is missing: chapters, and steps in the numbers of the sections."""
    for (_, C), b in zip(B, w.get('books', [{}])):
        have = [c[0] for c in C]
        miss = [i for i in range(b.get('from', 1), b.get('chapters', 0) + 1) if b.get('numbers', {}).get(str(i), i) not in have]
        gaps = []
        last = 0
        for c in C:
            if not w.get('run'):
                last = 0
            for k, *_ in c[3]:
                if w.get('mark') and k:
                    if k > last + 1:
                        gaps.append(f'{c[0]}:{last}>{k}')
                    last = k
        print('  book', b.get('n'), 'chapters', len(C), 'missing', miss, 'gaps', gaps[:40])


def main():
    out = sys.argv[1]
    d = listed()
    for w in d['works']:
        if len(sys.argv) > 2 and not any(x in w['id'] for x in sys.argv[2:]):
            continue
        B = build(w)
        t = header(w, d['volumes']) + tei(w, B) + FOOT
        f = os.path.join(out, w['file'])
        os.makedirs(os.path.dirname(f), exist_ok=True)
        with open(f, 'w', encoding='utf8') as o:
            o.write(t)
        print('##', w['id'], len(re.sub('<[^>]+>', ' ', t).split()), 'words')
        report(w, B)


if __name__ == '__main__':
    main()
