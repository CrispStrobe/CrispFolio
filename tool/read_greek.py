#!/usr/bin/env python3
"""Reads the Greek columns of the Patrologia Graeca from the pictures of the pages.

The Internet Archive read most volumes with Latin letters only, so that the Greek columns of its text are
illegible (`rov Kvplov`). Its word file (DjVu XML) still tells where their lines stand. This program cuts these lines
out of the pictures and reads them with a model for polytonic Greek. docs/GREEK_OCR.md tells how to run it on Kaggle,
Colab or a Mac.

    python3 tool/read_greek.py --out greek                     every volume of tool/greek/volumes.json
    python3 tool/read_greek.py --out greek 15 10               these volumes
    python3 tool/read_greek.py --out greek --share 2/3         the second third of them
    python3 tool/read_greek.py --out greek --check             only whether this machine reads well, and how fast

The rows of a volume go to `<out>/<volume>.rows.jsonl`, page by page, so that a run that was stopped goes on where it was;
a finished volume is `<volume>.rows.jsonl.gz`. This puts the finished ones into the word files of their scans, in the place of
the illegible words, so that `importColumns` can read them like any other, and lists them in `tool/corrected_works.json`:

    python3 tool/read_greek.py --out greek --packs sources

The model is the "CLLG Polytonic Greek Model" (Karamolegkou, Angleraud, Sagot, Laurent, Smith, Gabay, Clérice; CC BY
4.0, https://doi.org/10.5281/zenodo.23999544). It is downloaded at the first run. Needs numpy, Pillow, torch, safetensors
and kraken (`pip install --no-deps kraken`, only for the shape of the network); without a graphics card openvino and
onnx make it faster. The places of the lines are found by `folio_tools/tool/greek_lines.dart`; if there is no Dart, it is downloaded.
"""
import argparse
import concurrent.futures
import difflib
import glob
import gzip
import hashlib
import html
import importlib.util
import io
import json
import os
import platform
import re
import shutil
import subprocess
import sys
import tempfile
import time
import unicodedata
import urllib.request
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
MODEL = 'https://zenodo.org/api/records/23999544/files/CLLG%20-%203.safetensors/content'
MODEL_MD5 = '71908e318598a1112eee8084f08e379c'
DART = 'https://storage.googleapis.com/dart-archive/channels/stable/release/3.14.5/sdk/dartsdk-{}-release.zip'
PICTURE = 'https://archive.org/download/{}/page/n{}_w2400.jpg'
HEIGHT, PAD, CONTEXT, STEP = 96, 16, 56, 8
# Accents, breathings and the other signs that stand on a letter.
MARKS = ''.join(map(chr, range(0x300, 0x370)))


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


def strip(picture):
    """The [picture] of a line as the model wants it: as high as those it learned from, black and white exchanged."""
    import numpy
    from PIL import Image
    width = max(16, round(picture.width * HEIGHT / picture.height))
    return 255 - numpy.asarray(picture.resize((width, HEIGHT), Image.LANCZOS), numpy.uint8)


class Reader:
    """Reads strips. Each word has its beginning and its end as parts of the width."""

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


