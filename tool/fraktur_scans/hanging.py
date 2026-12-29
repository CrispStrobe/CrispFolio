"""Stanzas whose numbers hang in the margin: tesseract often drops the number or reads it as a comma, but its ink tells where a stanza begins.

hanging.py VOLUME ZIP FIRST LAST [UNDER]: writes the numbers into the lines of ocr/VOLUME, `⟦3⟧`, counted from the last heading that is a number alone (`3.`),
and prints where the texts begin and end, for `starts` with `margin` in german_scans_works.json. What was read of a number is compared with the count.
"""

import collections, gzip, html, io, json, os, re, statistics as st, sys, zipfile

from hocr import WORD, WORK

os.chdir(WORK)
LINE = re.compile(r"<span class='ocr_(?:line|header|textfloat|caption)' id='[^']*' title=\"bbox (\d+) (\d+) (\d+) (\d+)")


def lines(s):
    """[(start, end, box, [(match, box, text)])] of a page of hOCR"""
    P = list(LINE.finditer(s))
    out = []
    for m, n in zip(P, [*P[1:], None]):
        W = [
            (w, tuple(int(w[i]) for i in range(1, 5)), html.unescape(re.sub('<[^>]+>', '', w[6])).strip())
            for w in WORD.finditer(s, m.start(), n.start() if n else len(s))
        ]
        out.append((m, tuple(int(m[i]) for i in range(1, 5)), W))
    return out


def ink(im, k, x0, y0, x1, y1):
    """How many dark dots there are in this part of the picture."""
    if x0 < 0 or x1 <= x0 or y1 <= y0:
        return 0
    h = im.crop((int(x0 / k), int(y0 / k), int(x1 / k), int(y1 / k))).histogram()
    return sum(h[:DARK])


def margin(L, im, k, near):
    """The left edge of the stanzas: the one with numbers beside it. [(edge, [lines with a number])]"""
    # the edge is where a line begins, or its second word behind what may be a number
    edges = [
        [
            b[0]
            for _, b, _ in W[: 1 + (len(W) > 1 and not re.search(r'(?![il]{2})[^\W\d]{2}|\)', W[0][2]) and W[0][1][2] - W[0][1][0] < 95)]
            if not re.match(r'[^\w(]{0,2}\d?[^\w(]{0,2}\)', W[0][2])
        ]
        for _, _, W in L
    ]
    lefts = sum(edges, [])
    best = (0, 0, [])
    # below the first note there are none
    foot = next((i for i, (_, box, W) in enumerate(L) if i > 3 and re.match(r'[^\w(]{0,2}\d?[^\w(]{0,2}\)', W[0][2])), len(L))
    for M in sorted(set(lefts)):
        at = [i for i, x in enumerate(edges[:foot]) if any(abs(e - M) < 14 for e in x)]
        if len(at) < 2:
            continue
        has = []
        for i in at:
            y0, y1 = (f([b[j] for _, b, _ in L[i][2] if b[0] > M - 14]) for f, j in ((min, 1), (max, 3)))
            if y1 - y0 > 90:
                continue
            y0, y1 = y0 + (y1 - y0) // 4, y1 - (y1 - y0) // 5
            if ink(im, k, M - near, y0, M - 14, y1) > 20 and ink(im, k, M - 1.6 * near, y0, M - 1.1 * near, y1) < 12:
                has.append(i)
        # most lines begin at the edge, with nothing beside them
        plain = sum(i not in has and abs(L[i][2][0][1][0] - M) < 14 for i in at)
        if plain < min(3, 2 * len(has)):
            continue
        score = (plain + 2 * len(has), -sum(abs(l - M) for l in lefts if abs(l - M) < 14))
        if has and score > best[:2]:
            best = (*score, has, M)
    if not best[2]:
        return None
    has, M = best[2:]
    # a number with the mark of a note, or one that was read together with the first word
    has += [
        i
        for i, (_, box, W) in enumerate(L[:foot])
        if i not in has
        and M - 115 < box[0] < M - 30
        and box[1] > 230
        and re.match(r'\W{0,2}[\dil]{1,2}[^\w\s’]|[‚,.][^\W\d]', W[0][2] + ' ')
        and len(W) > 1
    ]
    return sorted(has), M


SHOWN = [] if os.environ.get('SHOW') else None  # pictures of the numbers, beside what they were taken for


