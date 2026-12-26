#!/usr/bin/env python3
"""Reads the Greek columns of the Patrologia Graeca from the pictures of the pages.

The Internet Archive read most volumes with Latin letters only, so that the Greek columns of its text are
illegible (`rov Kvplov`). Its word file (DjVu XML) still tells where their lines stand. This program cuts these lines
out of the pictures, reads them with a model for polytonic Greek, and puts the words in the place of the illegible
ones, so that `importColumns` can read the file like any other.

    dart run packages/folio_tools/tool/greek_lines.dart volume_djvu.xml > lines.jsonl
    python3 -I tool/read_greek.py volume_djvu.xml lines.jsonl <archive.org id> <folder with the model> out.xml.gz

The model is the "CLLG Polytonic Greek Model" (Karamolegkou, Angleraud, Sagot, Laurent, Smith, Gabay, Clérice; CC BY
4.0, https://doi.org/10.5281/zenodo.23999544), as `cllg.onnx` with its letters in `codec.json`; `--export` makes both from
the file of the model. Needs numpy, Pillow and openvino, for `--export` also torch, onnx, safetensors and kraken.

Pages that are read are kept in `<out>.pages/`, so that a run that was stopped goes on where it was.
"""
import concurrent.futures
import gzip
import html
import io
import json
import os
import re
import sys
import time
import unicodedata
import urllib.request

HEIGHT, PAD, CONTEXT, STEP = 96, 16, 56, 8


