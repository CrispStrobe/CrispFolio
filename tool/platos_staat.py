#!/usr/bin/env python3
"""Take Schleiermacher's translation of the Republic out of a scanned edition with notes.

    python3 tool/platos_staat.py platosstaat00plat_abbyy.gz staat.txt

The scan of the first edition can hardly be read. This is "Plato's Staat. Uebersetzt von
Friedrich Schleiermacher und erläutert von J. H. v. Kirchmann" (Berlin 1870), in the public
domain, https://archive.org/details/platosstaat00plat. Its text recognition says where each
line stands, and that tells Plato's text from the notes of the editor, which are as long as
half of it:

- a line of text stands 54 pixels below the one before, the first note about 107;
- a page of text begins 121 below its running head, a page with nothing but notes 176, a
  page with a new book 226;
- pages 256 to 273 of the file are smudged, and were photographed again as 274 to 291.

Left out are also the running heads, the numbers of the notes and those of the pages of
Stephanus in the margin. Words that lines break off are joined, and each chapter is a
paragraph. The words themselves are as the program has read them.
"""
import gzip
import html
import re
import statistics
import sys

FIRST, LAST, SMUDGED = 25, 512, range(256, 274)
WORD = re.compile(r'[A-Za-zÄÖÜäöüß]{2,}')
BOOK = re.compile(r'^\W*(Erstes|Zweites|Drittes|Viertes|F.nftes|Sechstes|Siebentes|Achtes|Neuntes|Zehntes)\s+B')
CHAPTER = re.compile(r'^\W*[IVXyil1]+\.\s')
HEAD = re.compile(r'Kap[.,]|^\W*\S{1,4}\s+\w+\s+Bu|\s[\dlIoO^]{2,3}\.?$')


def pages(xml):
    """The lines of each page from top to bottom: (baseline, left, right, text)."""
    for page in xml.split('<page ')[1:]:
        lines = []
        for m in re.finditer(r'<line baseline="(\d+)" l="(\d+)" t="\d+" r="(\d+)" b="\d+">(.*?)</line>', page, re.S):
            text = ''.join(c or ' ' for c in re.findall(r'<charParams [^>]*>([^<]*)</charParams>', m[4]))
            lines.append((int(m[1]), int(m[2]), int(m[3]), html.unescape(text).strip()))
        yield sorted(lines)


def in_type_area(lines):
    """Without smudges at the edges, and with what stands at one height in one line."""
    long = [l for l in lines if l[2] - l[1] > 900 and len(WORD.findall(l[3])) >= 3]
    left, right = (statistics.median(l[i] for l in long) for i in (1, 2))
    out = []
    for l in lines:
        if not (left - 150 < l[1] < right - 60 and l[2] < right + 60 and re.search(r'[A-Za-zÄÖÜäöüß]{2}|\d{3}', l[3])):
            continue
        if out and l[0] - out[-1][0] < 25:
            both = sorted([out.pop(), l], key=lambda x: x[1])
            l = (both[0][0], both[0][1], max(x[2] for x in both), ' '.join(x[3] for x in both))
        out.append(l)
    return out


def platos(number, page):
    """The lines of Plato's text on a page."""
    lines = in_type_area(page)
    marks = [l[0] for l in page if l[2] - l[1] > 300 or re.search(r'[A-Za-zäöüß]{3}', l[3])]
    books = [i for i, l in enumerate(lines[:5]) if BOOK.match(l[3]) and not re.search(r'Kap|\d', l[3])]
    if books:
        lines = lines[books[-1] + 1:]
    elif number == FIRST:
        lines = lines[4:]
    else:
        head = next((i for i, l in enumerate(lines[:3]) if HEAD.search(l[3]) and not l[3].endswith(('-', '—'))), 0)
        del lines[head]
    end = len(lines)
    for i in range(1, len(lines)):
        above = max((m for m in marks if m < lines[i][0] - 20), default=0)
        if lines[i][0] - above <= 95 or CHAPTER.match(lines[i][3]):
            continue
        # Dashes part the speakers, which the notes do not have.
        speakers = len(re.findall('[—–]', ' '.join(l[3] for l in lines[i:i + 4])))
        if re.match(r'^.{1,7}\)', lines[i][3]) or speakers < 2:
            end = i
            break
    lines = lines[:end]
    if lines:
        above = max((l[0] for l in page if l[0] < lines[0][0] - 20 and re.search(r'\w{2}', l[3])), default=0)
        if 155 < lines[0][0] - above < 205:
            return []
    return [l[3] for l in lines]


def clean(line):
    line = re.sub(r'\[\s?\d{3}\b\]?|\b\d{3}\s?\]', '', line)
    signs = r"""[\w^*°'•"=»«?!~<>{}-]{0,6}[\d^*°][\w^*°'•"=»«~<>{}-]{0,4}\)"""
    line = re.sub(r'\s*(?<![A-Za-zäöüß])' + signs, '', line)
    line = re.sub(r'^[^\w„"(—–-]+', '', line)
    return re.sub(r'\s+', ' ', line).strip()


def main():
    source, target = sys.argv[1:]
    with gzip.open(source, 'rt', encoding='utf-8', errors='replace') as f:
        xml = f.read()
    out = []
    for number, page in enumerate(pages(xml)):
        if not FIRST <= number <= LAST or number in SMUDGED:
            continue
        for line in map(clean, platos(number, page)):
            if re.match(r'^Plato, Der Staat\. *\w*$', line):
                continue
            if m := re.match(r'^[IVX]+\.\s+(?=\S)', line):
                line = line[m.end():]
                out.append('')
            out.append(line)
    text = re.sub(r'\s*\bEnde\.\s*$', '', '\n'.join(out).strip())
    text = re.sub(r'([a-zäöüß])-\n(?!und |oder |noch )([a-zäöüß])', r'\1\2', text)
    with open(target, 'w', encoding='utf-8') as f:
        f.write(text + '\n')
    print(f'{len(text.split())} words')


if __name__ == '__main__':
    main()
