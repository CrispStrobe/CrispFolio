"""Where the last line of a paragraph is short, tesseract may take its first letter into the first word of the line above:
`Than blieb ihm als einer von ſeiner Geiſtlichkeit unter⸗ / hänig.` Both lines are cut out and read again, one by one.

python3 tall.py [VOLUME…]  > LIST     changes the hOCR of the working folder, like again.py; lines corrected by hand stay
"""

import sys, os, re, json, gzip, html, difflib, subprocess, statistics as st
from concurrent.futures import ThreadPoolExecutor
from hocr import WORK, WORD, data
from greek import LINE, LINES, picture


def words(s):
    """The lines of a page as lists of words: box, sure, text, place in the file."""
    P = list(LINE.finditer(s))
    for m, e in zip(P, [p.start() for p in P[1:]] + [len(s)]):
        W = [
            ([int(w[i]) for i in range(1, 5)], int(w[5]), html.unescape(re.sub('<[^>]+>', '', w[6])).strip(), (w.start(), w.end()))
            for w in WORD.finditer(s, m.start(), e)
        ]
        if W:
            yield W


def tall(R):
    """Pairs of lines whose upper one begins with a word that reaches into the lower one."""
    for U, L in zip(R, R[1:]):
        if len(U) < 4:
            continue
        h = st.median(w[0][3] - w[0][1] for w in U[1:])
        a, b = U[0][0], L[0][0]
        if a[3] - a[1] > 1.75 * h and a[3] > b[1] + 0.4 * h and b[0] - a[0] < 200 and a[2] - a[0] > 20:
            yield U, L


def read(im, box, k):
    from PIL import Image, ImageStat

    if box[3] - box[1] < 20 or box[2] - box[0] < 20:
        return []
    from PIL import Image, ImageStat

    im = im.crop([int(x * k) for x in box])
    o = Image.new('L', (im.width + 80, im.height + 60), int(ImageStat.Stat(im).median[0]))
    o.paste(im, (40, 30))
    f = f'{WORK}/again/{os.getpid()}_{id(o)}.png'
    o.save(f, dpi=(300, 300))
    r = subprocess.run(
        ['nice', 'tesseract', f, '-', '--tessdata-dir', f'{WORK}/tess', '-l', 'frak2021', '--psm', '7'],
        capture_output=True,
        text=True,
        env={**os.environ, 'OMP_THREAD_LIMIT': '1'},
    )
    os.remove(f)
    return r.stdout.split()


def bare(w):
    return re.sub(r'\W', '', w.replace('ſ', 's'))


def beginning(new, rest):
    """What stands in the new reading before the words that were read well already."""
    for i, w in enumerate(rest[:3]):
        if len(bare(w)) > 1:
            j = next((j for j, n in enumerate(new[: i + 4]) if difflib.SequenceMatcher(None, bare(n), bare(w)).ratio() > 0.8), None)
            if j is not None and j >= i:
                return ' '.join(new[: j - i])
    return ''


def known(t, count):
    """All words of it are words, or begin or end on another line."""
    W = [bare(w) for w in t.split()]
    return bool(''.join(W)) and all(not w or w.isdigit() or count.get(w, 0) > 1 for w in W)


def mend(vol, name, hand, count):
    f = f'{WORK}/ocr/{vol}/{name}'
    with gzip.open(f, 'rt', encoding='utf8') as g:
        s = g.read()
    R = list(words(s))
    out, new = [], []
    im = None
    for U, L in tall(R):
        text = [' '.join(w[2] for w in X) for X in (U, L)]
        if any(t.startswith(h) for t in text for h in hand.get(name[:4], {})):
            continue
        if im is None:
            im = picture(vol, int(name[:4]))
            if im is None:
                return [f'{vol}|{name[:4]}|no picture']
            k = im.width / int(re.search(r"class='ocr_page'[^>]*bbox 0 0 (\d+)", s)[1])
        left, right = U[0][0][0] - 12, max(w[0][2] for w in U) + 12
        y = [min(w[0][1] for w in U[1:]), st.median(w[0][3] for w in U[1:3])]
        z = [st.median(w[0][1] for w in L), max(w[0][3] for w in L)]
        a = beginning(read(im, (left, y[0] - 8, right, y[1] + 6), k), [w[2] for w in U[1:]])
        low = read(im, (left, max(z[0] - 8, y[1] - 4), max(w[0][2] for w in L) + 12, z[1] + 8), k)
        b = beginning(low, [w[2] for w in L[1:]]) if len(L) > 1 else ' '.join(low)
        if a and a != U[0][2] and known(a, count) and len(a) < 40:
            new.append((U[0], a))
        else:
            a = '= ' + a
        o = bare(L[0][2])
        if b and b != L[0][2] and bare(b).lower().endswith(o[1:].lower()) and len(bare(b)) >= len(o) and (known(b, count) or b[1:] == L[0][2]):
            new.append((L[0], b))
        else:
            b = '= ' + b
        out.append(f'{vol}|{name[:4]}|{y[0]}|{U[0][2]}|{a}|{" ".join(w[2] for w in U[1:4])}|{L[0][2]}|{b}')
    if new:
        os.makedirs(WORK + '/again', exist_ok=True)
        if not os.path.exists(o := f'{WORK}/again/{vol}_{name}.tall'):
            os.link(f, o)
        for (_, _, _, (i, j)), t in sorted(new, key=lambda n: -n[0][3][0]):
            w = s[i:j]
            s = s[:i] + w[: w.index('>') + 1] + html.escape(t, quote=False) + '</span>' + s[j:]
        with gzip.open(f + '.new', 'wt', encoding='utf8') as g:
            g.write(s)
        os.replace(f + '.new', f)
        if os.path.exists(places := f'{WORK}/pages/{vol}.json'):
            os.remove(places)
    return out


def main():
    with open(LINES, encoding='utf8') as f:
        hand = json.load(f)
    count = data('words', [{}, {}])[0]
    J = [
        (v, n, hand.get(v, {}), count)
        for v in sys.argv[1:] or sorted(os.listdir(WORK + '/ocr'))
        for n in sorted(os.listdir(f'{WORK}/ocr/{v}'))
        if n.endswith('.hocr.gz')
    ]
    with ThreadPoolExecutor(4) as e:
        for r in e.map(lambda j: mend(*j), J):
            for l in r:
                print(l, flush=True)


if __name__ == '__main__':
    main()