def middle(values):
    return sorted(values)[len(values) // 2]


def columns(lines):
    """Divides [lines] of a page, given as edges (left, top, right, bottom), into stretches that stand in one column."""
    out = []
    for line in lines:
        for column in out:
            left, right = min(l[0] for l in column[-6:]), max(l[2] for l in column[-6:])
            shared = min(right, line[2]) - max(left, line[0])
            if shared > .5 * (line[2] - line[0]) and right - left < 1.6 * max(line[2] - line[0], (right - left) * .7):
                column.append(line)
                break
        else:
            out.append([line])
    return out


def grid(lines, ink=None):
    """The rows of a page from what the Archive's program took for [lines]: pieces that stand side by side are one
    row, each row is as wide as those around it, and where one is missing between two others, [ink] says whether
    something stands there. Gives (left, middle, right, distance) of each row."""
    rows = []
    for column in columns(lines):
        column = sorted(column, key=lambda l: l[1] + l[3])
        centres = [(l[1] + l[3]) / 2 for l in column]
        steps = [b - a for a, b in zip(centres, centres[1:])]
        high = middle([l[3] - l[1] for l in column])
        steps = [s for s in steps if high * .7 < s < high * 2]
        step = middle(steps) if len(steps) > 3 else high * 1.15
        merged = []
        for line, y in zip(column, centres):
            if merged and y - merged[-1][1] < step * .5:
                last = merged[-1]
                merged[-1] = (min(last[0], line[0]), last[1], max(last[2], line[2]))
            else:
                merged.append((line[0], y, line[2]))
        whole = []
        for i, (left, y, right) in enumerate(merged):
            near = merged[max(0, i - 5):i + 6]
            # A page may lean, so only the rows around tell where a row begins and ends. One far out is a stain.
            lefts, rights = sorted(n[0] for n in near), sorted(n[2] for n in near)
            whole.append((min(left, lefts[len(lefts) // 4]), y, max(right, rights[-1 - len(rights) // 4])))
        for i, row in enumerate(whole):
            rows.append((*row, step))
            if i + 1 < len(whole) and ink:
                gap = whole[i + 1][1] - row[1]
                missing = round(gap / step) - 1
                for k in range(1, missing + 1 if missing < 4 else 0):
                    y = row[1] + gap * k / (missing + 1)
                    if ink(row[0], y - step * .3, row[2], y + step * .3):
                        rows.append((row[0], y, row[2], step))
    return rows


class Reader:
    def __init__(self, folder):
        import openvino
        # One line at a time, as many at once as there are processors: twice as fast as several lines together.
        streams = os.cpu_count() or 1
        self.model = openvino.Core().compile_model(os.path.join(folder, 'cllg.onnx'), 'CPU', {
            'NUM_STREAMS': str(streams), 'INFERENCE_NUM_THREADS': streams})
        self.queue = openvino.AsyncInferQueue(self.model, streams)
        self.queue.set_callback(self.done)
        with open(os.path.join(folder, 'codec.json'), encoding='utf8') as f:
            self.letters = {int(k): v for k, v in json.load(f).items()}

    def done(self, request, given):
        import numpy
        out, i, width = given
        scores = request.get_output_tensor(0).data[0, :max(1, (width + 2 * PAD) // STEP)]
        # How sure it is of each letter, as a part of one.
        sure = 1 / numpy.exp(scores - scores.max(1)[:, None]).sum(1)
        out[i] = self.words(scores.argmax(1), sure, width)

    def read(self, pictures):
        """The words of each of the [pictures] of a line, each with its beginning and end as parts of the width."""
        import numpy
        from PIL import Image
        out = [None] * len(pictures)
        for i, p in enumerate(pictures):
            width = max(16, round(p.width * HEIGHT / p.height))
            a = numpy.asarray(p.resize((width, HEIGHT), Image.LANCZOS), numpy.float32) / 255
            # Few different widths, since the model is prepared anew for each.
            x = numpy.zeros((1, 3, HEIGHT, (width + 2 * PAD + CONTEXT + 127) // 128 * 128), numpy.float32)
            x[0, :, :, PAD:PAD + width] = 1 - a
            self.queue.start_async({'x': x, 'l': numpy.array([width + 2 * PAD])}, (out, i, width))
        self.queue.wait_all()
        return out

    def words(self, best, sure, width):
        words, last, text, first, end, sum_ = [], 0, '', 0, 0, 0
        for at, letter in enumerate(list(best) + [0, -1]):
            sign = ' ' if letter == -1 else self.letters.get(int(letter), '') if letter and letter != last else ''
            last = letter
            if sign == ' ':
                # Print that shows through from the other side of the leaf is read as something, but not surely.
                if text and sum_ / len(text) > .55:
                    words.append((unicodedata.normalize('NFC', text), first, end))
                text, sum_ = '', 0
            elif sign:
                x = min(max((at * STEP - PAD) / width, 0), 1)
                if not text:
                    first = x
                text, end, sum_ = text + sign, min(x + STEP * 2 / width, 1), sum_ + sure[at]
        return words


def fetch(address):
    for attempt in range(6):
        try:
            request = urllib.request.Request(address, headers={'User-Agent': 'read-greek/1.0'})
            with urllib.request.urlopen(request, timeout=90) as r:
                return r.read()
        except Exception:
            if attempt == 5:
                raise
            time.sleep(4 * (attempt + 1))


def read_page(reader, picture, page):
    """The rows of a [page] of `greek_lines.dart`: edges, and words with their left and right edges."""
    import numpy
    from PIL import Image
    width, height, *lines = page
    image = Image.open(io.BytesIO(picture)).convert('L')
    scale = image.width / width
    pixels = numpy.asarray(image)
    dark = pixels.min() * .5 + numpy.median(pixels) * .5

    def ink(left, top, right, bottom):
        part = pixels[int(top * scale):int(bottom * scale), max(0, int(left * scale)):int(right * scale)]
        # A printed line covers between a tenth and a third of its strip; a stain or a rule does not.
        return part.size > 0 and .03 < (part < dark).mean() < .4

    def centred(row):
        """The [row] with its middle where the small letters stand: they are the darkest strip of a line."""
        left, y, right, step = row
        around = int(step * .75 * scale)
        top = int(y * scale) - around
        part = pixels[max(0, top):top + 2 * around, max(0, int(left * scale)):int(right * scale)] < dark
        if part.shape[0] < 2 * around or not part.any():
            return row
        width = max(3, int(step * .36 * scale))
        sums = numpy.convolve(part.sum(1).astype(float), numpy.ones(width), 'valid')
        at = numpy.arange(len(sums)) + width / 2 - around
        # Near where it was thought to be, or it is the next line.
        sums = numpy.where(abs(at) < step * .33 * scale, sums, 0)
        return left, y + at[sums.argmax()] / scale, right, step

    rows = [centred(r) for r in grid(lines, ink)]
    pictures = [
        image.crop((
            max(0, int((left - step * .2) * scale)), int((y - step * .625) * scale),
            min(image.width, int((right + step * .2) * scale)), int((y + step * .625) * scale),
        )) for left, y, right, step in rows
    ]
    out = []
    for (left, y, right, step), words in zip(rows, reader.read(pictures)):
        left, right = left - step * .2, right + step * .2
        out.append([
            [round(left), round(y - step * .5), round(right), round(y + step * .5)],
            [[w, round(left + a * (right - left)), round(left + b * (right - left))] for w, a, b in words],
        ])
    return out


def greek(words):
    text = ''.join(w[0] for w in words)
    return len(re.findall('[\u0370-\u03ff\u1f00-\u1fff]', text)) > len(re.findall('[A-Za-z]', text))


def replace(xml, pages):
    """The word file with the rows of [pages] in the place of the words that stand there in it."""
    starts = [m.start() for m in re.finditer('<OBJECT ', xml)] + [len(xml)]
    word = re.compile(r'<WORD coords="(-?\d+),(-?\d+),(-?\d+),(-?\d+)[^>]*>[^<]*</WORD>')
    out = [xml[:starts[0]]]
    for i, (a, b) in enumerate(zip(starts, starts[1:])):
        # A line across both columns, or a heading, may be Latin after all; that the Archive has read.
        part, rows = xml[a:b], [r for r in pages.get(i, []) if greek(r[1])]
        if rows:
            boxes = [r[0] for r in rows]

            def keep(m):
                x, y = (int(m[1]) + int(m[3])) / 2, (int(m[2]) + int(m[4])) / 2
                return '' if any(l < x < r and t < y < o for l, t, r, o in boxes) else m[0]

            part = word.sub(keep, part)
            lines = []
            for (left, top, right, bottom), words in rows:
                y, half = (top + bottom) / 2, (bottom - top) * .36
                lines.append('<LINE>' + ''.join(
                    f'<WORD coords="{l},{round(y + half)},{r},{round(y - half)}">{html.escape(w)}</WORD>'
                    for w, l, r in words) + '</LINE>\n')
            end = part.rfind('</OBJECT>')
            part = part[:end] + ''.join(lines) + part[end:]
        out.append(part)
    return ''.join(out)


def main(xml, lines, item, model, out):
    with open(lines, encoding='utf8') as f:
        pages = [json.loads(l) for l in f if l.startswith('[')]
    kept = out + '.pages'
    os.makedirs(kept, exist_ok=True)
    wanted = [i for i, p in enumerate(pages) if len(p) > 5]
    left = [i for i in wanted if not os.path.exists(f'{kept}/{i}.json')]
    reader, start, read = Reader(model), time.time(), 0
    address = 'https://archive.org/download/{}/page/n{}_w2400.jpg'
    with concurrent.futures.ThreadPoolExecutor(6) as pool:
        # Only some pictures ahead, or they fill the memory.
        ahead, queue = iter(left), []
        while True:
            while len(queue) < 18 and (i := next(ahead, None)) is not None:
                queue.append((i, pool.submit(fetch, address.format(item, i))))
            if not queue:
                break
            i, picture = queue.pop(0)
            rows = read_page(reader, picture.result(), pages[i])
            with open(f'{kept}/{i}.part', 'w', encoding='utf8') as f:
                json.dump(rows, f, ensure_ascii=False)
            os.rename(f'{kept}/{i}.part', f'{kept}/{i}.json')
            read += len(rows)
    done = {}
    for i in wanted:
        with open(f'{kept}/{i}.json', encoding='utf8') as f:
            done[i] = json.load(f)
    with open(xml, encoding='utf8') as f:
        made = replace(f.read(), done)
    with gzip.open(out + '.part', 'wt', encoding='utf8') as f:
        f.write(made)
    os.rename(out + '.part', out)
    print(f'{item}: {len(wanted)} pages, {sum(map(len, done.values()))} rows, {read} of them now, '
          f'{round(time.time() - start)} s')


def export(source, folder):
    """Makes `cllg.onnx` and `codec.json` from the file of the model."""
    import importlib
    import struct
    import types
    import kraken
    import torch
    import torch.nn.functional as functional
    from safetensors.torch import load_file
    # The network alone, without what kraken needs for training.
    package = types.ModuleType('ppocr')
    package.__path__ = [os.path.join(os.path.dirname(kraken.__file__), 'lib', 'ppocr')]
    sys.modules['ppocr'] = package
    network = importlib.import_module('ppocr.network')
    with open(source, 'rb') as f:
        size = struct.unpack('<Q', f.read(8))[0]
        about = json.loads(json.loads(f.read(size))['__metadata__']['kraken_meta'])
    key, meta = next(iter(about.items()))
    model = network.build_recognizer(meta['variant'], num_classes=meta['num_classes'])
    model.load_state_dict({
        k[len(key) + 4:]: v for k, v in load_file(source).items() if k.startswith(key + '.nn.')
    })
    model.eval()

    class Fixed:
        """The height is always the same, but the exporter cannot know."""
        def __getattr__(self, name):
            return getattr(functional, name)

        def avg_pool2d(self, x, kernel_size):
            return functional.avg_pool2d(x, tuple(int(k) for k in kernel_size))

    importlib.import_module('ppocr.backbone').F = Fixed()

    class Lines(torch.nn.Module):
        def __init__(self):
            super().__init__()
            self.model = model

        def forward(self, x, lengths):
            seen = self.model.backbone(x, lengths)
            mask = torch.arange(seen.shape[3])[None, :] < (lengths // STEP).clamp(min=1)[:, None]
            return self.model.head(self.model.neck(seen, mask))

    torch.onnx.export(
        Lines().eval(), (torch.randn(2, 3, HEIGHT, 1200), torch.tensor([1100, 1000])),
        os.path.join(folder, 'cllg.onnx'), input_names=['x', 'l'], output_names=['y'],
        dynamic_axes={'x': {0: 'b', 3: 'w'}, 'l': {0: 'b'}, 'y': {0: 'b', 1: 't'}}, dynamo=False, opset_version=17)
    with open(os.path.join(folder, 'codec.json'), 'w', encoding='utf8') as f:
        json.dump({v[0]: k for k, v in meta['codec'].items()}, f, ensure_ascii=False)


if __name__ == '__main__':
    if sys.argv[1:2] == ['--export']:
        export(*sys.argv[2:])
    else:
        main(*sys.argv[1:])
