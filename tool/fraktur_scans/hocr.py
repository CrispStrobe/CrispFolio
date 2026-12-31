"""The lines of the pages, from tesseract's hOCR. A volume is parsed once and kept in pages/ of the working folder."""

import re, gzip, html, json, os, glob, functools, statistics as st

WORK = os.environ.get('SCANS', '.')
HAND = WORK + '/by_hand'  # from the dataset `cstr/crispfolio-sources`, folder fathers-de-scans-by-hand
LIST = os.path.dirname(os.path.abspath(__file__)) + '/../german_scans_works.json'
WORD = re.compile(r"<span class='ocrx_word'[^>]*?bbox (\d+) (\d+) (\d+) (\d+); x_wconf (\d+)[^>]*>(.*?)</span>", re.S)


def parse(f):
    s = gzip.open(f, 'rt', encoding='utf8').read()
    out = []
    pw = re.search(r"class='ocr_page'[^>]*bbox 0 0 (\d+) (\d+)", s)
    # a line runs to the next line
    P = [(m.start(), m) for m in re.finditer(r"<span class='ocr_(line|header|textfloat|caption)' id='[^']*' title=\"bbox (\d+) (\d+) (\d+) (\d+)", s)]
    for (a, m), (b, _) in zip(P, P[1:] + [(len(s), None)]):
        W = [(int(w[1]), int(w[3]), int(w[5]), html.unescape(re.sub('<[^>]+>', '', w[6])).strip()) for w in WORD.finditer(s, a, b)]
        t = ' '.join(w[3] for w in W)
        if t.strip():
            out.append(
                dict(
                    top=int(m[3]),
                    bot=int(m[5]),
                    left=int(m[2]),
                    right=int(m[4]),
                    w=sum(w[1] - w[0] for w in W) / max(sum(len(w[3]) for w in W), 1),
                    conf=st.mean(w[2] for w in W),
                    t=t,
                )
            )
    return [int(pw[1]), int(pw[2])], out


def corrections(name):
    """by_hand/lines.json: {volume: {page: {beginning of the line as read: right line}}}; by_hand/words.json: {misread word: right word}."""
    f = f'{HAND}/{name}.json'
    if not os.path.exists(f):
        return {}
    with open(f, encoding='utf8') as g:
        return json.load(g)


def by_hand(vol):
    """Pages that no program can read, copied from their pictures: by_hand/VOLUME_PAGE.tsv, first the size, then top, left, right and text of each line."""
    out = {}
    for f in glob.glob(f'{HAND}/{vol}_*.tsv'):
        with open(f, encoding='utf8') as g:
            size, *L = [l.rstrip('\n').split('\t') for l in g]
        L = [(int(a), int(b), int(c), t) for a, b, c, t in L]
        out[f[-8:-4]] = (
            [int(size[0]), int(size[1])],
            [dict(top=a, bot=a + 60, left=b, right=c, w=(c - b) / len(t), conf=99, t=t) for a, b, c, t in L],
        )
    return out


def pages(k):
    with open(k, encoding='utf8') as f:
        return len(json.load(f))


@functools.lru_cache(4)
def volume(d):
    k = WORK + '/pages/' + os.path.basename(d.rstrip('/')) + '.json'
    F = sorted(glob.glob(d + '/*.hocr.gz'))
    os.makedirs(WORK + '/pages', exist_ok=True)
    if not os.path.exists(k) or pages(k) < len(F):
        part = f'{k}.{os.getpid()}'  # others may read the volume at the same time
        with open(part, 'w', encoding='utf8') as f:
            json.dump({os.path.basename(f)[:4]: parse(f) for f in F}, f, ensure_ascii=False)
        os.replace(part, k)
    vol = os.path.basename(d.rstrip('/'))
    with open(k, encoding='utf8') as f:
        out = {**json.load(f), **by_hand(vol)}
    for n, L in corrections('lines').get(vol, {}).items():
        for read, right in L.items():
            l = next((l for l in out[n][1] if l['t'] == read), None) or next(l for l in out[n][1] if l['t'].startswith(read))
            l['t'] = right.removeprefix('# ')  # empty: a note or a stain
            l['conf'] = 99
            if right != l['t']:  # `# …` is a heading, but not spaced widely enough to be seen as one
                l['w'] *= 1.3
            if '\n' in right:  # a line above it that was not read
                above, l['t'] = l['t'].split('\n')
                out[n][1].insert(out[n][1].index(l), dict(l, t=above, top=l['top'] - 110, bot=l['bot'] - 110))
        out[n][1] = [l for l in out[n][1] if l['t']]
    for _, L in out.values():
        for l in L:
            # a speck after the last word
            l['t'] = re.sub(r'(?<=[.,?!:;ꝰ“]) ö$', '', l['t'])
            # half a hyphen at the end of the line
            l['t'] = re.sub(r'(?<=[A-Za-zÄÖÜäöüſß][a-zäöüſß]) ?·$', '⸗', l['t'])
    with open(LIST, encoding='utf8') as f:
        for a, b in json.load(f)['volumes'].get(vol, {}).get('twice', []):
            for n in range(a, b + 1):
                out[f'{n:04}'][1] = []
    return {n: [size, L] if size[0] > 1500 or not L else larger(size, L) for n, (size, L) in out.items()}


def larger(size, L):
    """A page that was scanned at about half the size of the others."""
    k = 2440 / size[0]
    return [2440, round(size[1] * k)], [dict(l, w=l['w'] * k, **{x: round(l[x] * k) for x in ('top', 'bot', 'left', 'right')}) for l in L]


def page(f):
    size, L = volume(os.path.dirname(f))[os.path.basename(f)[:4]]
    return size, [dict(l) for l in L]


@functools.lru_cache(4)
def scales(v):
    """{page: factor} for a volume whose pages were scanned at two scales, `uneven` in german_scans_works.json: the printed lines are all of one length."""
    with open(LIST, encoding='utf8') as f:
        if not json.load(f)['volumes'].get(v, {}).get('uneven'):
            return {}
    long = {}
    for n, (_, L) in volume(f'{WORK}/ocr/{v}').items():
        x = [l['right'] - l['left'] for l in L if len(l['t']) > 25]
        if len(x) > 7:
            long[int(n)] = st.median(x)
    usual = max(long.values(), key=lambda x: sum(abs(x - y) < 0.03 * x for y in long.values()))
    # only the larger differences: a page of short lines says nothing
    return {n: usual / x for n, x in long.items() if 0.03 < abs(usual / x - 1) < 0.45}


def even(v, n):
    """A page as `page` gives it, at the scale of the others, and the factor."""
    size, L = page(place(v, n))
    k = scales(v).get(n, 1)
    if k == 1:
        return size, L, 1
    return (
        [round(x * max(k, 1)) for x in size],
        [dict(l, w=l['w'] * k, **{x: round(l[x] * k) for x in ('top', 'bot', 'left', 'right')}) for l in L],
        k,
    )


def place(v, n):
    return f'{WORK}/ocr/{v}/{n:04}.hocr.gz'


def data(name, empty):
    """A word list that lex.py and fix.py have made."""
    f = f'{WORK}/{name}.json'
    return json.load(open(f, encoding='utf8')) if os.path.exists(f) else empty
