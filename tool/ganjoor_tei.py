"""Makes one TEI file for each Persian work in tool/ganjoor_works.json from the data of Ganjoor.

    python3 tool/ganjoor_tei.py <folder> <TEI folder> [id…]

The folder has the files of ganjoor/ganjoor-data as they are below `poets/`; what is missing there is
fetched first, at the commit that the list names. The places are those of Ganjoor: `1.3.2` is the second
paragraph or couplet of the third tale in chapter 1, `ghazal.22.3` the third couplet of a ghazal. A
couplet is one passage, as in the Persian Digital Library. What programs of Ganjoor wrote about the
texts, such as summaries, is left out.
"""

import json
import os
import re
import sys
import time
import unicodedata
import urllib.parse
import urllib.request
import xml.etree.ElementTree as ET
from concurrent.futures import ThreadPoolExecutor
from xml.sax.saxutils import escape

HERE = os.path.dirname(os.path.abspath(__file__))

# What folders without a number are called in a reference.
NAMES = {
    'dibache': 'preface', 'moghaddame': 'preface', 'moghadame': 'preface', 'mogh': 'preface', 'madkhal': 'preface',
    'daramad': 'preface', 'khateme': 'end',
}
# Lists of the chapters that follow.
CONTENTS = {'fehrest', 'fehrest-abvab'}


class Files:
    """The files of Ganjoor, from the folder or else from GitHub."""

    def __init__(self, folder, repository, commit):
        self.folder = folder
        self.base = f'https://raw.githubusercontent.com/{repository}/{commit}/poets'

    def __call__(self, path):
        file = f'{self.folder}{path}.json'
        if not os.path.exists(file):
            request = urllib.request.Request(f'{self.base}{urllib.parse.quote(path)}.json',
                                             headers={'User-Agent': 'Mozilla/5.0 (compatible; text-import)'})
            for wait in (1, 3, None):
                try:
                    with urllib.request.urlopen(request, timeout=30) as answer:
                        data = answer.read()
                    break
                except OSError:
                    if wait is None:
                        raise
                    time.sleep(wait)
            os.makedirs(os.path.dirname(file), exist_ok=True)
            with open(file + '.part', 'wb') as f:
                f.write(data)
            os.replace(file + '.part', file)
        with open(file, encoding='utf-8') as f:
            return json.load(f)


def plain(text):
    """The text with letters in place of their printed forms, and without marks of direction."""
    text = re.sub('[\ufb50-\ufdff\ufe70-\ufefc]+', lambda m: unicodedata.normalize('NFKC', m[0]), text)
    text = re.sub('[\u200b\u200e\u200f\u202a-\u202e\u206e\ufeff]', '', text)
    return ' '.join(text.split())


def number(path, names):
    """What the last part of a path is called in a reference."""
    parts = path.split('/')
    for i in range(len(parts)):
        if (found := names.get('/'.join(parts[i:]))) is not None:
            return found
    last = parts[-1]
    if last in NAMES:
        return NAMES[last]
    # The second part of a chapter goes on counting in it.
    if m := re.fullmatch(r'[a-z-]+0*(\d+)(?:part\d+)?', last):
        return m[1]
    raise ValueError(f'nobody says what {path} is called')


def heading(title):
    """A title without its number, or nothing if it says no more than that."""
    title = plain(title)
    title = re.sub(r'^بخش [۰-۹0-9]+ *(- *|$)', '', title)
    return '' if re.fullmatch(r'(\S+ ){0,2}(شمارهٔ|شماره) [۰-۹0-9]+', title) else title


def units(verses):
    """The paragraphs and couplets of a piece, each with the remarks that follow it."""
    found, last = [], None
    for v in sorted(verses, key=lambda v: v['VOrder']):
        text = plain(v['Text'])
        if not text or set(text) <= set('* '):
            last = None
            continue
        if v['Position'] == 'Comment':
            if found:
                found[-1][1].append(text)
            else:
                found.append(([text], []))
                last = None
            continue
        index = v['CoupletIndex']
        if last == index and v['Position'] != 'Paragraph':
            found[-1][0].append(text)
        else:
            found.append(([text], []))
        last = index
    return found


