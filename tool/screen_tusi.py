"""Screen Thaqalayn's public chapter pages. Export only aggregate statistics."""
import hashlib
from html.parser import HTMLParser
import json
from pathlib import Path
import re
import time
from urllib.request import Request, urlopen
from mirror_arabic_vocalized import stats, WORD


class Page(HTMLParser):
    def __init__(self):
        super().__init__()
        self.skip = False
        self.current = None
        self.items = {}
        self.hrefs = []
        self.originals = {}
        self.finished = set()
        self.in_link = False

    def handle_starttag(self, tag, attrs):
        if tag in ('script', 'style'):
            self.skip = True
        if tag == 'a':
            self.in_link = True
            href = (dict(attrs).get('href') or '').removeprefix('https://thaqalayn.com')
            self.hrefs.append(href)
            if re.fullmatch(r'/(?:hadith|commentary)/41/\d+/\d+/\d+', href):
                self.current = href
                if href in self.items:
                    raise ValueError(f'duplicate reference {href}')
                self.items[href] = []
                self.originals[href] = []

    def handle_endtag(self, tag):
        if tag == 'a':
            self.in_link = False
        if tag in ('script', 'style'):
            self.skip = False

    def handle_data(self, data):
        if self.skip or not self.current:
            return
        if not self.in_link and self.current not in self.finished:
            if re.search('[a-zA-Z]', data):
                # Reports may have an English "Cited in" header before Arabic.
                if self.originals[self.current] or self.current.startswith('/commentary/'):
                    self.finished.add(self.current)
            elif WORD.search(data) or self.originals[self.current]:
                self.originals[self.current].append(data)
        words = WORD.findall(data)
        if words:
            self.items[self.current].append(data.strip())


def fetch(path):
    addr = 'https://thaqalayn.com' + path
    req = Request(addr, headers={'User-Agent': 'CrispFolio/1.0 (https://github.com/CrispStrobe/CrispFolio)'})
    with urlopen(req, timeout=35) as response:
        raw = response.read()
    parser = Page()
    parser.feed(raw.decode('utf-8'))
    parser.close()
    return parser, hashlib.sha256(raw).hexdigest()


# Public contents of book 41, chapters 0 through 23, including the prelude.
# Count pairs are (hadith, commentary). A page preview cannot pass this check.
COUNTS = [
    (0, 1),  # 0
    (61, 22),  # 1
    (0, 1),  # 2
    (90, 47),  # 3
    (117, 55),  # 4
    (41, 19),  # 5
    (119, 46),  # 6
    (98, 34),  # 7
    (71, 30),  # 8
    (20, 7),  # 9
    (52, 22),  # 10
    (44, 20),  # 11
    (119, 43),  # 12
    (176, 50),  # 13
    (29, 3),  # 14
    (33, 0),  # 15
    (37, 6),  # 16
    (35, 4),  # 17
    (35, 1),  # 18
    (85, 10),  # 19
    (19, 4),  # 20
    (46, 16),  # 21
    (28, 5),  # 22
    (186, 18),  # 23
]


def screen(page, chapter):
    result = {}
    if not 0 <= chapter < len(COUNTS):
        raise ValueError('unknown chapter')
    for role, expected in zip(('hadith', 'commentary'), COUNTS[chapter]):
        prefix = f'/{role}/41/1/{chapter}/'
        rows = []
        missing = []
        for ref, parts in page.items.items():
            if not ref.startswith(prefix):
                continue
            if not parts:
                if role == 'hadith' or ref not in page.finished:
                    raise ValueError(f'missing Arabic block at {ref}')
                missing.append(ref)
                continue
            rows.append((ref, parts[0]))
        if len(rows) + len(missing) != expected:
            raise ValueError(f'{role} in chapter {chapter}: {len(rows)} of {expected}')
        result[role] = dict(blocks=len(rows), **stats(rows))
        if missing:
            result[role]['without_arabic'] = missing
    if len(page.items) != sum(COUNTS[chapter]):
        raise ValueError('foreign reference on chapter page')
    return result


def run():
    index, index_hash = fetch('/book/41')
    paths = [f'/chapter/41/1/{n}' for n in range(len(COUNTS))]
    if {h for h in index.hrefs if h.startswith('/chapter/41/')} != set(paths):
        raise ValueError('volume contents changed')
    records = []
    for n, path in enumerate(paths):
        time.sleep(2)
        page, digest = fetch(path)
        try:
            sample = screen(page, n)
        except ValueError as error:
            print(path, str(error), "links", list(page.items)[:3], list(page.items)[-2:],
                  "pagination", [h for h in page.hrefs if '?' in h and 'page' in h][:4])
            records.append(dict(path=path, page_sha256=digest, error=str(error)))
            continue
        print(path, sample, flush=True)
        records.append(dict(path=path, page_sha256=digest, sample=sample))
    # The first text node may be only part of a report. Do not publish it.
    out = Path('screen')
    out.mkdir(exist_ok=True)
    (out / 'coverage.json').write_text(json.dumps(dict(
        source='https://thaqalayn.com/book/41', index_sha256=index_hash,
        credit='Stichting Thaqalayn, CC BY 4.0, https://thaqalayn.com/terms',
        scope='First Arabic text node per reference, for screening only',
        chapters=records), indent=2), encoding='utf-8')
    if any('error' in row for row in records):
        raise ValueError('incomplete chapter inventory, see coverage.json')


if __name__ == '__main__':
    run()
