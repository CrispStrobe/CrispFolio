"""Works of the scanned volumes as TEI: books, chapters with their headings, sections.

    SCANS=FOLDER python3 tool/fraktur_scans/tei.py OUT [part of an id …]

tool/german_scans_works.json says where a work stands and how it is numbered:

    volume    the volume in the Internet Archive; `volumes` tells its printed title and the translator
    books     n, pages (images, not printed numbers), chapters (how many), from (the first), preface, cap (`Cap. IV.` as a line of its own)
    mark      what follows the number of a section: `.` or `)`
    run       the sections are counted through the whole work
    starts    of sermons: number, first page, heading; `end` the last page; `cuts` where one of them holds two; [number, page, heading, top] where one begins within a page
    summaries a summary stands between the heading and the text and is left out
    psalms    a commentary on the psalms: chapters are psalms and sections verses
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
from scan import norm, split, stream, trim

LIST = os.path.join(HERE, '..', 'german_scans_works.json')


def heading(t):
    """Without the words `Frage` and `Antwort`, which stand in every heading of a catechism."""
    t = re.sub(r'^\W*F\w{0,2}rage\. ', '', re.sub(r'\s*\bA\w{0,2}ntwort\.$', '', clean(t)))
    return t if re.search('[a-zäöü]{2}', t) else ''


def escape(t):
    return _escape(t, False)


def listed():
    with open(LIST, encoding='utf8') as f:
        return json.load(f)


def source(w, volumes):
    """(printed volumes, translator)"""
    V = [volumes[v] for v in used(w)]
    return '; '.join(v['title'] for v in V), V[0]['translator']


def used(w):
    return list(dict.fromkeys([b.get('volume', w.get('volume')) for b in w.get('books', [{}])]))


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
<encodingDesc><p>Read by machine from the page images, with Tesseract and the model frak2021 of Mannheim University Library, and not proofread. Misread words were put right where the right word was plain. Made by tool/fraktur_scans of CrispFolio. Introductions and notes are left out.{' The headings of the sermons are shortened.' if 'starts' in w else ''}</p></encodingDesc>
</teiHeader>
<text xml:lang="deu"><body>
<div type="translation" xml:lang="deu">
'''


FOOT = '</div>\n</body></text>\n</TEI>\n'


def sections(paras, mark, last=None):
    """[(number, [texts])] of paragraphs that begin with a number and `mark`; what stands before the first has the number None."""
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
    at = {i: (n, r) for i, n, r in pick(Q, top, wild=False)}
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


def book(v, b, mark, run):
    """{chapter: (page, heading, [(section, [texts])])} of a book given as {pages, chapters, start}"""
    a, z = b['pages']
    P, H = stream(v, a, z, mark == ')')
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
    else:
        C = [[None, a, '', [(k, t) for _, k, t in P if k == 'p']]]
    if b.get('preface'):
        i = next((i for i, x in enumerate(P) if C and x[0] == C[0][1] and C[0][2] and C[0][2][:25] in x[2]), 0)
        pre = [(k, t) for _, k, t in P[:i] if k == 'p']
        if pre:
            C.insert(0, ['pr', a, 'Vorwort', pre])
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
                    [(n, [t for _, t in T]) for n, T in sections([t for _, t in c[3]], mark)] if mark else [(None, [t for _, t in c[3]])],
                )
            )
    return out


def after_summary(v, a, top=0):
    """Where a letter begins whose title stands above a summary: (page, top). The summary ends at the first wide gap, or with its page."""
    for n in (a, a + 1):
        size, L = page(place(v, n))
        L = trim(L, size)
        L = split(L, size)[1] if n > a else [l for l in L if l['top'] >= top]
        # the title and `Inhalt` are in large type
        i = (
            max(
                [j for j, l in enumerate(L[:9]) if l['w'] > (32 if len(l['t']) > 40 else 30.8) or re.match(r'\W*[IJ].{0,3}h ?alt', l['t'])],
                default=-1,
            )
            + 1
            if n == a
            else 0
        )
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
        part = {}
        if w.get('summaries'):
            a, start = after_summary(v, a, *top)
            part[a] = (start, 9**9)
        if nx[3:]:  # the next one begins on the same page
            part[nx[1]] = (part.get(nx[1], (0,))[0], nx[3])
        P, _ = stream(v, a, nx[1] if nx[3:] else nx[1] - 1, begin=part)
        T = []
        begun = False
        for pg, k, t in P:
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
        out.append((n, a, title, [(m, [t for _, t in x]) for m, x in sections(T, w['mark'])] if w.get('mark') else [(None, T)]))
    return out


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
    t = re.sub(r'^[\W_]*(?=\w)', lambda m: ''.join(c for c in m[0] if c in '„('), out)
    t = re.sub(r'(?<=[.!?“])\s*[ö*·]$', '', t)
    # marks of notes that have lost their bracket, and stains
    t = re.sub(r'(?<=[a-zäöüß,“] )(?:\d|½\d?|\d{0,2}[²³]) (?=(?!und|oder|bis|selbst|mal)[a-zäöüß])', '', t)
    t = re.sub(r'\s?[*＋◻˙%ᷣ]', '', t)
    return re.sub(r'\s+', ' ', t).strip()


def joined(T):
    """Paragraphs that a page or a stain has cut are put together; what holds no word is left out."""
    out = []
    for t in T:
        if not re.search(r'[A-Za-zÄÖÜäöüß]{2}', t) or re.match(r'\d+ ?(?:vgl|siehe)\b.{0,40}$', t):
            continue
        if out and (re.match('[a-zäöüß]', t) or re.search(r'[A-Za-zäöüß,¬-]$', out[-1])):
            p = out[-1]
            out[-1] = p[:-1] + t if re.search(r'\w[¬-]$', p) and re.match('[a-zäöüß]', t) else p + ' ' + t
        else:
            out.append(t)
    return out


def build(w):
    if 'starts' in w:
        return [(None, speeches(w['volume'], w))]
    books = [(b.get('n'), book(b.get('volume', w.get('volume')), b, w.get('mark'), w.get('run'))) for b in w['books']]
    return books


def tei(w, books):
    s = ''
    many = len(books) > 1 or books[0][0]
    # a book that runs through two volumes stands in the list twice
    whole = {}
    for n, B in books:
        whole.setdefault(n, []).extend(B)
    for n, B in whole.items():
        if many:
            s += f'<div type="textpart" subtype="book" n="{n}">\n'
        for c, pg, h, S in B:
            if c is not None:
                s += f'<div type="textpart" subtype="chapter" n="{c}">\n' + (f'<head>{escape(heading(h))}</head>\n' if heading(h) else '')
            for k, T in S:
                p = ''.join(f'<p>{escape(clean(t))}</p>\n' for t in joined(T))
                if p:
                    s += f'<div type="textpart" subtype="section" n="{k}">\n{p}</div>\n' if k else p
            if c is not None:
                s += '</div>\n'
        if many:
            s += '</div>\n'
    return s


def report(w, B):
    """What is missing: chapters, and steps in the numbers of the sections."""
    for (_, C), b in zip(B, w.get('books', [{}])):
        have = [c[0] for c in C]
        miss = [i for i in range(b.get('from', 1), b.get('chapters', 0) + 1) if i not in have]
        gaps = []
        last = 0
        for c in C:
            if not w.get('run'):
                last = 0
            for k, _ in c[3]:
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
