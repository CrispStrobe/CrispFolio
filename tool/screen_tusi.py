"""Screen Thaqalayn's public chapter pages. No translations or grades exported."""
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

    def handle_starttag(self, tag, attrs):
        if tag in ('script', 'style'):
            self.skip = True
        if tag == 'a':
            href = dict(attrs).get('href', '')
            self.hrefs.append(href)
            if re.fullmatch(r'/hadith/41/\d+/\d+/\d+', href):
                self.current = href
                self.items.setdefault(href, [])

    def handle_endtag(self, tag):
        if tag in ('script', 'style'):
            self.skip = False

    def handle_data(self, data):
        if self.skip or not self.current:
            return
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


def run():
    out = Path('screen')
    out.mkdir(exist_ok=True)
    index, digest = fetch('/book/41')
    paths = list(dict.fromkeys(h for h in index.hrefs if re.fullmatch(r'/chapter/41/\d+/\d+', h)))
    print('Volume index:', digest, len(paths), paths, flush=True)
    if not 1 <= len(paths) <= 24:
        raise ValueError('review volume index before continuing')
    for path in paths:
        time.sleep(2)
        page, digest = fetch(path)
        # Keep all Arabic blocks grouped by preceding reference for manual
        # review. Only count the first block as a provisional report sample.
        rows = [(k, parts[0]) for k, parts in page.items.items() if parts]
        if not rows:
            print('No extractable references', path, page.hrefs[:12])
            break
        cover = stats(rows)
        print(path, 'links', len(page.items), 'first blocks', len(rows), cover, flush=True)
        record = dict(url='https://thaqalayn.com' + path, page_sha256=digest,
                      credit='Stichting Thaqalayn, CC BY 4.0, https://thaqalayn.com/terms',
                      scope='Arabic-containing HTML text nodes grouped for review only. May include commentary and grades.',
                      items=page.items, sample=cover)
        (out / (path.strip('/').replace('/', '-') + '.json')).write_text(
            json.dumps(record, ensure_ascii=False, indent=2), encoding='utf-8')


if __name__ == '__main__':
    run()
