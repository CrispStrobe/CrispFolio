"""TEI of German translations of the Church Fathers, from the PDF files that etgladium.de offers.

    pdftohtml -xml -i FILE.pdf FOLDER/FILE      # for each file
    python3 tool/german_fathers_tei.py FOLDER OUT [id…]

tool/german_fathers_works.json says where a work stands and how it is numbered:

    pdf      the name of the file
    pages    the first and last page of the text
    verses   how a verse is marked inside a chapter: `dot` 2. · `bare` 2 Und · `round` (2)
    books    the heading of a book, as a pattern; the books are counted
    names    the names of the books, where the headings do not give them
    preface  the place of what stands before the first chapter

The files hold the proofread text of the Bibliothek der Kirchenväter in Fribourg. Introductions and notes are left out.
"""
import html
import json
import os
import re
import sys
from xml.sax.saxutils import escape

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCES = {
    'Z': ('Die Apostolischen Väter, aus dem Griechischen übersetzt, Bibliothek der Kirchenväter 35 (Kempten and Munich, 1918)', 'Franz Zeller'),
    'F': ('Frühchristliche Apologeten und Märtyrerakten I, Bibliothek der Kirchenväter 12 (Kempten and Munich, 1913)', None),
}
VERSE = {'dot': r'(?:^|(?<=\s)){}\.\s?(?=\S)', 'bare': r'(?:^|(?<=\s)){}\s(?=[„"(\[A-ZÄÖÜa-zäöü])', 'round': r'\({}\)\s?'}


def squeeze(s):
    return re.sub(r'\s+', ' ', s).strip()


def lines(xml, first, last):
    """The printed lines of the pages: (bold, size of the letters, left, short, text). Running heads, page numbers and notes are left out."""
    sizes = {m[1]: int(m[2]) for m in re.finditer(r'<fontspec id="(\d+)" size="(\d+)"', xml)}
    for page in xml.split('<page ')[first:last + 1]:
        runs = []
        for m in re.finditer(r'<text top="(-?\d+)" left="(-?\d+)" width="(-?\d+)" height="\d+" font="(\d+)">(.*?)</text>', page, re.S):
            text = html.unescape(re.sub('<[^>]+>', '', m[5])).replace('\xa0', ' ')
            if text.strip() and 70 < int(m[1]) < 845:
                runs.append((int(m[1]), int(m[2]), int(m[3]), sizes[m[4]], '<b>' in m[5], text))
        edge = min([r[1] for r in runs if r[3] >= 16] or [0])
        # The notes begin with a small number at the edge, with small letters beside it, or large ones when the number stood in the text above.
        marks = [r for r in runs if r[3] <= 11 and r[5].strip().isdigit()]
        foot = min([r[0] for r in marks if r[1] <= edge + 3 and
                    any((q[3] <= 15 or any(o[5].strip() == r[5].strip() and o[0] < r[0] - 14 for o in marks)) and q[3] > 9 and
                        abs(q[0] - r[0]) < 14 and r[1] + 3 <= q[1] < r[1] + 30 for q in runs)] or [9999])
        rows = []
        for r in sorted(r for r in runs if r[0] < foot - 3 and r[3] > 11):
            row = next((w for w in rows if abs(w[0][0] - r[0]) <= 6), None)
            row.append(r) if row else rows.append([r])
        for row in rows:
            row.sort(key=lambda r: r[1])
            text, end = '', None
            for r in row:
                text += (' ' if end is not None and r[1] - end > 3 else '') + r[5]
                end = r[1] + r[2]
            yield all(r[4] for r in row), max(r[3] for r in row), row[0][1] - edge, end - edge < 440, squeeze(text)


