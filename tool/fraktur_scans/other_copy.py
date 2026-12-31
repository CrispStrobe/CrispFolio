"""Pages that a scan lacks, from another copy of the same print: other_copy.py VOLUME COPY FIRST LAST PAGE. The images FIRST to LAST of COPY are read
and take the places PAGE, PAGE + 1 … in VOLUME; what stood there goes to old_pages/."""

import gzip
import os
import subprocess
import sys

from PIL import Image

from hocr import WORK


def main():
    vol, copy = sys.argv[1:3]
    first, last, page = map(int, sys.argv[3:])
    os.chdir(WORK)
    os.makedirs('old_pages', exist_ok=True)
    os.makedirs('copy', exist_ok=True)
    for n in range(first, last + 1):
        p, o = f'copy/{copy}_{n:04d}', f'ocr/{vol}/{page + n - first:04d}'
        if not os.path.exists(p + '.jp2'):
            url = f'https://archive.org/download/{copy}/{copy}_jp2.zip/{copy}_jp2%2F{copy}_{n:04d}.jp2'
            subprocess.run(['curl', '-sfL', '--retry', '4', '-A', 'corpus-index/1.0', '-o', p + '.jp2', url], check=True)
        im = Image.open(p + '.jp2').convert('L')
        s = max(1, min(2, 3100 / im.height))
        im.resize((int(im.width * s), int(im.height * s)), Image.LANCZOS).save(p + '.png', dpi=(300, 300))
        options = '--psm 3 -c thresholding_method=2 -c tessedit_create_txt=1 -c tessedit_create_hocr=1'.split()
        subprocess.run(['tesseract', p + '.png', p, '--tessdata-dir', 'tess', '-l', 'frak2021', *options], capture_output=True, check=True)
        os.remove(p + '.png')
        for end in ('.txt', '.hocr.gz'):
            old = f'old_pages/{vol}_{os.path.basename(o)}{end}'
            if os.path.exists(o + end) and not os.path.exists(old):
                os.replace(o + end, old)
        with open(p + '.hocr', encoding='utf8') as f, gzip.open(o + '.hocr.gz', 'wt', encoding='utf8') as g:
            g.write(f.read())
        os.replace(p + '.txt', o + '.txt')
        os.remove(p + '.hocr')
        print(n, o, flush=True)
    # the places of the words are read anew
    if os.path.exists(places := f'pages/{vol}.json'):
        os.remove(places)


if __name__ == '__main__':
    main()
