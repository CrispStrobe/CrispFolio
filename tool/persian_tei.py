#!/usr/bin/env python3
"""Makes TEI of old translations of Persian works, with the numbers of the Persian couplets and paragraphs.

The input is a folder with the HTML files of Project Gutenberg (<number>.html), an EPUB of the Internet Archive
(<name>.epub), TEI files of the Perseus Digital Library (<name>.xml) and tables of couplets read from scans (<name>.tsv); the works are listed in persian_translations_works.json. The translators number their own couplets, if
any, and divide the text otherwise than the Persian editions; `places` says which couplet of the translation renders
which Persian one. It was found with a list of words or a language model and then read through.

    python3 tool/persian_tei.py <folder of HTML files> <folder for the TEI files> [id…]
"""
import html
import json
import os
import re
import sys
import xml.etree.ElementTree as ET
import zipfile
from html import escape

HERE = os.path.dirname(os.path.abspath(__file__))
BLOCK = re.compile(r'<h[1-6][^>]*>(.*?)</h[1-6]>|<div class="verse[^"]*">(.*?)</div>|<p([^>]*)>(.*?)</p>', re.S)


def plain(s):
    """The text of a piece of HTML without the numbers of pages and lines and the marks of notes."""
    s = re.sub(r'<span class="(?:linenum|pagenum|pageno)".*?</span>|<a class="(?:fnanchor|label).*?</a>', '', s, flags=re.S)
    s = re.sub(r'<span class="label">.*?</span>|<!--.*?-->', '', s, flags=re.S)
    return re.sub(r'\s+', ' ', html.unescape(re.sub(r'<[^>]+>', '', s))).strip()


def footnotes(page):
    """The notes by their names."""
    known = {}
    for note in re.split(r'<div class="footnote"[^>]*>', page)[1:]:
        note = note.split('</div>')[0]
        if name := re.search(r'id="(Footnote_\d+_\d+)"', note):
            known[name[1]] = plain(note)
    return known


def verses(piece, notes):
    """Headings, verses and paragraphs of a piece in order: their kind, their text and their notes."""
    for m in BLOCK.finditer(piece):
        kind, s = ('head', m[1]) if m[1] is not None else ('verse', m[2]) if m[2] is not None else ('p', m[4])
        found = [notes[n] for n in re.findall(r'href="#(Footnote_\d+_\d+)"', s) if n in notes]
        if text := plain(s):
            yield kind, text, found


def persian_places(runs, count):
    """The number of the Persian couplet for each of [count] couplets of a translation.

    A run [p, e] says that couplet e and those after it render p and those after that. What the translator has
    beyond that before the next run belongs to the last couplet before it."""
    places = []
    for i, (p, e) in enumerate(runs):
        last = runs[i + 1] if i + 1 < len(runs) else [10 ** 9, count + 1]
        places += [min(p + k, last[0] - 1) for k in range(last[1] - e)]
    assert len(places) == count, (len(places), count)
    return places


def marked(verse, notes):
    return escape(verse, False) + ''.join(f'<note>{escape(n, False)}</note>' for n in notes)


def passages(couplets, places, heads=()):
    """TEI of couplets, those of one place together. A couplet is its verses, each with its notes. [heads] are the
    headings, each with the number of verses before it."""
    out, last, verse, heads = [], None, 0, list(heads)
    for couplet, place in zip(couplets, places):
        s = ' / '.join(marked(*v) for v in couplet)
        above = []
        while heads and heads[0][0] <= verse:
            above.append(f'<head>{heads.pop(0)[1]}</head>\n')
        if place == last:
            assert not above, above
            out[-1] = out[-1][:-len('</l>\n')] + f'\n<lb/>{s}</l>\n'
        else:
            out += [*above, f'<l n="{place}">{s}</l>\n']
        last = place
        verse += len(couplet)
    return out


def paired(found):
    assert len(found) % 2 == 0, found[-1]
    return [found[i:i + 2] for i in range(0, len(found), 2)]


