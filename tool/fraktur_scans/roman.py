"""Books in roman type: MODEL=deu reads their words and italics well, but takes many full stops for commas and quotation marks in many ways.

roman.py VOLUME FIRST: corrects the marks of ocr/VOLUME in place. FIRST is the folder of an earlier reading with frak2021, which sees the full stops.
The reading as it was is kept in FIRST/VOLUME."""

import collections, glob, gzip, html, os, re, sys

from hocr import WORK, WORD, parse

os.chdir(WORK)


def marks(w, closes=False):
    """`Gottes?).‘”` -> `Gottes.“`: the mark of a note is left out, and all closing quotation marks become one."""
    w = w.replace('{', '(').replace('}', ')')
    # stains, and marks of notes that look like signs
    w = re.sub(r"[®©&£#@\\+�»«]+", '', w)
    w = re.sub(r"^[‚'‘’]+(?=[„\w])", '', w)
    w = re.sub(r'(?<!\w)(\w)[.,]{2,}$', r'\1.', w)
    w = re.sub(r'(?<!\w)[.,]*[.,]{2}[.,]*(?=[\w“”]|$)|(?<=\w)[.,]*[.,]{2}[.,]*', '...', w)
    if not re.search(r'[\w.—–-]', w):
        return re.sub(r"[^„“(),.;:!?\[\]]", '', w)
    m = re.fullmatch(r"(.*[A-Za-zÄÖÜäöüß])([^A-Za-zÄÖÜäöüß]+)", w)
    w = re.sub(r'>$', '', w)
    if closes and m and ')' in m[2]:
        a, b = re.sub(r'\).*', ')', w), w[w.index(')') + 1 :]
        return a + re.sub(r"[‘’”\"“'°�*]+", '“', b)
    if not m or not re.search(r"[‘’”\"“'*°)�]", m[2]):
        return w
    a, b = m.groups()
    if '(' not in a:
        b = re.sub(r"[!?°*'’‘\"”“�]{0,2}\)", lambda x: x[0][0] if len(x[0]) == 3 and x[0][0] in '!?' else '', b, count=1)
    b = re.sub(r'^[?!°*]+(?=\.)', '', b)
    q = re.sub(r"[‘’”\"“'°�*]+", '“', b)
    q = re.sub('“+', '“', q)
    return a + re.sub(r'“([.,])(?=“)', r'\1', q)


def bracketed(W):
    """The words that close a bracket."""
    out = [False] * len(W)
    start = None
    for i, w in enumerate(W):
        if '(' in w:
            start = i
        if start is not None and ')' in w[w.rfind('(') + 1 if i == start else 0 :]:
            # `(wer?)` or a note within the brackets: then another one follows
            if re.search(r'[!?°*]\)', w) and any(')' in x for x in W[i + 1 : i + 25]) and not any('(' in x for x in W[i + 1 : i + 25]):
                continue
            out[i] = True
            start = None
        elif start is not None and i - start > 60:
            start = None
    return out


def commas(words, first):
    """Full stops that the first reading has at the same place, or before a word that is only written with a capital letter after a full stop."""
    grid = collections.defaultdict(list)
    for x0, y0, x1, y1, t in first:
        grid[(y0 + y1) // 80].append((x0, y0, x1, y1, t))
    small = {t.strip('„“.,;:!?') for *_, t in words if t[:1].islower()}
    out = []
    for i, (x0, y0, x1, y1, t) in enumerate(words):
        if re.search(r',“?$', t):
            nxt = next((w[4] for w in words[i + 1 : i + 2]), '').lstrip('„(—')
            y = (y0 + y1) / 2
            near = [f for k in (-1, 0, 1) for f in grid[(y0 + y1) // 80 + k] if f[1] < y < f[3] and min(x1, f[2]) - max(x0, f[0]) > 0.5 * (x1 - x0)]
            stop = any(re.search(r'\.\W{0,3}$', f[4]) for f in near)
            if nxt[:1].isupper() and (stop or nxt.lower() in small or nxt in STARTS) or nxt in ('', '—') and stop:
                t = re.sub(r',(“?)$', r'.\1', t)
        out.append(t)
    return out


STARTS = set(
    'Der Die Das Denn Wenn Wer Und Aber Er Sie Es Wir Ihr Ich So Doch Also Darum Deshalb Wie Was Warum Nicht Nun Hier Da Dann Auch Ein Eine'.split()
)


def words(s):
    W = []
    for m in WORD.finditer(s):
        W.append((int(m[1]), int(m[2]), int(m[3]), int(m[4]), html.unescape(re.sub('<[^>]+>', '', m[6])).strip()))
    return W


if __name__ == '__main__':
    vol, first = sys.argv[1:]
    os.makedirs(f'{first}/{vol}', exist_ok=True)
    n = 0
    for f in sorted(glob.glob(f'ocr/{vol}/*.hocr.gz')):
        keep = f'{first}/{vol}/{os.path.basename(f)}'
        if not os.path.exists(keep):
            os.rename(f, keep)
        s = gzip.open(keep, 'rt', encoding='utf8').read()
        W = words(s)
        W = [(*w[:4], marks(w[4], x)) for w, x in zip(W, bracketed([w[4] for w in W]))]
        g = f'{first}/{os.path.basename(f)}'
        new = commas(W, words(gzip.open(g, 'rt', encoding='utf8').read()) if os.path.exists(g) else [])
        n += sum(a[4] != b for a, b in zip(W, new))
        it = iter(new)
        s = WORD.sub(lambda m: m[0][: m.start(6) - m.start()] + html.escape(next(it), quote=False) + m[0][m.end(6) - m.start() :], s)
        with gzip.open(f, 'wt', encoding='utf8') as o:
            o.write(s)
        with open(f[:-8] + '.txt', 'w', encoding='utf8') as o:
            o.write('\n'.join(l['t'] for l in parse(f)[1]))
    if os.path.exists(f'pages/{vol}.json'):
        os.remove(f'pages/{vol}.json')
    print(vol, n, 'commas are full stops')
