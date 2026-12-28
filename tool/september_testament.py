#!/usr/bin/env python3
"""Divides Luther's New Testament of September 1522 into its books, chapters and verses.

    python3 -I tool/september_testament.py luther_septembertestament_1522.TEI-P5.xml OUTPUT

The Deutsches Textarchiv has the whole print in one TEI file and marks in notes where each verse
begins, with a link to a Bible of today. The print itself has no verses. Here the notes are the
beginnings of the verses, and nothing else is changed: the words, Luther's glosses in the margin,
the abbreviations with their expansions and the pages. His prefaces are one more file, `prefaces`.
"""
import copy
import os
import re
import sys
import unicodedata
import xml.etree.ElementTree as ET

TEI = 'http://www.tei-c.org/ns/1.0'
ID = '{http://www.w3.org/XML/1998/namespace}id'
BOOKS = dict(zip(
    ('Matthäus|Markus|Lukas|Johannes|Apostelgeschichte|Römer|1. Korinther|2. Korinther|Galater|Epheser|'
     'Philipper|Kolosser|1. Thessalonicher|2. Thessalonicher|1. Timotheus|2. Timotheus|Titus|Philemon|'
     '1. Petrus|2. Petrus|1. Johannes|2. Johannes|3. Johannes|Hebräer|Jakobus|Judas|Offenbarung').split('|'),
    ('matthew mark luke john acts romans 1-corinthians 2-corinthians galatians ephesians philippians '
     'colossians 1-thessalonians 2-thessalonians 1-timothy 2-timothy titus philemon 1-peter 2-peter '
     '1-john 2-john 3-john hebrews james jude revelation').split(), strict=True))
# Verses that the source does not mark or marks with a wrong number: the mark before each, and the
# words with which it begins. Luke 17:36, Mark 11:26 and Revelation 21:26 are not in the print.
ABSENT = [
    ('Matthäus 16,21', 'Matthäus 16,22', 'Vnd Petrus nam yhn'),
    ('Lukas 1,2', 'Lukas 1,3', 'hab ichs auch fur gutt'),
    ('Lukas 1,24', 'Lukas 1,25', 'alſo hatt <lb/>\nmyr der herr'),
    ('Lukas 1,25', 'Lukas 1,26', 'Vnnd ym ſechſten mond'),
    ('Lukas 1,26', 'Lukas 1,27', 'zu ey-<lb/>\nner iungfrawen'),
    ('Lukas 1,27', 'Lukas 1,28', 'vñ<lb/>\nder Engel kam'),
    ('Lukas 1,28', 'Lukas 1,29', 'Da ſie aber yhn'),
    ('Lukas 1,60', 'Lukas 1,61', 'vnd<lb/>\nſie ſpꝛachen zu yhr'),
    ('Lukas 1,61', 'Lukas 1,62', 'Vñ ſie wincketen'),
    ('Lukas 1,62', 'Lukas 1,63', 'vñ er foddert'),
    ('Lukas 24,32', 'Lukas 24,33', 'vnd ſie ſtunden zu der'),
    ('2. Korinther 12,5', '2. Korinther 12,6', 'vnd ſo ich mich rhumen wolt'),
    ('2. Korinther 12,6', '2. Korinther 12,7', 'Vnd auff das ich mich nicht'),
]
WRONG = [
    ('Matthäus 6,31', 'Matthäus 6,35', 'Matthäus 6,32'),
    ('Markus 11,30', 'Markus 11,30', 'Markus 11,31'),
    ('Lukas 1,24', 'Lukas 1,29', 'Lukas 1,30'),
]
BLOCKS = {'text', 'body', 'div', 'p', 'lg', 'l'}


def name(e):
    return e.tag.split('}')[1] if isinstance(e.tag, str) else ''


def tag(kind, **attributes):
    return ET.Element(f'{{{TEI}}}{kind}', attributes)


def place(e):
    """The book, chapter and verse that begin at this note."""
    if name(e) != 'note' or e.get('type') != 'editorial':
        return None
    m = re.fullmatch(r'(.+?) (?:(\d+),)?(\d+)', ''.join(e.itertext()).strip())
    return (m[1], m[2] or '1', m[3]) if m else None


def join_words(root):
    """Joins the words that a line divides without a hyphen: `<orig>antwor</orig><reg>antwor-</reg>`."""
    for parent in list(root.iter()):
        for e in list(parent):
            if name(e) != 'choice' or [name(c) for c in e] != ['orig', 'reg']:
                continue
            word = ''.join(e[0].itertext())
            if ''.join(e[1].itertext()) != word + '-' or (e.tail or '').strip():
                continue
            at = list(parent).index(e)
            # Only notes in the margin can stand between the word and the new line.
            after = at + 1
            while after < len(parent) and name(parent[after]) == 'note' and not (parent[after].tail or '').strip():
                after += 1
            if after == len(parent) or name(parent[after]) != 'lb':
                continue
            parent[after].set('break', 'no')
            parent.remove(e)
            if at:
                parent[at - 1].tail = (parent[at - 1].tail or '') + word
            else:
                parent.text = (parent.text or '') + word


def add(parent, text):
    if not text:
        return
    if len(parent):
        parent[-1].tail = (parent[-1].tail or '') + text
    else:
        parent.text = (parent.text or '') + text


