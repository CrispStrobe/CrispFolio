"""Takes out what the translator put before every paragraph in italics: tesseract does not tell the type, but the slant of the letters does.

italic.py VOLUME ZIP FIRST LAST [READ]: removes the italic lines from ocr/VOLUME and writes the numbers of the paragraphs, `§ 3.` on a line of its own,
into the first upright line below, `⟦3⟧` (`margin` in german_scans_works.json). What it did is printed. READ is the folder with the pages as
they were read: roman.py drops many a `§` as a stain."""

import gzip, io, json, os, re, statistics as st, sys, zipfile

from hanging import lines
from hocr import WORK

os.chdir(WORK)
SHEARS = range(-4, 17, 4)  # in hundredths of the height; upright type stands best at 0 or 4, italics at 8 and more


def slant(im, box, dark):
    """The shear, in hundredths of the height, at which the strokes of a line stand upright."""
    from PIL import Image

    x = im.crop(box).point(lambda v: 255 * (v < dark))
    h = x.height
    best = (0, 0)
    for a in SHEARS:
        s = -a / 100
        y = x.transform((x.width + h, h), Image.AFFINE, (1, s, -s * h / 2 - h / 2, 0, 1, 0), Image.BILINEAR)
        rows = y.resize((y.width, 1), Image.BOX).tobytes()
        best = max(best, (sum(v * v for v in rows), a))
    return best[1]


SIGN = re.compile(r'[^\w§$]*[§$8S5]s?\W*(\w{0,3})\W*')


def paragraph(W):
    """What stands behind the sign of a paragraph on a line of its own, else None; stains beside it do not count."""
    W = [w for w in W if re.search(r'[\w§$]', w[2])]
    m = W and W[-1][1][2] - W[0][1][0] < 600 and SIGN.fullmatch(' '.join(w[2] for w in W))
    return m[1] if m else None


def foot(L, usual, tilted):
    """Where the notes of a page begin, in smaller type. `1) Man kann` in italics is no note."""
    texts = [' '.join(w[2] for w in W) for _, _, W in L]
    small = [len(t) < 3 or (box[2] - box[0]) / max(len(t), 1) < 0.92 * usual for (_, box, _), t in zip(L, texts)]
    i = next((i for i, t in enumerate(texts) if not tilted[i] and any(small[i : i + 3]) and re.match(r'\W{0,2}[\dl]?\W{0,2}\)', t)), len(L))
    while i and small[i - 1]:
        i -= 1
    return i


def main(v, z, first, last, read=None):
    from PIL import Image

    z = zipfile.ZipFile(z)
    names = {n[-8:-4]: n for n in z.namelist() if n.endswith(('.jp2', '.tif'))}
    n, wait, gone = 0, None, 0
    pages = {p: lines(gzip.open(f'ocr/{v}/{p:04}.hocr.gz', 'rt', encoding='utf8').read()) for p in range(int(first), int(last) + 1)}
    long = [' '.join(w[2] for w in W) for L in pages.values() for _, _, W in L]
    usual = st.median((box[2] - box[0]) / len(t) for t, (_, box, _) in zip(long, (l for L in pages.values() for l in L)) if len(t) > 40)
    for p in range(int(first), int(last) + 1):
        f = f'ocr/{v}/{p:04}.hocr.gz'
        s = gzip.open(f, 'rt', encoding='utf8').read()
        if '⟦' in s:
            sys.exit(f'{f} has numbers already')
        im = Image.open(io.BytesIO(z.read(names[f'{p:04}']))).convert('L')
        wide = int(re.search(r'bbox 0 0 (\d+)', s)[1])
        k = wide / im.width
        dark = max(60, int(sorted(im.resize((60, 90)).tobytes())[2700] * 0.62))
        L = lines(s)
        full = [box for _, box, _ in L if box[2] - box[0] > 0.5 * wide]
        centre = st.median((b[0] + b[2]) / 2 for b in full) if full else wide / 2
        change = []  # (from, to, new text)
        tilted = [bool(W) and slant(im, tuple(int(x / k) for x in box), dark) >= 8 for _, box, W in L]
        end = foot(L, usual, tilted)
        was_read = lines(gzip.open(f'{read}/{p:04}.hocr.gz', 'rt', encoding='utf8').read()) if read else L
        for i, ((m, box, W), (_, _, R)) in enumerate(zip(L, was_read, strict=True)):
            t = ' '.join(w[2] for w in R)
            if not R or box[1] < 315:
                continue
            inked = [w[1] for w in R if re.search(r'[\w§$]', w[2])] or [box]
            middle = abs((inked[0][0] + inked[-1][2]) / 2 - centre) < 0.11 * wide
            number = paragraph(R) if middle else None
            if number is not None:
                if not number.endswith('b'):
                    d = re.sub(r'\D', '', number)
                    was = n
                    n = int(d) if d and n < int(d) < n + 4 else n + 1
                    wait = n
                    print(f'{p}:{box[1]}   § {n}' + (f'  read as {t}' if number != str(n) else '') + ('  AFTER ' + str(was) if n != was + 1 else ''))
            elif middle and re.match(r'\W*(KAPITEL|[IHL]{1,3}\W*(?:[A-Z]|$))', t) and box[2] - box[0] < 0.55 * wide:
                n = 0
                print(f'{p}:{box[1]} {t}')
                continue
            if number is not None:
                change += [(w.start(6), w.end(6), '') for w, _, _ in W]
            elif tilted[i]:
                gone += 1
                change += [(w.start(6), w.end(6), '') for w, _, _ in W]
            elif wait and i < end and re.search(r'[^\W\d_]{2}', t):
                change.append((W[0][0].start(6), W[0][0].start(6), f'⟦{wait}⟧'))
                wait = None
        for a, b, new in sorted(change, reverse=True):
            s = s[:a] + new + s[b:]
        with gzip.open(f, 'wt', encoding='utf8') as o:
            o.write(s)
    print(gone, 'lines in italics')
    if os.path.exists(cache := f'pages/{v}.json'):
        os.remove(cache)


if __name__ == '__main__':
    main(*sys.argv[1:])
