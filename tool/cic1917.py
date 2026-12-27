"""Extract the bare Latin statutes from the pinned Internet Archive PDF.

Run python3 tool/cic1917.py CIC1917.pdf > church.cic1917.source
Requires Poppler pdftotext. Keep layout to distinguish headings from canons.
"""
import hashlib
import json
from pathlib import Path
import re
import subprocess
import sys

PDF = '2718054267d61841cdae23830938ab4dd94db3f0cd8a4782f71491580ade01a8'
BOOKS = {1: 'PRIMUS', 87: 'SECUNDUS', 726: 'TERTIUS', 1552: 'QUARTUS', 2195: 'QUINTUS'}
HEADING = re.compile(r'^(LIBER|PARS|SECTIO|TITULUS|CAPUT|ART\.?|Art\.) ')
CANON = re.compile(r'^Can\. (\d+)[.,]\s*(.*)')


def extract(layout):
    rows = []
    heading, body = [], []
    book = 0
    active = False
    pages = layout.split('\f')
    for page in range(3, 578):
        lines = pages[page-1].strip().splitlines()
        if ' '.join(lines[0].split()) != 'Codex Iuris Canonici 1917 www.internetsv.info' or lines[-1].strip() != str(page):
            raise ValueError(f'Unexpected running matter on page {page}')
        for line in lines[1:-1]:
            line = ' '.join(line.split())
            if not line:
                continue
            if line == 'LIBER PRIMUS.':
                active = True
            if not active:
                continue
            if HEADING.match(line):
                heading.append(line)
            elif match := CANON.match(line):
                n = int(match[1])
                if n != len(rows)+1:
                    raise ValueError(f'Unexpected canon {n}')
                if n in BOOKS:
                    if not heading or heading[0] != f'LIBER {BOOKS[n]}.':
                        raise ValueError(f'Unexpected book at {n}')
                    book += 1
                body = [match[2]]
                rows.append(dict(canon=n, book=book, page=page, lines=body))
                if heading:
                    rows[-1]['heading'] = ' '.join(heading)
                    heading = []
            elif heading:
                heading.append(line)
            else:
                body.append(line)
    if len(rows) != 2414 or heading:
        raise ValueError('Incomplete code')
    for row in rows:
        row['text'] = ' '.join(row.pop('lines')).replace('- ', '-').strip()
        if not row['text']:
            raise ValueError(f'Empty canon {row["canon"]}')
    return rows


if __name__ == '__main__':
    data = Path(sys.argv[1]).read_bytes()
    if hashlib.sha256(data).hexdigest() != PDF:
        raise ValueError('Unexpected CIC1917.pdf')
    text = subprocess.check_output(['pdftotext', '-layout', '-enc', 'UTF-8', '-', '-'], input=data)
    rows = extract(text.decode())
    for row in rows:
        print(json.dumps(row, ensure_ascii=False, separators=(',', ':')))