class Books:
    def __init__(self):
        self.books, self.verse, self.open, self.chapter = {}, None, [], None
        self.waiting = []  # what stands between a heading and the first verse under it

    def target(self):
        return self.open[-1] if self.open else self.verse

    def begin(self, book, chapter, verse, inline):
        body = self.books.setdefault(book, tag('body'))
        if self.chapter is None or self.chapter[0] != (book, chapter):
            self.chapter = (book, chapter), tag('div', type='chapter', n=chapter)
            body.append(self.chapter[1])
        self.verse = tag('ab', n=verse)
        for e in self.waiting:
            (self.chapter[1] if name(e) == 'head' else self.verse).append(e)
        self.waiting = []
        self.chapter[1].append(self.verse)
        self.open = []
        for e in inline:
            again = ET.Element(e.tag, {k: v for k, v in e.attrib.items() if k != ID})
            (self.open[-1] if self.open else self.verse).append(again)
            self.open.append(again)

    def text(self, s):
        if self.verse is not None:
            add(self.target(), s)
        elif s and s.strip():
            raise ValueError(f'Text before the first verse: {s[:60]!r}')

    def element(self, e):
        whole = copy.deepcopy(e)
        whole.tail = None
        if self.verse is None:
            self.waiting.append(whole)
        else:
            self.target().append(whole)

    def walk(self, e, inline):
        self.text(e.text)
        for c in e:
            at, kind = place(c), name(c)
            if at:
                self.begin(*at, inline)
            elif kind == 'head':
                if any(place(n) for n in c.iter()):
                    raise ValueError('A verse in a heading')
                head = copy.deepcopy(c)
                head.tail = None
                self.verse, self.open = None, []
                self.waiting.append(head)
            elif kind == 'fw' or not kind:
                pass
            elif kind == 'note' or not any(place(n) for n in c.iter()) and kind not in BLOCKS:
                self.element(c)
            elif kind in BLOCKS:
                self.walk(c, [])
                if self.verse is not None:
                    self.element(tag('lb'))
            else:
                again = ET.Element(c.tag, c.attrib)
                if self.verse is not None:
                    self.target().append(again)
                    self.open.append(again)
                self.walk(c, inline + [c])
                if self.open:
                    self.open.pop()
            self.text(c.tail)


def corrected(source):
    """[source] with the verses that it does not mark."""
    for before, wrong, right in WRONG:
        at = source.index(f'>{wrong}</ref>', source.index(f'>{before}</ref>') + 1)
        source = source[:at] + f'>{right}</ref>' + source[at + len(f'>{wrong}</ref>'):]
    for before, verse, words in ABSENT:
        start = source.index(f'>{before}</ref>')
        # The source writes ñ in both ways.
        at = max(source.find(w, start) for w in (words, unicodedata.normalize('NFD', words)))
        if not 0 < at - start < 1500:
            raise ValueError(f'{verse} is not after {before}')
        source = source[:at] + f'<note type="editorial"><ref>{verse}</ref></note>' + source[at:]
    return source


def divided(source):
    """The names and the TEI of the books and of the prefaces."""
    ET.register_namespace('', TEI)
    root = ET.fromstring(corrected(source).encode('utf-8'))
    join_words(root)
    text = root.find(f'{{{TEI}}}text')
    header = root.find(f'{{{TEI}}}teiHeader')
    books = Books()
    prefaces = tag('body')
    page = None

    def divide(e):
        """Books are the divisions with verses, and all others are prefaces."""
        nonlocal page
        for c in e:
            if name(c) in ('div', 'front', 'body', 'titlePage'):
                if any(place(n) for n in c.iter()):
                    if name(c) == 'body' or not is_book(c):
                        divide(c)
                    else:
                        if page is not None:
                            books.waiting.append(copy.deepcopy(page))
                        books.verse, books.open = None, []
                        books.walk(c, [])
                        if any(name(e) not in ('lb', 'pb') for e in books.waiting):
                            raise ValueError('Something after the last verse')
                        books.waiting = []
                        last = c.findall(f'.//{{{TEI}}}pb')
                        page = last[-1] if last else page
                    continue
                if page is not None:
                    prefaces.append(copy.deepcopy(page))
                prefaces.append(copy.deepcopy(c))
                last = c.findall(f'.//{{{TEI}}}pb')
                page = last[-1] if last else page
            elif name(c) == 'pb':
                page = c

    divide(text)
    for slug, body in [(BOOKS[b], body) for b, body in books.books.items()] + [('prefaces', prefaces)]:
        tei = tag('TEI')
        tei.append(copy.deepcopy(header))
        t = tag('text')
        tei.append(t)
        t.append(body)
        yield slug, ET.tostring(tei, encoding='utf-8', xml_declaration=True)


def is_book(div):
    """Whether all verses in [div] are of one book."""
    return len({at[0] for n in div.iter() if (at := place(n))}) == 1


if __name__ == '__main__':
    with open(sys.argv[1], encoding='utf-8') as f:
        for slug, tei in divided(f.read()):
            with open(os.path.join(sys.argv[2], slug + '.xml'), 'wb') as out:
                out.write(tei)