class Tei:
    """The divisions of a work, in the order in which they come."""

    def __init__(self):
        self.out = []
        self.open = []
        self.count = {}
        self.above = []

    def enter(self, path):
        """Closes and opens divisions until the one with this path is open."""
        same = 0
        while same < min(len(path), len(self.open)) and path[same] == self.open[same]:
            same += 1
        self.out.extend('</div>\n' for _ in self.open[same:])
        self.open = list(path)
        for n in path[same:]:
            self.out.append(f'<div type="textpart" n="{escape(n)}">\n')

    def head(self, text):
        """A heading, unless the one right above it says the same."""
        if text and text not in self.above:
            self.above.append(text)
            self.out.append(f'<head>{escape(text)}</head>\n')

    def unit(self, halves, notes):
        self.above = []
        path = tuple(self.open)
        self.count[path] = n = self.count.get(path, 0) + 1
        text = escape(' / '.join(halves)) + ''.join(f'<note>{escape(note)}</note>' for note in notes)
        self.out.append(f'<div type="textpart" n="{n}"><p>{text}</p></div>\n')


def body(work, files):
    """The divisions, and who gave Ganjoor the text."""
    tei, sources, names = Tei(), {}, work.get('names', {})

    def piece(poem, path):
        url = poem['FullUrl']
        data = files(url)
        if source := data.get('SourceName'):
            sources[plain(source)] = None
        where = (*path, number(url, names))
        parts = units(data['Verses'])
        if not parts:
            return
        tei.enter(where)
        tei.head(heading(poem['Title']))
        for halves, notes in parts:
            tei.unit(halves, notes)

    def folder(category, path):
        poems = [p for p in category['Poems'] or [] if p['FullUrl'].split('/')[-1] not in CONTENTS]
        below = category['ChildCats'] or []
        # A preface stands beside the chapters, not among them.
        first = [p for p in poems if not below or number(p['FullUrl'], names) in ('basmala', 'preface')]
        for p in first:
            piece(p, path)
        for c in below:
            inner = (*path, number(c['FullUrl'], names))
            tei.enter(inner)
            tei.head(plain(c['Title']))
            folder(files(c['FullUrl'] + '/_cat'), inner)
        for p in poems:
            if p not in first:
                piece(p, path)

    folder(files(f"/{work['path']}/_cat"), ())
    tei.enter(())
    return ''.join(tei.out), list(sources)


def convert(work, files, commit):
    text, sources = body(work, files)
    title, author = work['persian_title'], work['persian_author']
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0">
<teiHeader><fileDesc>
<titleStmt><title>{escape(title)}</title><author>{escape(author)}</author></titleStmt>
<publicationStmt><publisher>Ganjoor (ganjoor.net)</publisher><availability><licence target="https://creativecommons.org/licenses/by-nc-sa/4.0/">CC BY-NC-SA 4.0</licence></availability></publicationStmt>
<sourceDesc><bibl>https://ganjoor.net/{work['path']}, commit {commit}; {escape('، '.join(sources))}</bibl></sourceDesc>
</fileDesc>
<encodingDesc><p>Made by tool/ganjoor_tei.py of CrispFolio from ganjoor/ganjoor-data. The divisions are those of Ganjoor.
Letters stand in place of their printed forms; marks of direction, empty lines and lists of the chapters are left out.</p></encodingDesc>
</teiHeader>
<text xml:lang="fas"><body>
<div type="edition" xml:lang="fas">
{text}</div>
</body></text>
</TEI>
''', sources


def load(work, files):
    """Fetches what is missing, many files at a time."""
    todo = [f"/{work['path']}"]
    with ThreadPoolExecutor(16) as pool:
        while todo:
            categories = list(pool.map(lambda path: files(path + '/_cat'), todo))
            for _ in pool.map(files, [p['FullUrl'] for c in categories for p in c['Poems'] or []]):
                pass
            todo = [c['FullUrl'] for category in categories for c in category['ChildCats'] or []]


def main():
    folder, target, *only = sys.argv[1:]
    with open(os.path.join(HERE, 'ganjoor_works.json'), encoding='utf-8') as f:
        works = json.load(f)
    files = Files(folder, works['repository'], works['commit'])
    for work in works['works']:
        if only and work['id'] not in only:
            continue
        load(work, files)
        tei, sources = convert(work, files, works['commit'])
        ET.fromstring(tei.encode())
        path = os.path.join(target, work['file'])
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'w', encoding='utf-8') as f:
            f.write(tei)
        print(work['id'], len(tei.encode()), tei.count('<p>') - 1, '، '.join(sources), sep='\t')


if __name__ == '__main__':
    main()