class OnProcessor(Reader):
    def __init__(self, folder):
        import openvino
        if not os.path.exists(folder + '/cllg.onnx'):
            export(folder)
        _, self.letters = network(folder)
        # One line at a time, as many at once as there are processors: twice as fast as several lines together.
        streams = os.cpu_count() or 1
        model = openvino.Core().compile_model(folder + '/cllg.onnx', 'CPU', {
            'NUM_STREAMS': str(streams), 'INFERENCE_NUM_THREADS': streams})
        self.queue = openvino.AsyncInferQueue(model, streams)
        self.queue.set_callback(self.done)

    def done(self, request, given):
        import numpy
        out, i, width = given
        scores = request.get_output_tensor(0).data[0, :max(1, (width + 2 * PAD) // STEP)]
        # How sure it is of each letter, as a part of one.
        sure = 1 / numpy.exp(scores - scores.max(1)[:, None]).sum(1)
        out[i] = self.words(scores.argmax(1), sure, width)

    def read(self, strips):
        import numpy
        out = [None] * len(strips)
        for i, a in enumerate(strips):
            width = a.shape[1]
            # Few different widths, since the model is prepared anew for each.
            x = numpy.zeros((1, 3, HEIGHT, (width + 2 * PAD + CONTEXT + 127) // 128 * 128), numpy.float32)
            x[0, :, :, PAD:PAD + width] = a / numpy.float32(255)
            self.queue.start_async({'x': x, 'l': numpy.array([width + 2 * PAD])}, (out, i, width))
        self.queue.wait_all()
        return out


class OnCard(Reader):
    """With torch, on a graphics card (`cuda`), the one of an Apple chip (`mps`) or without any (`cpu`)."""

    def __init__(self, folder, device):
        import torch
        model, self.letters = network(folder)
        self.torch, self.device, self.model = torch, device, model.to(device)
        self.most = 48 if device == 'cuda' else 12

    def read(self, strips):
        torch = self.torch
        out = [None] * len(strips)
        order = sorted(range(len(strips)), key=lambda i: strips[i].shape[1])
        for k in range(0, len(order), self.most):
            part = order[k:k + self.most]
            widths = [strips[i].shape[1] for i in part]
            x = torch.zeros(len(part), 1, HEIGHT, (max(widths) + 2 * PAD + CONTEXT + 127) // 128 * 128, dtype=torch.uint8)
            for n, i in enumerate(part):
                x[n, 0, :, PAD:PAD + widths[n]] = torch.from_numpy(strips[i].copy())
            lengths = torch.tensor([w + 2 * PAD for w in widths], device=self.device)
            x = x.to(self.device).float().div(255).expand(-1, 3, -1, -1)
            with torch.inference_mode(), torch.autocast(self.device, torch.float16, enabled=self.device == 'cuda'):
                scores = self.model(x, lengths)
            scores = scores.float()
            top = scores.max(2)
            sure = torch.exp(top.values - torch.logsumexp(scores, 2)).cpu().numpy()
            best = top.indices.cpu().numpy()
            for n, i in enumerate(part):
                steps = max(1, (widths[n] + 2 * PAD) // STEP)
                out[i] = self.words(best[n, :steps], sure[n, :steps], widths[n])
        return out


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


def cut(picture, page):
    """The rows of a [page] of `greek_lines.dart` and the strips of its [picture] where they stand."""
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
    return rows, [
        strip(image.crop((
            max(0, int((left - step * .2) * scale)), int((y - step * .625) * scale),
            min(image.width, int((right + step * .2) * scale)), int((y + step * .625) * scale),
        ))) for left, y, right, step in rows
    ]


def placed(rows, words):
    """The [words] that were read in each of the [rows], with their left and right edges, and the edges of the row."""
    out = []
    for (left, y, right, step), row in zip(rows, words):
        left, right = left - step * .2, right + step * .2
        out.append([
            [round(left), round(y - step * .5), round(right), round(y + step * .5)],
            [[w, round(left + a * (right - left)), round(left + b * (right - left))] for w, a, b in row],
        ])
    return out


def greek(words):
    text = ''.join(w[0] for w in words)
    return len(re.findall('[\u0370-\u03ff\u1f00-\u1fff]', text)) > len(re.findall('[A-Za-z]', text))


# Latin letters that look like Greek ones in print.
ALIKE = str.maketrans('ABEZHIKMNOPTYXaikopuvx', 'ΑΒΕΖΗΙΚΜΝΟΡΤΥΧαικορυνχ')


def in_greek(word):
    """A mostly Greek [word] with its Latin letters in Greek, if all of them look like Greek ones: Bαβυλών is Βαβυλών."""
    if not re.search('[A-Za-z]', word) or not greek([[word]]):
        return word
    made = word.translate(ALIKE)
    return word if re.search('[A-Za-z]', made) else unicodedata.normalize('NFC', made)


def accented(word):
    return any(c in '\u0300\u0301\u0342' for c in unicodedata.normalize('NFD', word))


def cleaned(rows):
    """The [rows] of a page without what the reading adds. Where a broken word goes on, that is often its accent again, by
    itself or on a vowel: `λέ-` `έγομεν` for λέγομεν. And a line is there twice if two strips hold it."""
    out = []
    for box, words in rows:
        words = [[bare, l, r] for w, l, r in words if (bare := w.lstrip(MARKS))]
        if not words:
            continue
        if out and out[-1][1][-1][0].endswith('-') and accented(out[-1][1][-1][0]):
            first = unicodedata.normalize('NFD', words[0][0])
            rest = first[1:].lstrip(MARKS)
            if first[0] in 'αεηιουω' and rest and accented(first[:len(first) - len(rest)]):
                words[0][0] = unicodedata.normalize('NFC', rest)
        text = ' '.join(w[0] for w in words)
        for k in range(len(out) - 1, max(-1, len(out) - 40), -1):
            other, there = out[k]
            wide = min(box[2], other[2]) - max(box[0], other[0])
            apart = abs(box[1] + box[3] - other[1] - other[3]) / (box[3] - box[1])
            if apart < 1 and wide > .5 * min(box[2] - box[0], other[2] - other[0]):
                twin = ' '.join(w[0] for w in there)
                if difflib.SequenceMatcher(None, text, twin, autojunk=False).ratio() > .6:
                    if len(text) > len(twin):
                        out[k] = [box, words]
                    break
        else:
            out.append([box, words])
    return out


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
            for (left, top, right, bottom), words in cleaned(rows):
                y, half = (top + bottom) / 2, (bottom - top) * .36
                lines.append('<LINE>' + ''.join(
                    f'<WORD coords="{l},{round(y + half)},{r},{round(y - half)}">{html.escape(in_greek(w))}</WORD>'
                    for w, l, r in words) + '</LINE>\n')
            end = part.rfind('</OBJECT>')
            part = part[:end] + ''.join(lines) + part[end:]
        out.append(part)
    return ''.join(out)


# The model and the program that finds the lines


def kept(address, path, md5=None):
    """The file at [address], downloaded to [path] unless it is there."""
    if not os.path.exists(path):
        data = fetch(address)
        if md5 and hashlib.md5(data).hexdigest() != md5:
            raise SystemExit(f'{address} is not the file that this program knows')
        with open(path + '.part', 'wb') as f:
            f.write(data)
        os.replace(path + '.part', path)
    return path


def network(folder):
    """The model with its weights, and its letters by their numbers."""
    import struct
    import types
    import torch
    from safetensors.torch import load_file
    if 'ppocr' not in sys.modules:
        # The network alone, without what kraken needs for training.
        found = importlib.util.find_spec('kraken')
        if not found:
            raise SystemExit('kraken is missing: pip install --no-deps kraken')
        package = types.ModuleType('ppocr')
        package.__path__ = [os.path.join(list(found.submodule_search_locations)[0], 'lib', 'ppocr')]
        sys.modules['ppocr'] = package
        functional = torch.nn.functional

        class Fixed:
            """The height is always the same, but the exporter cannot know."""
            def __getattr__(self, name):
                return getattr(functional, name)

            def avg_pool2d(self, x, kernel_size):
                return functional.avg_pool2d(x, tuple(int(k) for k in kernel_size))

        importlib.import_module('ppocr.backbone').F = Fixed()
    source = kept(MODEL, folder + '/cllg.safetensors', MODEL_MD5)
    with open(source, 'rb') as f:
        size = struct.unpack('<Q', f.read(8))[0]
        about = json.loads(json.loads(f.read(size))['__metadata__']['kraken_meta'])
    key, meta = next(iter(about.items()))
    model = importlib.import_module('ppocr.network').build_recognizer(meta['variant'], num_classes=meta['num_classes'])
    model.load_state_dict({
        k[len(key) + 4:]: v for k, v in load_file(source).items() if k.startswith(key + '.nn.')
    })

    class Lines(torch.nn.Module):
        def __init__(self):
            super().__init__()
            self.model = model

        def forward(self, x, lengths):
            seen = self.model.backbone(x, lengths)
            mask = torch.arange(seen.shape[3], device=x.device)[None, :] < (lengths // STEP).clamp(min=1)[:, None]
            return self.model.head(self.model.neck(seen, mask))

    return Lines().eval(), {v[0]: k for k, v in meta['codec'].items()}


def export(folder):
    """Makes `cllg.onnx`, which openvino reads."""
    import torch
    model, _ = network(folder)
    torch.onnx.export(
        model, (torch.randn(2, 3, HEIGHT, 1200), torch.tensor([1100, 1000])),
        folder + '/cllg.onnx.part', input_names=['x', 'l'], output_names=['y'],
        dynamic_axes={'x': {0: 'b', 3: 'w'}, 'l': {0: 'b'}, 'y': {0: 'b', 1: 't'}}, dynamo=False, opset_version=17)
    os.replace(folder + '/cllg.onnx.part', folder + '/cllg.onnx')


def line_finder(folder):
    """`greek_lines.dart` as a program."""
    program = folder + '/greek_lines'
    if os.path.exists(program):
        return program
    root = os.path.dirname(HERE)
    dart = shutil.which('dart')
    if not dart or 'pub get' not in subprocess.run([dart, 'help', 'pub'], capture_output=True, text=True).stdout:
        dart = folder + '/dart-sdk/bin/dart'
        if not os.path.exists(dart):
            system = 'macos' if sys.platform == 'darwin' else 'linux'
            chip = 'arm64' if platform.machine() in ('arm64', 'aarch64') else 'x64'
            print('Downloading Dart …', flush=True)
            with zipfile.ZipFile(io.BytesIO(fetch(DART.format(f'{system}-{chip}')))) as z:
                for i in z.infolist():
                    path = z.extract(i, folder)
                    if not i.is_dir():
                        os.chmod(path, i.external_attr >> 16 or 0o644)
    subprocess.run([dart, 'pub', 'get'], cwd=root, check=True, stdout=subprocess.DEVNULL)
    subprocess.run([dart, 'compile', 'exe', 'packages/folio_tools/tool/greek_lines.dart', '-o', program], cwd=root,
                   check=True, stdout=subprocess.DEVNULL)
    return program


# Whether a machine reads well


def differing(a, b):
    """How many letters have to be changed to make [b] of [a]."""
    row = list(range(len(b) + 1))
    for i, x in enumerate(a, 1):
        last, row[0] = row[0], i
        for j, y in enumerate(b, 1):
            last, row[j] = row[j], min(row[j] + 1, row[j - 1] + 1, last + (x != y))
    return row[-1]


def text_of(rows):
    return '\n'.join(' '.join(w[0] for w in words) for words in rows)


def checked(name, make):
    """The reader and its lines in a second, if it reads a page as it was read before."""
    with open(HERE + '/greek/check.json', encoding='utf8') as f:
        known = json.load(f)
    _, strips = cut(fetch(PICTURE.format(known['scan'], known['page'])), known['lines'])
    try:
        reader = make()
        reader.read(strips)
        start = time.time()
        rows = reader.read(strips)
        speed = len(strips) / (time.time() - start)
    except Exception as x:
        print(f'{name}: does not work here ({type(x).__name__}: {str(x)[:200]})', flush=True)
        return None
    right = '\n'.join(known['text'])
    wrong = sum(differing(a, b) for a, b in zip(text_of(rows).split('\n'), known['text']))
    print(f'{name}: {speed:.0f} lines a second, {wrong} of {len(right)} letters read otherwise than before', flush=True)
    return (reader, speed) if len(rows) == len(known['text']) and wrong < len(right) * .01 else None


def best_reader(wanted, folder):
    makers = {
        'openvino': lambda: OnProcessor(folder),
        **{d: lambda d=d: OnCard(folder, d) for d in ('cuda', 'mps', 'cpu')},
    }
    good = []
    if wanted != 'auto':
        good = [checked(wanted, makers[wanted])]
    else:
        import torch
        if torch.cuda.is_available():
            good = [checked('cuda', makers['cuda'])]
        # An old card may be unknown to torch. An Apple chip may be faster with or without its graphics card.
        if not any(good):
            names = ['mps'] if torch.backends.mps.is_available() else []
            names.append('openvino' if importlib.util.find_spec('openvino') else 'cpu')
            good = [checked(n, makers[n]) for n in names]
    good = [r for r in good if r]
    if not good:
        raise SystemExit('No way of reading gives the right words on this machine.')
    return max(good, key=lambda r: r[1])


# The volumes


class Rows:
    """The rows of a volume that are read so far, in a file to which each page is added."""

    def __init__(self, folder, volume):
        self.path = f'{folder}/{volume}.rows.jsonl'
        self.pages = {}
        whole = self.path + '.gz'
        self.finished = os.path.exists(whole)
        if self.finished or os.path.exists(self.path):
            self.pages, end = read_rows(whole if self.finished else self.path)
            if not self.finished:
                # A run that was stopped may have left half a page.
                os.truncate(self.path, end)

    def add(self, page, rows):
        self.pages[page] = rows
        with open(self.path, 'a', encoding='utf8') as f:
            f.write(json.dumps([page, rows], ensure_ascii=False, separators=(',', ':')) + '\n')

    def finish(self):
        with open(self.path, 'rb') as f, gzip.open(self.path + '.gz.part', 'wb', 9) as out:
            shutil.copyfileobj(f, out)
        os.replace(self.path + '.gz.part', self.path + '.gz')
        os.remove(self.path)
        self.finished = True


def read_rows(path):
    """The pages in the file at [path], and how many of its bytes are whole lines."""
    pages, end = {}, 0
    with (gzip.open if path.endswith('.gz') else open)(path, 'rb') as f:
        for line in f:
            if not line.endswith(b'\n'):
                break
            page, rows = json.loads(line)
            pages[page] = rows
            end += len(line)
    return pages, end


def bring(earlier, out, volumes):
    """Copies what earlier runs have read of the [volumes] from the folder [earlier] to [out], if it is more than what is
    there."""
    for path in glob.glob(earlier + '/**/*.rows.jsonl*', recursive=True):
        name = os.path.basename(path)
        volume = re.fullmatch(r'(\d+)\.rows\.jsonl(\.gz)?', name)
        if not volume or int(volume[1]) not in volumes:
            continue
        have = Rows(out, volume[1])
        if not have.finished and (name.endswith('.gz') or len(read_rows(path)[0]) > len(have.pages)):
            shutil.copy(path, f'{out}/{name}')
            print(f'{name} taken from {earlier}', flush=True)


class Shared:
    """A dataset at Hugging Face through which several machines know what is read already."""

    def __init__(self, name, out):
        from huggingface_hub import HfApi
        self.api, self.name, self.out = HfApi(), name, out
        self.api.create_repo(name, repo_type='dataset', private=True, exist_ok=True)

    def take(self, volume):
        """Whether [volume] is finished there. A beginning is taken over."""
        files = set(self.api.list_repo_files(self.name, repo_type='dataset'))
        if f'{volume}.rows.jsonl.gz' in files:
            return True
        if f'{volume}.rows.jsonl' in files:
            with tempfile.TemporaryDirectory() as t:
                self.api.hf_hub_download(self.name, f'{volume}.rows.jsonl', repo_type='dataset', local_dir=t)
                bring(t, self.out, [volume])
        return False

    def give(self, path):
        name = os.path.basename(path)
        self.api.upload_file(path_or_fileobj=path, path_in_repo=name, repo_id=self.name, repo_type='dataset')


def read_volume(reader, work, rows, program, until, shared):
    """Reads the pages of a volume that are not among the [rows] yet. Whether it came to the end."""
    scan = work['scan']
    with tempfile.TemporaryDirectory() as t:
        xml = kept(f'https://archive.org/download/{scan}/{scan}_djvu.xml', t + '/volume.xml')
        found = subprocess.run([program, xml], capture_output=True, text=True, check=True).stdout
    pages = [json.loads(l) for l in found.splitlines() if l.startswith('[')]
    left = [i for i, p in enumerate(pages) if len(p) > 5 and i not in rows.pages]
    total, start, done = len(left), time.time(), 0
    with concurrent.futures.ThreadPoolExecutor(6) as pool:
        # Only some pictures ahead, or they fill the memory.
        ahead, queue = iter(left), []
        while True:
            while len(queue) < 18 and (i := next(ahead, None)) is not None:
                queue.append((i, pool.submit(lambda i=i: cut(fetch(PICTURE.format(scan, i)), pages[i]))))
            if not queue:
                return True
            if time.time() > until:
                for _, waiting in queue:
                    waiting.cancel()
                return False
            i, waiting = queue.pop(0)
            strips, pictures = waiting.result()
            rows.add(i, placed(strips, reader.read(pictures)))
            done += 1
            if done % 50 == 0 or done == total:
                spent = time.time() - start
                print(f"  {done} of {total} pages, {spent / 60:.0f} min, about {spent / done * (total - done) / 60:.0f} more",
                      flush=True)
            if shared and done % 200 == 0 and done < total:
                shared.give(rows.path)


def packs(out, sources):
    """Makes the source `<id>.txt.gz` of each finished volume in [out] for `corrected.dart`, and lists the volume."""
    os.makedirs(sources, exist_ok=True)
    path = HERE + '/corrected_works.json'
    with open(path, encoding='utf8') as f:
        listed = json.load(f)
    for rows in sorted(glob.glob(out + '/*.rows.jsonl.gz')):
        volume = os.path.basename(rows).removesuffix('.rows.jsonl.gz')
        id = f'migne-graeca.{volume}.grc'
        latin = listed['works'][f'migne-graeca.{volume}']
        if latin['legible'] == 'grc':
            # There the Archive read the Greek, only not well.
            id = id[:-4]
        made = f'{sources}/{id}.txt.gz'
        if not os.path.exists(made):
            with gzip.open(made + '.part', 'wt', encoding='utf8') as f:
                f.write(replace(fetch(latin['from']).decode('utf8'), read_rows(rows)[0]))
            os.replace(made + '.part', made)
        listed['works'].setdefault(id, {
            'scan': latin['scan'], 'from': latin['from'], 'columns': latin['columns'], 'bytes': 0, 'legible': 'grc',
        })['read'] = 'tool/read_greek.py'
        print(id, flush=True)
    with open(path, 'w', encoding='utf8') as f:
        json.dump(listed, f, ensure_ascii=False, indent=1)


def main():
    p = argparse.ArgumentParser(description='Reads the Greek of the Patrologia Graeca from the pictures of its pages.')
    p.add_argument('volumes', nargs='*', type=int, help='numbers of volumes, all if there are none')
    p.add_argument('--out', default='greek', help='folder for the rows')
    p.add_argument('--model', help='folder for the model and Dart, <out>/model if not given')
    p.add_argument('--share', default='1/1', help='2/3 for the second of three machines')
    p.add_argument('--hours', type=float, default=1e4, help='stop after so many hours')
    p.add_argument('--engine', default='auto', choices=['auto', 'cuda', 'mps', 'openvino', 'cpu'])
    p.add_argument('--earlier', help='folder with the rows of earlier runs')
    p.add_argument('--dataset', help='private dataset at Hugging Face through which machines share what is read')
    p.add_argument('--check', action='store_true', help='only see how well and how fast this machine reads')
    p.add_argument('--packs', metavar='SOURCES', help='make the sources of the packs from the finished volumes')
    a = p.parse_args()
    if a.packs:
        return packs(a.out, a.packs)
    until = time.time() + a.hours * 3600
    model = a.model or a.out + '/model'
    os.makedirs(a.out, exist_ok=True)
    os.makedirs(model, exist_ok=True)
    with open(HERE + '/greek/volumes.json', encoding='utf8') as f:
        works = json.load(f)['volumes']
    if unknown := set(a.volumes) - {w['volume'] for w in works}:
        raise SystemExit(f'Not in tool/greek/volumes.json: {sorted(unknown)}')
    k, n = map(int, a.share.split('/'))
    works = [w for w in works if w['volume'] in a.volumes] if a.volumes else works[k - 1::n]
    reader, speed = best_reader(a.engine, model)
    lines = sum(w['lines'] for w in works)
    print(f'{len(works)} volumes, {lines} lines: about {lines / speed / 3600:.1f} hours for the reading alone', flush=True)
    program = line_finder(model)
    if a.check:
        return
    if a.earlier:
        bring(a.earlier, a.out, [w['volume'] for w in works])
    shared = Shared(a.dataset, a.out) if a.dataset else None
    for w in works:
        volume = w['volume']
        if shared and shared.take(volume):
            print(f'Volume {volume} is in {a.dataset}', flush=True)
            continue
        rows = Rows(a.out, volume)
        if not rows.finished:
            print(f"Volume {volume}, {len(rows.pages)} pages are there", flush=True)
            if not read_volume(reader, w, rows, program, until, shared):
                if shared and rows.pages:
                    shared.give(rows.path)
                print('The time is over. Start it again to go on.', flush=True)
                return
            rows.finish()
        if shared:
            shared.give(rows.path + '.gz')
        print(f'Volume {volume} is finished', flush=True)
    print('All volumes are read.', flush=True)


if __name__ == '__main__':
    main()
