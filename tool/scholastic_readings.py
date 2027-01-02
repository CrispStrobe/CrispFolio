"""Reviewed Scotist commentaries and Bernardus Silvestris, Latin Chartres tradition."""
import hashlib
import html
from pathlib import Path
import re
import time
import urllib.request
import xml.etree.ElementTree as ET

TEI = '{http://www.tei-c.org/ns/1.0}'
XML = '{http://www.w3.org/XML/1998/namespace}'
NCSA = 'https://creativecommons.org/licenses/by-nc-sa/4.0/'
BYSA = 'https://creativecommons.org/licenses/by-sa/4.0/'
SCTA = (
    ('hicjds', 'antony-hickey', 'Antony Hickey',
     'Commentarius in Quartum Librum Sententiarum Scoti', 'Vives, Paris, 1894, vols. 16–21', '1894',
     167, 19282450, '22d28bb9d8b83b3e12d1a494b725e1cc6648b7036ec70150e02287b05bb1af7e'),
    ('mm30o9', 'franciscus-lychetus', 'Franciscus Lychetus',
     'Commentarius in Commentarium in Libros Sententiarum Scoti', 'Vives, Paris, 1891–94, vols. 8–12 and 15', '1891–1894',
     119, 12454750, '0cb101180173f8ad456079b4c697dd286bae3591e965f0de40e0f99b5df17231'),
    ('pondsc', 'joannes-poncius', 'Joannes Poncius',
     'Supplementum Commentariorum Lycheti in Libros Sententiarum Scoti', 'Vives, Paris, 1894, vol. 15', '1894',
     10, 5312864, '6d7725b1de1c2caf5ccfff8640dbc3a9e0b812ae57c32f9dec7fab9d47273a26'),
    ('qrdBas', 'john-of-bassolis', 'John Bassolis',
     'Commentarius in libros Sententiarum', 'Paris, 1517, vols. 1–4', '1517',
     292, 16903141, 'caa5191f36bc030c67998664edaff05d5df43428b64b9784c538b8a6e3c03740'),
)
BERNARD = 'https://la.wikisource.org/w/index.php?title=Cosmographia_(Bernardus)&oldid=252944'


def _read(cached, name, url, size, digest):
    if cached is not None:
        raw = (Path(cached) / name).read_bytes()
    else:
        request = urllib.request.Request(url, headers={
            'User-Agent': 'CrispFolio/0.1 (https://github.com/CrispStrobe/CrispFolio)'})
        for i in range(3):
            try:
                with urllib.request.urlopen(request, timeout=180) as response:
                    raw = response.read(size + 1)
                if raw:
                    break
            except OSError:
                if i == 2:
                    raise
            time.sleep(i+1)
    if len(raw) != size or hashlib.sha256(raw).hexdigest() != digest:
        raise ValueError('Reviewed source or digest changed: '+name)
    return raw


def _commentary(cached, spec):
    ident, author_id, author, title, edition, year, n, size, digest = spec
    url = f'https://scta.info/api/corpus/v1/texts/{ident}?format=xml'
    raw = _read(cached, ident+'.xml', url, size, digest)
    if re.search(rb'<!\s*(?:DOCTYPE|ENTITY)\b', raw, re.I):
        raise ValueError('Unsafe source XML')
    root = ET.fromstring(raw)
    if root.tag != TEI+'teiCorpus' or len(root) != n:
        raise ValueError('Wrong number of SCTA components')
    for doc in root:
        head = doc.find(TEI+'teiHeader')
        if doc.tag != TEI+'TEI' or len(doc.findall(TEI+'teiHeader')) != 1:
            raise ValueError('Expected a single header per SCTA document')
        header = ET.tostring(head, encoding='unicode')
        grants = set(re.findall(r'https?://creativecommons\.org/((?:licenses|publicdomain)/[a-z-]+/[0-9.]+)',header))
        if (grants != {'licenses/by-nc-sa/4.0'} or re.search(
                r'research.only|no.derivatives|all rights reserved|by[- ](?:nc[- ])?nd\b', header, re.I)):
            raise ValueError('Conflicting or missing licence')
        if not any(''.join(body.itertext()).strip() for body in doc.iter(TEI+'body')):
            raise ValueError('Empty SCTA component')
    meta = dict(author_id=author_id, author=author, title=title, work='scta-'+ident.lower(),
                source='scta-reading', edition=edition+' · SCTA reading text', year=year,
                credit='Jeffrey C. Witt, transcription editor and TEI encoder, Scholastic Commentaries and Texts Archive (SCTA), CC BY-NC-SA 4.0',
                source_url='https://scta.info/resource/'+ident, rights_uri=NCSA,
                rights_evidence='https://scta.info/community/policy/cla/', licence='CC-BY-NC-SA-4.0',
                language='la', tier='B', quality='reading-text-tei', components=n,
                notes=f'SCTA reading text, {n} TEI components with draft status. Original XML unchanged. Check uncertain readings against the cited historical print.',
                download_url=url, source_sha256=digest, source_bytes=size,
                reader_id='scta.'+ident.lower())
    return meta, raw