def story(work, page):
    """One book whose couplets are counted through, with stories that have headings."""
    notes = footnotes(page)
    start = [m.start() for m in re.finditer('From reed-flute', page)][-1]
    body = page[page.index('<h3', start - 700):page.index('THE END', start)]
    (book, runs), = work['places'].items()
    stories, found = [], []
    for kind, text, own in verses(body, notes):
        if kind == 'verse':
            found.append((text, own))
        elif kind == 'head':
            stories.append([len(found), marked(text, own)])
        else:
            # The title is in a paragraph below the number of the story.
            stories[-1][1] += ' ' + marked(text, own)
    couplets = paired(found)
    places = persian_places(runs, len(couplets))
    return [f'<div type="textpart" subtype="book" n="{book}">\n', *passages(couplets, places, stories), '</div>\n']


def chapters(work, page):
    """Chapters whose couplets are counted anew; the first of the Persian text is a motto."""
    notes, out = footnotes(page), []
    page = page[page.index('<h2><a id="PROLOGUE">'):page.index('THE END')]
    pieces = re.split(r'(?=<h2><a id="(?:PROLOGUE|[IVX]+)">)', page)[1:]
    for n, piece in enumerate(pieces, 2):
        found, heads = [], []
        for kind, text, own in verses(piece, notes):
            if text == 'FOOTNOTES:':
                break
            if kind == 'verse':
                found.append((text, own))
            else:
                heads.append((len(found), marked(text, own)))
        for before, after in work['broken']:
            for i in range(len(found) - 1):
                if (found[i][0], found[i + 1][0]) == (before, after):
                    found[i:i + 2] = [(f'{before} {after}', found[i][1] + found[i + 1][1])]
                    break
        # In this chapter the Persian edition counts the headings within it as halves of couplets.
        inside = work['captions'].get(str(n))
        if inside:
            half, halves = 0, []
            for _ in found:
                half += 1
                while half in inside:
                    half += 1
                halves.append((half + 1) // 2)
            couplets, places = [], []
            for v, place in zip(found, halves):
                if places and places[-1] == place:
                    couplets[-1].append(v)
                else:
                    couplets.append([v])
                    places.append(place)
        else:
            couplets = paired(found)
            places = persian_places(work['places'].get(str(n), [[1, 1]]), len(couplets))
        title = re.sub(r'^([IVX]+) ', r'\1. ', ' '.join(h for at, h in heads if not at))
        within = [(at, h) for at, h in heads if at]
        out += [f'<div type="textpart" subtype="chapter" n="{n}">\n', *passages(couplets, places, [(0, title), *within]),
                '</div>\n']
    return out


def poems(work, page):
    """Poems that render a whole ghazal each, more freely than couplet by couplet, with the notes on them."""
    first = page.index('<h3 class="c011">I</h3>')
    end = page.index('NOTES</h2>', first)
    comments = {}
    for piece in re.split(r'(?=<h3 class="c\d+" id="[IVXL]+">)', page[end:])[1:]:
        name = re.match(r'<h3 class="c\d+" id="([IVXL]+)">', piece)[1]
        piece = re.split(r'<h2|<div class="footnote|<section', piece)[0]
        comments[name] = ' '.join(filter(None, (plain(p) for p in re.findall(r'<p[^>]*>(.*?)</p>|<div class="line[^"]*">([^<].*?)</div>', piece, re.S)
                                               for p in p)))
    out = []
    found = re.findall(r'<h3 class="c\d+">([IVXL]+)</h3>(.*?)(?=<h[23]|$)', page[first:end], re.S)
    assert len(found) == len(work['ghazals']), len(found)
    for i, ((name, piece), ghazal) in enumerate(zip(found, work['ghazals']), 1):
        stanzas = [[plain(v) for v in re.findall(r'<div class="line(?: [^"]*)?">(.*?)</div>', s, re.S)]
                   for s in piece.split('<div class="group">')[1:]]
        kind, n = ('ghazal', ghazal) if ghazal else ('poem', i)
        text = '\n<lb/>'.join(' / '.join(escape(v, False) for v in s) for s in stanzas if s)
        note = f'<note>{escape(comments[name], False)}</note>' if comments.get(name) else ''
        out.append(f'<div type="textpart" subtype="{kind}" n="{kind}">\n<div type="textpart" subtype="poem" n="{n}">\n'
                   f'<head>{name}</head>\n<ab>{text}{note}</ab>\n</div>\n</div>\n')
    return out


def roman(numeral):
    values = [{'I': 1, 'V': 5, 'X': 10, 'L': 50, 'C': 100}[c] for c in numeral]
    return sum(-v if v < after else v for v, after in zip(values, values[1:] + [0]))


def tales(work, page):
    """Chapters of numbered tales, each tale one passage. The runs of a chapter are as in [persian_places], but a tale
    that the Persian text lacks has a place of its own, `28b`, and a tale may begin within another."""
    out = []
    for piece in re.split(r'(?=<h2[^>]*>CHAPTER )', page)[1:]:
        piece = piece.split('<footer')[0]
        chapter = roman(re.match(r'<h2[^>]*>CHAPTER ([IVX]+)<', piece)[1])
        runs, found = work['places'][str(chapter)], {}
        name, *rest = re.split(r'<h4[^>]*>([IVXLC]+)</h4>', piece)
        for numeral, text in zip(rest[::2], rest[1::2]):
            number = roman(numeral)
            persian, english = [run for run in runs if run[1] <= number][-1]
            place = persian if isinstance(persian, str) else str(persian + number - english)
            text, *end = re.split(r'<h2[^>]*>THE CONCLUSION OF THE BOOK</h2>', text)
            for place, text in [(place, text), *((work['conclusion'], t) for t in end)]:
                for p in map(plain, re.findall(r'<p[^>]*>(.*?)</p>', text, re.S)):
                    if set(p) <= set('* '):
                        continue
                    place = next((at for start, at in work.get('within', {}).items() if p.startswith(start)), place)
                    found.setdefault(place, []).append(p)
        title = plain(re.search(r'<p[^>]*>(.*?)</p>', name, re.S)[1])
        out.append(f'<div type="textpart" subtype="chapter" n="{chapter}">\n<head>Chapter {chapter}. {escape(title)}</head>\n')
        for place in sorted(found, key=lambda n: (int(n.rstrip('b')), n)):
            text = ''.join(f'<p>{escape(p, False)}</p>\n' for p in found[place])
            out.append(f'<div type="textpart" subtype="tale" n="{place}">\n{text}</div>\n')
        out.append('</div>\n')
    return out


def couplets(lines, note=''):
    """The four lines of a quatrain as its two couplets."""
    halves = [' / '.join(escape(v, False) for v in half) for half in (lines[:2], lines[2:])]
    halves[1] += f'<note>{escape(note, False)}</note>' if note else ''
    return ''.join(f'<div type="textpart" subtype="couplet" n="{i}">\n<ab>{h}</ab>\n</div>\n' for i, h in enumerate(halves, 1))


def quatrains(work, page):
    """Quatrains of two couplets, first those of the Persian text by its numbers, then the others as `w` and the translator's
    number, which is above each of them."""
    found = {}
    for number, piece in re.findall(r'<a id="WHIN(\d+)"></a>(.*?)(?=<a id="WHIN\d+">|<h2|$)', page, re.S):
        lines = [plain(v) for v in re.findall(r'<span class="i\d+">(.*?)</span>', piece.split('</div>')[0], re.S)]
        assert len(lines) == 4, number
        note = re.search(r'<p class="small"><a id="NOTE_WHIN\d+"></a>[\d. ]*(.*?)</p>', piece, re.S)
        found[int(number)] = couplets(lines, plain(note[1]) if note else '')
    persian = work['persian']
    places = [*persian.items(), *((f'w{n}', n) for n in sorted(found.keys() - persian.values()))]
    assert len({n for _, n in places}) == len(places)
    return [f'<div type="textpart" subtype="quatrain" n="{place}">\n<head>{n}</head>\n{found[n]}</div>\n' for place, n in places]


def stanzas(work, page):
    """Stanzas in the order of the translator, who made one poem of them. Those that render a quatrain of the Persian
    text have its number, the others `f` and their own, which is above each of them."""
    page = page[page.index('<a id="ANALYSIS_OF">'):page.index('<a id="APPENDIX">')]
    out = []
    for n, piece in enumerate(re.split(r'<a id="FITZ5[IVXLC]+"></a>', page)[1:], 1):
        piece = re.sub(r'<a [^>]*class="fnanchor.*?</a>', '', piece.split('</div>')[0], flags=re.S)
        lines = [plain(v) for v in re.findall(r'<span class="i\d+">(.*?)</span>', piece, re.S)]
        assert len(lines) == 4, n
        place = work['persian'].get(str(n), f'f{n}')
        out.append(f'<div type="textpart" subtype="quatrain" n="{place}">\n<head>{n}</head>\n{couplets(lines)}</div>\n')
    return out


def typed(section):
    """A file of a typed book as lines, one for each heading, paragraph, verse and note, with a letter before it that
    says what it is. The mark of a note is `[1]`."""
    out = []
    section = re.sub(r'<sup>(.*?)</sup>', lambda m: f'[{plain(m[1]).replace("l", "1")}]', section, flags=re.S)
    for m in re.finditer(r'<h3[^>]*>(.*?)</h3>|<h4[^>]*>(.*?)</h4>|<li[^>]*>(.*?)</li>|<p[^>]*>(.*?)</p>', section, re.S):
        kind = 'HSNP'[m.lastindex - 1]
        lines = [v for v in map(plain, re.split(r'<br ?/>', m[m.lastindex])) if v]
        if kind != 'P':
            lines = [' '.join(lines)]
        if lines == ['NOTES:']:
            continue
        out += [f'{"V" if len(lines) > 1 else kind} {v}' for v in lines]
        out += ['-'] if len(lines) > 1 else []
    return '\n'.join(out) + '\n'


def corrected(text, words, places):
    """[text] with the spelling and the words of the printed book. Each of [places] has to be there once."""
    # `l. 400` is a line of a poem, and `liv. 1` a verse of the Koran.
    text = re.sub(r'(?<=, )[I1]\. ?(?=\d)', 'l. ', text)
    text = re.sub(r'(?<=Koran )([ivxlc]+\. )I\b', r'\g<1>1', text)
    for word, right in words.items():
        text = re.sub(rf'\b{word}\b', right, text)
    for wrong, right in places:
        assert text.count(wrong) == 1, (wrong, text.count(wrong))
        text = text.replace(wrong, right)
    # Quotation marks that were typed the wrong way round, or on the wrong side of a blank.
    text = re.sub(r'(?<= )’ ?(?=\w)', '‘', text)
    text = re.sub(r'(?<= )” ?(?=\w)', '“', text)
    text = re.sub(r'(?<=\S) ”', '”', text).replace('.:\n', '.\n')
    return re.sub(r'‘(?=[Tt](?:is|was|were|will|wixt|would)\b)|(?<=-)‘(?=[dlr][- ])', '’', text)


def selections(work, book):
    """Passages from several books, and what the translator tells between them. The runs say from which verse on which
    Persian couplet is rendered: two verses each, unless the next run begins earlier. What is not in the Persian text
    has a place of its own, `w1`. His summaries are `s1` and so on."""
    out = []
    with open(os.path.join(HERE, work['details']), encoding='utf-8') as f:
        details = json.load(f)
    for number, part in details['books'].items():
        section = book.read(f'OEBPS/Text/Section000{number}.xhtml').decode()
        lines = corrected(typed(section[section.index('</h2>'):]), details['words'], part['corrections']).split('\n')
        out.append(f'<div type="textpart" subtype="book" n="{number}">\n')
        open_marks, verse, summaries, last, telling = [], 0, 0, None, False
        runs = part['places']

        def text(line):
            for mark in re.findall(r'\[(\d+)\]', line):
                open_marks.append(int(mark))
            return re.sub(r' ?\[(\d+)\]', r'⟦\1⟧', escape(line, False))

        def noted(notes):
            """Puts the notes of a story, which stand at its end, where their marks are."""
            assert open_marks == list(range(1, len(notes) + 1)), (number, open_marks, notes)
            for i in range(len(out)):
                out[i] = re.sub(r'⟦(\d+)⟧', lambda m: f'<note>{escape(notes[int(m[1]) - 1], False)}</note>', out[i])
            open_marks.clear()

        notes = []
        for kind, line in ((v[:1], v[2:]) for v in lines):
            if notes and kind != 'N':
                noted(notes)
                notes = []
            if telling and kind != 'P':
                out.append('</div>\n')
                telling = False
            if kind == 'N':
                notes.append(line)
            elif kind in 'HS' and kind:
                out.append(f'<head>{text(line)}</head>\n')
                last = None
            elif kind == 'P':
                if not telling:
                    summaries += 1
                    out.append(f'<div type="textpart" subtype="summary" n="s{summaries}">\n')
                out.append(f'<p>{text(line)}</p>\n')
                telling, last = True, None
            elif kind == 'V':
                verse += 1
                i = max(i for i, (_, start) in enumerate(runs) if start <= verse)
                place, start = runs[i]
                place = place if isinstance(place, str) else place + (verse - start) // 2
                if place == last:
                    out[-1] = out[-1][:-len('</l>\n')] + f' / {text(line)}</l>\n'
                else:
                    out.append(f'<l n="{place}">{text(line)}</l>\n')
                last = place
        assert not open_marks, (number, open_marks)
        out.append('</div>\n')
    return out


def tidied(text, german):
    """[text] with the blanks and the quotation marks of a printed book, for those that somebody typed or read."""
    text = re.sub(r'[*^~]', '', html.unescape(text)).replace("'", '’').replace('\x92', '’').replace('\x96', '–')
    if not german:
        text = re.sub(r'(?<![\w’,;])’(?!(?:[Tt]is|[Tt]was)\b)(?=\w)', '‘', text)
        # Where a zero stands for the letter, and a one.
        text = re.sub(r'(?<![\w.])0(?= [a-zA-Z])', 'O', re.sub(r'(?<![\w.])1(?= [a-z])', 'I', text))
        text = re.sub(r'(?<=[a-z])\. (?=[a-z])', ' ', text)
    opening, closing = '„“' if german else '“”'
    out, inside = [], False
    for i, c in enumerate(text):
        if c == '"':
            before, after = text[:i].rstrip(' '), text[i + 1:].lstrip(' ')
            if not before or before[-1] in ':(–—/' or not re.match(r'[\w(‘’„]', after):
                inside = not before or before[-1] in ':(–—/' and bool(after)
            else:
                inside = not inside
            c = opening if inside else closing
        out.append(c)
    text = re.sub(rf' +(?=[!?;:,.){closing}])', '', ''.join(out))
    return re.sub(rf'(?<=[({opening}]) +', '', re.sub(r'\s+', ' ', text)).strip()


def divan(work, page):
    """The poems of a Divan, from TEI that has a line for each couplet, in the order and with the numbers of the printed
    book. `poems` in the details says which Persian poem each of them renders, and which of its couplets each line:
    `4`, or `354.4` if it is in another poem. What is `-` there is not in the Persian text and has a place of its own,
    `w1`, as have whole poems."""
    with open(os.path.join(HERE, work['details']), encoding='utf-8') as f:
        details = json.load(f)
    german, lines = work.get('language') == 'de', {}
    for letter in re.split(r'<div [^>]*subtype="letter" ', page)[1:]:
        number = re.match(r'n="(\w+)"', letter)[1]
        for piece in re.split(r'<div [^>]*subtype="poem" ', letter)[1:]:
            verses = [[re.sub(r'\s+', ' ', re.sub(r'<[^>]+>|###|\*\*\*', '', v)).strip() for v in re.findall(r'<seg[^>]*>(.*?)</seg>', b, re.S)]
                      for b in re.findall(r'<l n="[^"]+">(.*?)</l>', piece, re.S)]
            # The number of the poem in the book, which only one of them has kept.
            verses = [v for v in verses if not re.fullmatch(r'[IVXLC]+\. \(\d+\)', ''.join(v))]
            if any(v == '' for verse in verses for v in verse):
                # An empty half has moved all that come after it.
                halves = [v for verse in verses for v in verse if v]
                verses = [halves[i:i + 2] for i in range(0, len(halves), 2)]
            lines[number + '.' + re.match(r'n="(\w+)"', piece)[1]] = verses
    text = '\n'.join(f'{name}\t' + '\t'.join(v) for name, verses in lines.items() for v in verses)
    for wrong, right in details['corrections']:
        assert text.count(wrong) == 1, (wrong, text.count(wrong))
        text = text.replace(wrong, right)
    for word, right in details['words'].items():
        assert re.search(rf'\b{word}\b', text), word
        text = re.sub(rf'\b{word}\b', right, text)
    found = {}
    for row in text.split('\n'):
        name, *halves = row.split('\t')
        found.setdefault(name, []).append(' / '.join(tidied(v, german) for v in halves))
    assert set(details['poems']) <= set(found), set(details['poems']) - set(found)
    out, own, other = {}, 0, {}
    for name, verses in found.items():
        if name not in details['poems']:
            continue  # the same poem once more
        poem, places = details['poems'][name]
        if poem == '-':
            own += 1
            poem = f'w{own}'
            places = ' '.join(str(i) for i in range(1, len(verses) + 1)) if set(places) <= set('- ') else places
        places = places.split()
        assert len(places) == len(verses), (name, len(places), len(verses))
        here = out.setdefault(str(poem), [])
        for place, verse in zip(places, verses):
            if '.' in place:
                elsewhere, place = place.split('.')
                other.setdefault(elsewhere, []).append((place, verse))
            else:
                here.append((place, verse))
    result = []
    for poem, verses in out.items():
        verses += other.pop(poem, [])
        extra, seen = 0, set()
        result.append(f'<div type="textpart" subtype="poem" n="{poem}">\n')
        for place, verse in verses:
            if place == '-':
                extra += 1
                place = f'w{extra}'
            assert place not in seen, (poem, place)
            seen.add(place)
            result.append(f'<l n="{place}">{escape(verse, False)}</l>\n')
        result.append('</div>\n')
    assert not other, other
    # The Persian text calls its poems so: ghazal.1.
    return ['<div type="textpart" subtype="genre" n="ghazal">\n', *result, '</div>\n']


def table(work, page):
    """A poem in chapters and sections, from a table with a couplet in each row: the place in the Persian text, the page
    of the book, and the two halves. What is not in the Persian text has the place `1.26.-`, and gets `1.26.w1`."""
    chapters = {}
    for row in page.strip().split('\n')[1:]:
        place, _, *halves = row.split('\t')
        chapter, section, line = place.split('.')
        verses = chapters.setdefault(chapter, {}).setdefault(section, {})
        if line == '-':
            line = f"w{sum(n.startswith('w') for n in verses) + 1}"
        assert line not in verses, place
        verses[line] = ' / '.join(tidied(h, work.get('language') == 'de') for h in halves)
    for chapter, sections in chapters.items():
        yield f'<div type="textpart" subtype="chapter" n="{chapter}">\n'
        for section, verses in sections.items():
            yield f'<div type="textpart" subtype="section" n="{section}">\n'
            yield from (f'<l n="{n}">{escape(verse, False)}</l>\n' for n, verse in verses.items())
            yield '</div>\n'
        yield '</div>\n'


def retelling(work, page):
    """A poem that retells the Persian one freely and in an order of its own, from a table with a verse in each row: the
    place in the Persian text, the page of the book, the verse and the note on it. A place is a whole section, `7.2`, or
    some couplets of it, `19.2.38-47`; what is not in the Persian text is `w1`. The verses of a place are one passage."""
    found = {}
    last = None
    for row in page.rstrip('\n').split('\n')[1:]:
        place, _, verse, note = row.split('\t')
        assert place == last or place not in found, place
        found.setdefault(place, []).append(marked(verse, [note] if note else []))
        last = place
    for place, lines in found.items():
        levels = place.split('.')
        yield from (f'<div type="textpart" subtype="{kind}" n="{n}">\n' for kind, n in zip(('chapter', 'section', 'couplets'), levels))
        yield '<ab>' + ' /\n'.join(lines) + '</ab>\n' + '</div>\n' * len(levels)


def prose(work, page):
    """A prose work in the translator's order, from a table with a piece in each row: the place in the Persian text, the
    page of the book, `title` for a heading or `+` if the piece goes on in the printed paragraph before, and the text with
    its notes in braces. A place is a paragraph, `rokn.2.67.8`, or several, `onvan.1.8.1-5`. The pieces of a place are one
    passage."""
    found, last = {}, None
    for row in page.rstrip('\n').split('\n')[1:]:
        place, _, kind, text = row.split('\t')
        assert place == last or place not in found, place
        assert kind in ('', '+', 'title') and '{' not in re.sub(r'{[^{}]*}', '', text), row
        last = place
        text = re.sub(r'{([^{}]*)}', r'<note>\1</note>', escape(text, False))
        found.setdefault(place, []).append(f"<{'head' if kind == 'title' else 'p'}>{text}</{'head' if kind == 'title' else 'p'}>\n")
    for place, pieces in found.items():
        levels = place.split('.')
        yield from (f'<div type="textpart" n="{n}">\n' for n in levels)
        yield ''.join(pieces) + '</div>\n' * len(levels)


def header(work):
    german = work.get('language') == 'de'
    licence = ('<licence target="https://creativecommons.org/licenses/by-sa/3.0/us/">CC BY-SA 3.0 US</licence>' if 'perseus' in work
               else '<licence target="https://creativecommons.org/publicdomain/mark/1.0/">Public domain</licence>')
    beyond = ('what the translator has beyond the Persian text has numbers with a w. The poems stand in his order.' if 'perseus' in work
              else 'he retells it in an order of his own, and what is not in it has numbers with a w.' if work['form'] == 'retelling'
              else 'the translation is an abridgement in an order of its own, and a passage may have the numbers of several paragraphs. The preface is left out.' if work['form'] == 'prose'
              else 'what the translator has beyond the Persian text has numbers with a w. Preface and footnotes are left out.' if 'table' in work
              else 'what the translator has beyond the Persian couplet stands with the one before. Prefaces are left out.')
    source = (f"the Perseus Digital Library has it ({work['perseus']}.xml in PerseusDL/canonical-farsiLit),\n"
              'prepared by Maryam Foradi and Saeed Majidi, with some errors corrected' if 'perseus' in work
              else f"programs read it from {['a scan', 'two scans', 'three scans'][work['scans'].count(',')]} of the printed book in the Internet Archive\n({work['scans']}), {work.get('compared', 'three readings')} that were compared word by word" if 'table' in work
              else f"somebody typed it for the Internet Archive ({work['archive']}),\ncorrected after the printed book" if 'archive' in work
              else f"volunteers transcribed it for Project Gutenberg\n(no. {work['gutenberg']})")
    people = ''.join(f'<editor role="translator">{escape(p)}</editor>' for p in work['translators'])
    return f'''<?xml version="1.0" encoding="UTF-8"?>
<TEI xmlns="http://www.tei-c.org/ns/1.0">
<teiHeader><fileDesc>
<titleStmt><title>{escape(work['title'])}</title><author>{escape(work['author'])}</author>{people}</titleStmt>
<publicationStmt><availability>{licence}</availability></publicationStmt>
<sourceDesc><bibl>{escape(work['source'])}</bibl></sourceDesc>
</fileDesc>
<encodingDesc><p>Made by tool/persian_tei.py of CrispFolio from the text as {source}. The numbers are those of the Persian text of this program, not of the book:
{beyond}</p></encodingDesc>
</teiHeader>
<text xml:lang="{'deu' if german else 'eng'}"><body>
<div type="translation" xml:lang="{'deu' if german else 'eng'}">
'''


def convert(work, page):
    body = {'story': story, 'chapters': chapters, 'poems': poems, 'tales': tales, 'quatrains': quatrains, 'stanzas': stanzas,
            'selections': selections, 'divan': divan, 'table': table, 'retelling': retelling, 'prose': prose}[work['form']](work, page)
    return header(work) + ''.join(body) + '</div>\n</body></text>\n</TEI>\n'


def main():
    folder, target, *only = sys.argv[1:]
    with open(os.path.join(HERE, 'persian_translations_works.json')) as f:
        works = json.load(f)['works']
    for work in works:
        # Independent historical OCR is mirrored byte-for-byte, not converted to aligned TEI.
        if work.get('form') == 'raw-ocr':
            continue
        if only and work['id'] not in only:
            continue
        if 'archive' in work:
            with zipfile.ZipFile(os.path.join(folder, f"{work['archive']}.epub")) as book:
                tei = convert(work, book)
        else:
            name = f"{work['perseus']}.xml" if 'perseus' in work else work['table'] if 'table' in work else f"{work['gutenberg']}.html"
            with open(os.path.join(folder, name), encoding='utf-8') as f:
                tei = convert(work, f.read())
        ET.fromstring(tei.encode())
        path = os.path.join(target, work['file'])
        os.makedirs(os.path.dirname(path), exist_ok=True)
        with open(path, 'w', encoding='utf-8') as f:
            f.write(tei)
        print(work['id'], len(tei), tei.count('<l n='), tei.count('<note>'), sep='\t')


if __name__ == '__main__':
    main()
