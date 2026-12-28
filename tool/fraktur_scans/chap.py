"""Chapters: headings that begin with a number. The best rising row of all candidates is taken, so a misread number is taken when it fits between its neighbours."""

import re

R = dict(I=1, V=5, X=10, L=50, C=100)


def roman(s):
    v = [R[c] for c in s]
    return sum(-a if a < max(v[i:]) else a for i, a in enumerate(v))


SAME = [
    ('1', '7'),
    ('1', '4'),
    ('3', '8'),
    ('3', '5'),
    ('5', '6'),
    ('0', '6'),
    ('0', '9'),
    ('2', '7'),
    ('8', '6'),
    ('0', '8'),
    ('2', '3'),
    ('3', '9'),
    ('1', '2'),
]
TOKEN = re.compile(r"\W{0,3}(\w{1,8}(?: ?[\d¹²³⁴⁵⁶⁷⁸⁹⁰]{1,2})?)\s?[.,)]\s*(?=\S)")


def readings(tok):
    """{number: how sure}"""
    t = tok.replace(' ', '').translate(str.maketrans('¹²³⁴⁵⁶⁷⁸⁹⁰', '1234567890'))
    out = {}
    if t.isdigit():
        out[int(t)] = 3
    if re.fullmatch('[IVXLC]+', t):
        out[roman(t)] = 2.5
    if m := re.fullmatch(r'(\d{1,2})[A-Za-z]{1,2}', t):
        out.setdefault(int(m[1]), 1.8)
    d = t.translate(str.maketrans('IlJjiLOoSsBZzGbg', '1111110055822669'))
    for a in re.findall(r'\d+', d)[:1]:
        if len(a) < 4 and len(t) <= len(a) + 1:
            out.setdefault(int(a), 2)
        for i, c in enumerate(a):
            for x, y in SAME:
                if c in (x, y):
                    out.setdefault(int(a[:i] + (y if c == x else x) + a[i + 1 :]), 1)
        if len(a) == 1:
            for k in range(1, 10):
                out.setdefault(int(f'{k}{a}'), 0.6)
    return out


def pick(P, last, wild=True, first=1, text=0.45, limits=None, tail=1.2):
    """[(position in P, number, rest of the text)]; `limits` tells the least and the greatest number that a page may have, and only headings are taken. `tail`: what each number costs that is missing at the end."""
    C = []
    for i, (pg, k, t) in enumerate(P):
        if k == 'x':
            continue
        m = k != 'any' and TOKEN.match(t)
        if m:
            r = readings(m[1])
            # `2.—3. Gaben der Hirten`: a heading over several numbers, which stand again before their texts
            rest = re.sub(r'^[—–-] ?\d{1,2}\. ?', '', t[m.end() :]) if k == 'head' else t[m.end() :]
            free = wild and k == 'head' and (len(m[1]) <= 3 or rest == 'Kap' or limits) or re.search(r'\d', m[1])
        elif k == 'any':
            m = None
            r = {}
            rest = t
            free = True
        elif k == 'head':
            r = {}
            rest = re.sub(r'^\W+', '', t)
            free = wild
        else:
            continue
        if not r and not free:
            continue
        w = 1 if k == 'head' else text
        if not rest or not re.match(r'[\W]*[A-ZÄÖÜ]', rest):
            w *= 0.4
        C.append(
            (
                i,
                {n: s * w for n, s in r.items() if n <= last},
                (0.35 if m else 0.8 if re.match(r'\W{0,2}[.,] ?[A-ZÄÖÜ]', t) else 0.1) * w if free else 0,
                rest,
            )
        )
    best = {first - 1: (0, None)}  # number -> (score, chain)
    for c in C:
        i, r, any_, rest = c
        new = {}
        for n in range(first, last + 1):
            s = r.get(n, any_)
            if s <= 0 or limits and (P[i][1] != 'head' or not limits(P[i][0])[0] <= n <= limits(P[i][0])[1]):
                continue
            b = max(((sc - 1.2 * (n - p - 1), p) for p, (sc, _) in best.items() if p < n), default=None)
            if b and (n not in best or b[0] + s > best[n][0]):
                new[n] = (b[0] + s, (i, n, rest, best[b[1]][1]))
        best.update(new)
    e = max(best, key=lambda n: best[n][0] - tail * (last - n))
    out = []
    ch = best[e][1]
    while ch:
        out.append(ch[:3])
        ch = ch[3]
    return out[::-1]


def chapters(P, last, first=1, mark=None, limits=None):
    """[[number, page, heading, [(kind, text)]]]"""
    at = {
        i: (n, rest)
        for i, n, rest in pick(
            [(a, 'x', t) if k == 'p' and mark == ')' else (a, k, t) for a, k, t in P], last, True, first, 0.2 if mark else 0.45, limits
        )
    }
    out = []
    over = False
    for i, (pg, k, t) in enumerate(P):
        if over and k == 'p' and re.match(rf'\W?{out[-1][0]}[.,] ', t):
            t = TOKEN.sub('', t, count=1)
        over = i in at and k == 'head' and re.match(r'\W?\w{1,3}\.[—–-] ?\d', t)
        if i in at:
            out.append([at[i][0], pg, at[i][1] if k == 'head' else '', [] if k == 'head' else [(k, at[i][1])]])
            continue
        if out:
            out[-1][3].append((k, t))
    return out
