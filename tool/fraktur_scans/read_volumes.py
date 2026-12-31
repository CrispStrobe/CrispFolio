"""Reads whole volumes of the Internet Archive: page images -> tesseract (frak2021) -> text and hOCR, one folder a volume."""

import zipfile, io, subprocess, sys, os, time, gzip, json, tempfile, concurrent.futures as c
from PIL import Image
from hocr import WORK

os.chdir(WORK)
END = time.time() + float(sys.argv[1])
MODEL = os.environ.get('MODEL', 'frak2021')  # `deu` of tessdata_best for books in roman type


def page(z, name, p):
    im = Image.open(io.BytesIO(zipfile.ZipFile(z).read(name))).convert('L')
    s = max(1, min(2, 3100 / im.height))
    im = im.resize((int(im.width * s), int(im.height * s)), Image.LANCZOS)
    im.save(p + '.png', dpi=(300, 300))
    subprocess.run(
        [
            'nice',
            'tesseract',
            p + '.png',
            p + '.part',
            '--tessdata-dir',
            'tess',
            '-l',
            MODEL,
            '--psm',
            '3',
            '-c',
            'tessedit_create_txt=1',
            '-c',
            'tessedit_create_hocr=1',
        ],
        env={**os.environ, 'OMP_THREAD_LIMIT': '1'},
        capture_output=True,
    )
    os.remove(p + '.png')
    if os.path.exists(p + '.part.hocr'):
        gzip.open(p + '.hocr.gz', 'wt', encoding='utf8').write(open(p + '.part.hocr', encoding='utf8').read())
        os.remove(p + '.part.hocr')
        os.rename(p + '.part.txt', p + '.txt')


def draw(pdf, volume):
    """Makes of a PDF an archive of page images, named like those of the Internet Archive."""
    with tempfile.TemporaryDirectory(dir='.') as t:
        subprocess.run(['pdftoppm', '-r', '600', '-gray', '-tiff', '-tiffcompression', 'lzw', pdf, t + '/p'], check=True, capture_output=True)
        with zipfile.ZipFile(pdf + 'z', 'w') as out:
            for n in sorted(os.listdir(t)):
                out.write(f'{t}/{n}', f"{volume}_tif/{volume}_{int(n[2:-4]):04d}.tif")
    os.replace(pdf + 'z', pdf)


for v in sys.argv[2:] or open('order.txt').read().split():
    o = f'ocr/{v}'
    z = f'zip/{v}.zip'
    if os.path.exists(o + '/done'):
        continue
    if time.time() > END:
        break
    os.makedirs(o, exist_ok=True)
    t = time.time()
    if not os.path.exists(z):
        load = ['curl', '-sSLf', '--retry', '3', '-m', '2400', '-A', 'corpus-index/1.0', '-o', z + '.t', f'https://archive.org/download/{v}/{v}']
        r = subprocess.run([*load[:-1], load[-1] + '_jp2.zip'], capture_output=True, text=True)
        if r.returncode:
            # Books of Google have no JP2 images, and their TIFF images are often tiny or lack the grey strips at the edge of
            # the page, which the PDF lays over the black and white image: the pages are drawn from the PDF.
            r = subprocess.run([*load[:-1], load[-1] + '.pdf'], capture_output=True, text=True)
            if r.returncode:
                print(v, 'no images', r.stderr[-120:], flush=True)
                continue
            draw(z + '.t', v)
        os.rename(z + '.t', z)
    names = sorted(n for n in zipfile.ZipFile(z).namelist() if n.endswith(('.jp2', '.tif')))
    todo = [(n, f"{o}/{n.rsplit('_',1)[1][:-4]}") for n in names]
    todo = [(n, p) for n, p in todo if not os.path.exists(p + '.txt')]
    with c.ThreadPoolExecutor(4) as e:
        list(e.map(lambda x: page(z, *x) if time.time() < END + 600 else None, todo))
    if all(os.path.exists(f"{o}/{n.rsplit('_',1)[1][:-4]}.txt") for n in names):
        open(o + '/done', 'w').close()
        os.remove(z)
    print(v, len(names), 'pages', round(time.time() - t), 's', flush=True)
print('end', flush=True)
