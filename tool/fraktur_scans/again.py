"""Reads the worst pages a second time: again.py [least share of words that are in no dictionary and nowhere else]. Stained or curved pages lose words, or an edge, when one threshold
turns the whole page to black and white; here every part of the page has its own. The reading with more real words stays."""

import concurrent.futures
import glob
import gzip
import http.client
import io
import json
import os
import re
import subprocess
import sys
import time
import urllib.request

from PIL import Image

from hocr import WORK, data, parse

BAD, KNOWN, COUNT = set(data('bad', [])), data('known', {}), data('words', [{}])[0]


def words(s):
    """(words, those that no dictionary knows, those that are nowhere else)"""
    s = re.sub(r'[⸗¬=\-—]\s*\n(?=[a-zäöüß])', '', s.replace('ſ', 's'))
    w = [x for x in re.findall('[A-Za-zÄÖÜäöüß]+', s) if len(x) > 2]
    # a word that no volume has is not in the list of the unknown ones
    odd = [x for x in w if x not in COUNT or x in BAD and x not in KNOWN]
    return len(w), len(odd), sum(COUNT.get(x, 0) < 2 for x in odd)


def score(s):
    n, _, b = words(s)
    return n - 2 * b


def cut(L):
    """How many neighbouring lines begin or end neither at the margin nor below each other: there the page has lost an edge."""
    L = sorted((l for l in L if len(l['t']) > 14), key=lambda l: l['top'])
    if len(L) < 12:
        return 0
    a = sorted(l['left'] for l in L)[len(L) // 8]
    b = sorted(l['right'] for l in L)[-len(L) // 8 - 1]
    w = b - a
    left = right = 0
    for x, y in zip(L, L[1:]):
        if min(x['left'], y['left']) > a + 0.07 * w and abs(x['left'] - y['left']) > 0.012 * w and min(x['right'], y['right']) > b - 0.03 * w:
            left += 1
        if max(x['right'], y['right']) < b - 0.02 * w and abs(x['right'] - y['right']) > 0.012 * w and max(x['left'], y['left']) < a + 0.03 * w:
            right += 1
    return max(left, right)


def read(vol, page, old):
    url = f'https://archive.org/download/{vol}/{vol}_jp2.zip/{vol}_jp2%2F{vol}_{page}.jp2'
    for wait in (5, 20, 60, 0):
        try:
            with urllib.request.urlopen(urllib.request.Request(url, headers={'User-Agent': 'corpus-index/1.0'}), timeout=200) as r:
                im = Image.open(io.BytesIO(r.read())).convert('L')
            break
        except (OSError, http.client.HTTPException) as e:
            # some volumes have TIFF images only
            if getattr(e, 'code', 0) == 404 and 'jp2' in url:
                url = url.replace('jp2', 'tif')
                continue
            if not wait:
                return vol, page, str(e)
            time.sleep(wait)
    s = max(1, min(2, 3100 / im.height))
    im = im.resize((int(im.width * s), int(im.height * s)), Image.LANCZOS)
    p = f'{WORK}/again/{vol}_{page}'
    im.save(p + '.png', dpi=(300, 300))
    options = '--psm 3 -c thresholding_method=2 -c tessedit_create_txt=1 -c tessedit_create_hocr=1'.split()
    subprocess.run(
        ['nice', 'tesseract', p + '.png', p, '--tessdata-dir', f'{WORK}/tess', '-l', 'frak2021', *options],
        env={**os.environ, 'OMP_THREAD_LIMIT': '1'},
        capture_output=True,
    )
    os.remove(p + '.png')
    with open(p + '.txt', encoding='utf8') as f:
        new = f.read()
    if score(new) > score(old) + 3:
        o = f'{WORK}/ocr/{vol}/{page}'
        for end in ('.txt', '.hocr.gz'):
            os.replace(o + end, f'{p}.before{end}')
        with open(p + '.hocr', encoding='utf8') as f, gzip.open(o + '.hocr.gz', 'wt', encoding='utf8') as g:
            g.write(f.read())
        with open(o + '.txt', 'w', encoding='utf8') as f:
            f.write(new)
        # the places of the words are read anew
        if os.path.exists(places := f'{WORK}/pages/{vol}.json'):
            os.remove(places)
    os.remove(p + '.hocr')
    return vol, page, score(new) - score(old)


def main():
    least = float(sys.argv[1]) if sys.argv[1:] else 0.06
    os.makedirs(WORK + '/again', exist_ok=True)
    todo = []
    for f in sorted(glob.glob(WORK + '/ocr/*/*.txt')):
        if not os.path.exists(os.path.dirname(f) + '/done'):
            continue
        with open(f, encoding='utf8') as g:
            s = g.read()
        n, _, b = words(s)
        vol, page = f.split('/')[-2], os.path.basename(f)[:-4]
        if n >= 80 and (b / n >= least or cut(parse(f[:-4] + '.hocr.gz')[1]) > 1) and not os.path.exists(f'{WORK}/again/{vol}_{page}.txt'):
            todo.append((vol, page, s))
    # not where a line has been copied by hand
    with open(os.path.dirname(os.path.abspath(__file__)) + '/by_hand/lines.json', encoding='utf8') as g:
        lines = json.load(g)
    todo = [x for x in todo if x[1] not in lines.get(x[0], {})]
    print(len(todo), 'pages', flush=True)
    with concurrent.futures.ThreadPoolExecutor(2) as e:
        for r in e.map(lambda x: read(*x), todo):
            print(*r, flush=True)


if __name__ == '__main__':
    main()