def show(name, columns=12, rows=22):
    """Sheets with the picture of every number, to be read by eye."""
    from PIL import Image, ImageDraw

    for a in range(0, len(SHOWN), columns * rows):
        S = Image.new('L', (columns * 160, rows * 75), 255)
        for j, (label, x) in enumerate(SHOWN[a : a + columns * rows]):
            at = (j % columns * 160, j // columns * 75)
            S.paste(x, (at[0], at[1] + 18))
            ImageDraw.Draw(S).text(at, label, fill=0, font_size=15)
        S.save(f'{name}{a // (columns * rows)}.png')


def main(v, z, first, last, under='^Nach .*Melodie'):
    global DARK
    from PIL import Image

    z = zipfile.ZipFile(z)
    names = {n[-8:-4]: n for n in z.namelist() if n.endswith(('.jp2', '.tif'))}
    text = 0  # the number of the piece
    n = 0  # and of the stanza
    starts = []
    many, sure = {}, {}
    for p in range(int(first), int(last) + 1):
        f = f'ocr/{v}/{p:04}.hocr.gz'
        s = gzip.open(f, 'rt', encoding='utf8').read()
        if '⟦' in s:
            sys.exit(f'{f} has numbers already')
        L = lines(s)
        im = Image.open(io.BytesIO(z.read(names[f'{p:04}']))).convert('L')
        k = int(re.search(r'bbox 0 0 (\d+)', s)[1]) / im.width
        DARK = max(60, int(sorted(im.resize((60, 90)).tobytes())[2700] * 0.62))
        got = margin(L, im, k, 115)
        has, M = got if got else ([], 0)
        # there is more white above a stanza than between its lines
        rows = [
            (i, sum(box[1::2]) / 2, box[0], ' '.join(w[2] for w in W))
            for i, (_, box, W) in enumerate(L)
            if box[1] > 230 and (box[2] > M or len(W) > 1)
        ]
        steps = sorted(b[1] - a[1] for a, b in zip(rows, rows[1:]))
        usual = steps[len(steps) // 2] if steps else 0
        for a, b in zip(rows, rows[1:]):
            if not M or re.match(r'[^\w(]{0,2}\d?[^\w(]{0,2}\)', b[3]):
                break
            step = b[1] - a[1]
            wide = step > usual + 8 or a[2] > M + 55 and step > 30
            if (
                wide
                and step < usual + 40
                and b[0] not in has
                and M - 60 < b[2] < M - 25
                and re.match(r'\W?[A-ZÄÖÜ]', b[3])
                and not re.search(under, b[3])
                and not re.search(under + r'\W*:\W*$', a[3])
            ):  # the number was read as a mark of its first word
                has = sorted([*has, b[0]])
            if M - 115 < b[2] < M + 14 and wide != (b[0] in has):
                print(f'{p}: {"no number" if wide else "no space, but a number"} before “{b[3][:50]}” ({step - usual:+.0f})')
        new = {}
        W0 = im.width * k
        for i, (m, box, W) in enumerate(L):
            t = ' '.join(w[2] for w in W)
            # `3.` alone and centred; `31).` is 3 with the mark of a note
            below = ' '.join(w[2] for w in L[i + 1][2]) if i + 1 < len(L) else ''
            if (
                abs((box[0] + box[2]) / 2 - W0 / 2) < 0.12 * W0
                and box[1] > 250
                and len(t) < 7
                and (re.fullmatch(rf'\W?{text + 1}\d?\W{{0,6}}', t.replace(' ', '')) or re.search(under, below))
            ):
                text, n = text + 1, 0
                # its heading: what stands between the number and the first stanza
                said = [' '.join(w[2] for w in x[2]) for j, x in enumerate(L[i + 1 :], i + 1) if j < min((h for h in has if h > i), default=i + 2)]
                # above it the text of the piece before, or only the end of a note
                over = any(abs(x[1][0] - M) < 20 for x in L[:i] if x[1][1] > 230)
                if starts and not over:
                    starts[-1].append([p - 1, 9999])
                starts.append([text, p, re.sub(r'[^\w„“ :,.!-]|\d', '', ' '.join(said)).strip(' ,.'), box[1]])
            if i in has:
                n += 1
                read = ' '.join(t for _, b, t in W if b[2] < M)
                d = re.sub(r'\D', '', read)
                sure[text] = sure.get(text, 0) + bool(d)
                many[text] = n
                if d and int(d) != n:
                    print(f'{p}: stanza {text}.{n} was read as {read}')
                new[i] = n
                if SHOWN is not None:
                    y = [b for w, b, _ in W if b[2] > M][0]
                    SHOWN.append((f'{p}: {text}.{n}', im.crop((int((M - 125) / k), int((y[1] - 12) / k), int((M + 60) / k), int((y[3] + 12) / k)))))
                if n == 1:
                    starts[-1][3:] = [starts[-1][3], box[1]] if p == starts[-1][1] else [[p, box[1]]]
        out = s
        for i in reversed(range(len(L))):
            m, box, W = L[i]
            if not M:
                break
            for w, b, t in reversed(W):
                if (
                    b[2] < M - 5
                    and i not in new
                    and b[0] > M - 125
                    and box[1] > 230
                    and len(t) < 4
                    and (len(W) == 1 or W[1][1][0] > M - 14 or b is not W[0][1])
                ):
                    out = out[: w.start(6)] + out[w.end(6) :]
            if i in new:
                x = M + 70
                hang = [w for w in W if w[1][2] < M]
                rest = [w for w in W if w[1][2] >= M]
                a = rest[0][0]
                tag = a[0][: a.start(6) - a.start()]
                word = tag + f'⟦{new[i]}⟧' + a[0][a.end(6) - a.start() :]
                out = out[: a.start()] + word + out[a.start() :]
                for w, _, _ in reversed(hang):
                    out = out[: w.start(6)] + out[w.end(6) :]
                out = out[: m.start(1)] + str(x) + out[m.end(1) :]
                # a stanza ends with a full stop, where the model often sees a comma
                ends = [a for j in range(max(0, i - 3), i) if L[j][1][2] > M for a in L[j][2] if a[1][2] > M]
                if ends and ends[-1][2].endswith(','):
                    w = ends[-1][0]
                    out = out[: w.start(6)] + out[w.start(6) : w.end(6)].replace(',', '.') + out[w.end(6) :]
        with gzip.open(f, 'wt', encoding='utf8') as o:
            o.write(out)
    print('stanzas:', ', '.join(f'{k}: {x} ({sure[k]} read)' for k, x in many.items()))
    print(json.dumps(starts, ensure_ascii=False))
    if SHOWN:
        show(os.environ['SHOW'])
    cache = f'pages/{v}.json'
    if os.path.exists(cache):
        os.remove(cache)


if __name__ == '__main__':
    main(*sys.argv[1:])