def chapters(work, rows):
    """(book, chapter, heading, text) in their order; a line end that closes a paragraph is \\n."""
    books = re.compile(work['books']) if 'books' in work else None
    names = work.get('names')
    book, chapter, out, heading, body = 0, 0, [], [], []
    place = work.get('preface')

    def close():
        text = re.sub(r' (?=[.,;:!?)\]])', '', squeeze(' '.join(body).replace('\n', '\x01'))).replace('\x01', '\n')
        text = re.sub(r' ?\n ?', '\n', text)
        text = re.sub(r'(?<=[a-zäöüß])- (?=[a-zäöüß])', '', text)
        if text:
            out.append((book or None, place or '1', squeeze(' '.join(heading)), re.sub(r'^\. ?', '', text)))
            heading.clear()
        body.clear()

    pending = []

    def settle():
        nonlocal chapter, place
        # The number of a chapter may stand before, after or between the lines of its title.
        if not pending:
            return
        joined = ' '.join(t for _, _, t in pending)
        number = next((t for _, size, t in pending if re.match(rf'{chapter + 1}\b', t) and (size > 60 or re.match(r'\d+\s?(?:\.|\(\d+\)\.)', t))), None)
        if number is None:
            heading.extend(t for _, _, t in pending if t != 'Titel')
            pending.clear()
            return
        close()
        chapter += 1
        place = str(chapter)
        joined = joined.replace(number, re.sub(r'^\d+\s?(?:\(\d+\))?\.?\s*(?:Kap\. ?)?', '', number), 1)
        heading.append(re.sub(r'(?<=[a-zäöüß])\d+', '', joined))
        pending.clear()

    for bold, size, left, short, text in rows:
        if books and size >= 17 and (bold or size >= 24) and books.fullmatch(text):
            settle()
            close()
            book, chapter, place = book + 1, 0, work.get('preface')
            heading[:] = [names[book - 1] if names else text]
            continue
        if size >= 24 and not bold:
            settle()
            continue
        if bold and (size >= 20 or left >= 30):
            pending.append((bold, size, text))
            continue
        settle()
        body.append(text + ('\n' if short else ''))
    settle()
    close()
    return out


def verses(text, mark):
    """The verses of a chapter: (number, text). The first number is often not printed."""
    if not mark:
        return [('', text)]
    out, at, n = [], 0, 1
    if m := re.match(VERSE[mark].format(1), text):
        at = m.end()
    while found := [(k, m) for k in (1, 2, 3) if (m := re.compile(VERSE[mark].format(n + k)).search(text, at))]:
        # A number may be missing in the file.
        k, m = found[0]
        out.append((str(n), text[at:m.start()].strip()))
        at, n = m.end(), n + k
    return [*out, (str(n), text[at:].strip())]


def convert(work, xml):
    found, top = chapters(work, list(lines(xml, *work['pages']))), {}
    count = 0
    body, last = '', None
    for book, chapter, heading, text in found:
        if book != last:
            body += ('</div>\n' if last else '') + f'<div type="textpart" subtype="book" n="{book}">\n'
            last = book
        parts = verses(text, work.get('verses'))
        count += len(parts)
        body += f'<div type="textpart" subtype="chapter" n="{chapter}">\n' + (f'<head>{escape(heading)}</head>\n' if heading else '')
        for n, t in parts:
            p = ''.join(f'<p>{escape(x)}</p>\n' for x in t.split('\n') if x) if not n else f'<p>{escape(squeeze(t))}</p>\n'
            body += f'<div type="textpart" subtype="section" n="{n}">\n{p}</div>\n' if n else p
        body += '</div>\n'
    return header(work) + body + ('</div>\n' if last else '') + '</div>\n</body></text>\n</TEI>\n', count


def source(work):
    book, translator = SOURCES[work['source']]
    return book, work.get('translator', translator)


def header(work):
    book, translator = source(work)
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0">
<teiHeader><fileDesc>
<titleStmt><title>{escape(work['title'])}</title><author>{escape(work['author'])}</author><editor role="translator">{escape(translator)}</editor></titleStmt>
<publicationStmt><availability><licence target="https://creativecommons.org/publicdomain/mark/1.0/">Public domain</licence></availability></publicationStmt>
<sourceDesc><bibl>{escape(book)}</bibl><bibl>Digital text: Bibliothek der Kirchenväter, Universität Freiburg (Schweiz), Gregor Emmenegger; PDF edited by Sachariy Mark, <ref target="https://www.etgladium.de/">etgladium.de</ref></bibl></sourceDesc>
</fileDesc>
<encodingDesc><p>Made by tool/german_fathers_tei.py of CrispFolio. Introductions and notes are left out.</p></encodingDesc>
</teiHeader>
<text xml:lang="deu"><body>
<div type="translation" xml:lang="deu">
'''


def main():
    folder, out, only = sys.argv[1], sys.argv[2], sys.argv[3:]
    for work in json.load(open(f'{HERE}/german_fathers_works.json', encoding='utf8'))['works']:
        if only and not any(o in work['id'] for o in only):
            continue
        tei, count = convert(work, open(f"{folder}/{work['pdf']}.xml", encoding='utf8').read())
        path = f"{out}/{work['file']}"
        os.makedirs(os.path.dirname(path), exist_ok=True)
        open(path, 'w', encoding='utf8').write(tei)
        print(work['id'], count, 'passages')


if __name__ == '__main__':
    main()