def _tag(parent, name, text=None, **attrs):
    child = ET.SubElement(parent, TEI+name, attrs)
    child.text = text
    return child


def _cosmographia(cached):
    size = 120482
    digest = 'abef41ac4f09482f7bb61346f83a15f777f508f7a85ddbb78746f9517347019c'
    url = BERNARD+'&action=raw'
    source = _read(cached, 'cosmographia-252944.wiki', url, size, digest).decode('utf-8')
    preface, text = source.split('===Dedicatio===')
    if not all(token in preface for token in ('Scriptor=Bernardus Silvestris', 'Editio=Barach, 1876',
                                               'archive.org/details/bibliothecaphilo01inns')):
        raise ValueError('Unexpected edition')
    title = 'Cosmographia (De mundi universitate) — Megacosmus et Microcosmus'
    credit = 'Bernardus Silvestris, Barach edition (1876). Latin Wikisource contributors, revision 252944, CC BY-SA 4.0. '+BERNARD
    notes = ('Both books and dedication as transcribed on Latin Wikisource. TEI conversion preserves the source wording, '
             'verse lines and section divisions, normalizes whitespace and removes formatting markup. '
             'Verse references follow line order and were cross-checked against 197 source markers. '
             'Prose transcription contains apparent errors, particularly in Microcosmus. No silent corrections. '
             'Associated with the Chartres tradition. The dedication addresses Thierry of Chartres.')
    root = ET.Element(TEI+'TEI', {XML+'id':'cosmographia-252944', XML+'lang':'la'})
    desc = _tag(_tag(root, 'teiHeader'), 'fileDesc')
    stmt = _tag(desc, 'titleStmt')
    _tag(stmt, 'title', title)
    _tag(stmt, 'author', 'Bernardus Silvestris')
    pub = _tag(desc, 'publicationStmt')
    _tag(pub, 'publisher', 'CrispFolio')
    _tag(_tag(pub, 'availability'), 'licence', 'CC BY-SA 4.0', target=BYSA)
    bib = _tag(_tag(desc,'sourceDesc'), 'bibl')
    _tag(bib, 'ref', credit, target=BERNARD)
    _tag(bib, 'ref', 'Source print', target='https://archive.org/details/bibliothecaphilo01inns/page/n9/mode/1up')
    _tag(bib, 'note', notes)
    body = _tag(_tag(root,'text'), 'body')
    section = _tag(body, 'div', type='dedication', n='dedicatio')
    _tag(section, 'head', 'Dedicatio')
    book = None
    poems = []
    chapters = []
    poem = None
    markers = line_no = paragraphs = 0
    for line in text.splitlines():
        s = line.strip()
        if not s:
            continue
        if s in ('==Megacosmus ==', '==Microcosmus=='):
            name = s.strip('= ')
            book = _tag(body,'div',type='book', n=str(len(chapters)+1))
            chapters.append([])
            _tag(book,'head',name)
            continue
        if m := re.fullmatch(r'===([IVX]+)===', s):
            chapters[-1].append(m[1])
            section = _tag(book, 'div', type='chapter', n=m[1])
            _tag(section, 'head', m[1])
            continue
        if s == '<poem>':
            poem = _tag(section, 'lg')
            line_no = 0
            continue
        if s == '</poem>':
            poems.append(line_no)
            poem = None
            continue
        if poem is not None:
            line_no += 1
            if m := re.match(r'\{\{Versus\|(\d+)\}\}', s):
                if int(m[1]) != line_no:
                    raise ValueError('Source verse anchor mismatch')
                s = s[m.end():]
                markers += 1
        # Angle brackets in the remaining text mark scholarly supplements.
        # Store them as literal text, never attempt to parse them as XML.
        s = ' '.join(html.unescape(s).replace("''", '').split())
        if '{{' in s or '[[' in s or not s:
            raise ValueError('Unexpected wikitext')
        if poem is not None:
            _tag(poem, 'l', s, n=str(line_no))
        else:
            _tag(section, 'p', s)
            paragraphs += 1
    roman = 'I II III IV V VI VII VIII IX X XI XII XIII XIV'.split()
    if (chapters != [roman[:4], roman] or poems != [66,482,20,54,32,50,54,64,182]
            or markers != 197 or poem is not None):
        raise ValueError('Cosmographia coverage mismatch')
    meta = dict(author_id='bernardus-silvestris', author='Bernardus Silvestris', work='cosmographia',
                source='la-wikisource-252944', title=title, edition='Barach 1876 · Latin Wikisource transcription',
                year='1876', credit=credit, source_url=BERNARD, rights_uri=BYSA, rights_evidence=BERNARD,
                licence='CC-BY-SA-4.0', language='la', tier='B', quality='historical-transcription-tei',
                notes=notes, download_url=url, source_sha256=digest, source_bytes=size,
                prose_paragraphs=paragraphs, verse_lines=sum(poems), source_revision=252944)
    return meta, ET.tostring(root, encoding='utf-8', xml_declaration=True)


def acquire(cached=None):
    """Return all four existing SCTA readings plus a new Chartres witness."""
    return [_commentary(cached, spec) for spec in SCTA] + [_cosmographia(cached)]
