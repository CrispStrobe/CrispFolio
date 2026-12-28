"""Greek words in the German text, which frak2021 cannot read: their places are read again with tesseract's model for old Greek.

python3 greek.py VOLUME TEI-FILE…  > FILE   lists `page|top|as read|right|sure`; look the list over
python3 greek.py --set VOLUME < FILE        writes it into by_hand/lines.json
Needs the pictures of the pages, which are loaded into again/, and tesseract-ocr-grc.
"""

import sys, os, re, json, gzip, html, subprocess, urllib.request
from concurrent.futures import ThreadPoolExecutor
from hocr import WORK, WORD, page, place

HAND = os.path.dirname(os.path.abspath(__file__)) + '/by_hand/lines.json'
GREEK = re.compile('[\u0370-\u03ff\u1f00-\u1fff]')
LINE = re.compile(r"<span class='ocr_(?:line|header|textfloat|caption)' id='[^']*' title=\"bbox (\d+) (\d+) (\d+) (\d+)")


def doubtful(t, sure):
    """Is this no German word but what is left of a Greek one?"""
    b = re.sub(r'^\W+|\W+$', '', t)
    if len(b) < 2 or sure > 60:
        return False
    return bool(GREEK.search(b)) or sure < 45 and bool(re.search(r'[^A-Za-zÄÖÜäöüſß⸗¬—\-.,]|[a-zſ][A-ZÄÖÜ]|^[^aeiouyäöüAEIOUÄÖÜ]{4,}$', b))


def places(vol, n, text):
    """Runs of doubtful words of a page that stand in the text, not in its notes: top, words, box."""
    s = gzip.open(place(vol, n), 'rt', encoding='utf8').read()
    P = list(LINE.finditer(s))
    for m, e in zip(P, [p.start() for p in P[1:]] + [len(s)]):
        W = [
            ([int(w[i]) for i in range(1, 5)], int(w[5]), html.unescape(re.sub('<[^>]+>', '', w[6])).strip()) for w in WORD.finditer(s, m.start(), e)
        ]
        i = 0
        while i < len(W):
            j = i
            while j < len(W) and doubtful(W[j][2], W[j][1]):
                j += 1
            if j > i and any(re.sub(r'^\W+|\W+$', '', w[2]) in text for w in W[i:j]):
                B = [w[0] for w in W[i:j]]
                yield int(m[2]), ' '.join(w[2] for w in W), ' '.join(w[2] for w in W[i:j]), (
                    min(b[0] for b in B),
                    int(m[2]),
                    max(b[2] for b in B),
                    int(m[4]),
                )
            i = max(j, i + 1)


def picture(vol, n):
    from PIL import Image
    for kind in ('jp2', 'tif'):
        f = f'{WORK}/again/{vol}_{n:04}.{kind}'
        if not os.path.exists(f):
            url = f'https://archive.org/download/{vol}/{vol}_{kind}.zip/{vol}_{kind}%2F{vol}_{n:04}.{kind}'
            try:
                with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'corpus-index/1.0'}), timeout=300) as r:
                    data = r.read()
            except OSError:
                continue
            with open(f, 'wb') as g:
                g.write(data)
        return Image.open(f).convert('L')


def greek(im, box, k):
    """The words in the box and how sure they are."""
    from PIL import Image
    a, b, c, d = box
    im = im.crop((int((a - 14) * k), int((b - 14) * k), int((c + 14) * k), int((d + 14) * k)))
    im = im.resize((round(im.width * 90 / im.height), 90), Image.LANCZOS)
    o = Image.new('L', (im.width + 60, 130), 235)
    o.paste(im, (30, 20))
    f = f'{WORK}/again/{os.getpid()}_{id(im)}.png'
    o.save(f, dpi=(300, 300))
    r = subprocess.run(
        ['tesseract', f, '-', '-l', 'grc', '--psm', '7', 'tsv'], capture_output=True, text=True, env={**os.environ, 'OMP_THREAD_LIMIT': '1'}
    )
    os.remove(f)
    W = [l.split('\t') for l in r.stdout.split('\n')[1:]]
    W = [(float(w[10]), w[11]) for w in W if len(w) > 11 and w[11].strip()]
    return ' '.join(w[1] for w in W), min((w[0] for w in W), default=0)


def pages(vol, files):
    text = ' '.join(re.sub('<[^>]*>', ' ', open(f, encoding='utf8').read()) for f in files).replace('ſ', 's')
    for f in sorted(os.listdir(f'{WORK}/ocr/{vol}')):
        if f.endswith('.hocr.gz'):
            n = int(f[:4])
            if P := [p for p in places(vol, n, text)]:
                yield n, P


def read(vol, files):
    def one(x):
        n, P = x
        im = picture(vol, n)
        size = gzip.open(place(vol, n), 'rt', encoding='utf8').read()
        k = im.width / int(re.search(r"class='ocr_page'[^>]*bbox 0 0 (\d+)", size)[1])
        return [(n, top, was, *greek(im, box, k)) for top, _, was, box in P]

    with ThreadPoolExecutor(3) as e:
        for r in e.map(one, pages(vol, files)):
            for n, top, was, new, sure in r:
                print(n, top, was, new, round(sure), sep='|')


def write(vol):
    with open(HAND, encoding='utf8') as f:
        d = json.load(f)
    x = d.setdefault(vol, {})
    for r in sys.stdin.read().strip('\n').split('\n'):
        n, top, was, new, *_ = r.split('|')
        for l in page(place(vol, int(n)))[1]:
            if abs(l['top'] - int(top)) < 25 and was in l['t']:
                y = x.setdefault(f'{int(n):04}', {})
                old = next((a for a, b in y.items() if b in (l['t'], '# ' + l['t'])), l['t'])
                now = y.get(old, l['t'])
                y[old] = now.replace(was, new, 1)
                break
        else:
            print('not found:', r)
    d[vol] = dict(sorted(x.items()))
    with open(HAND, 'w', encoding='utf8') as f:
        f.write(json.dumps(d, ensure_ascii=False, indent=1) + '\n')


if __name__ == '__main__':
    if sys.argv[1] == '--set':
        write(sys.argv[2])
    else:
        read(sys.argv[1], sys.argv[2:])
