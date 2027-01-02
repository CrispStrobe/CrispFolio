"""ReM manuscript and edition reading texts, with aligned references across versions."""
from concurrent.futures import ThreadPoolExecutor
from hashlib import sha256
from html.parser import HTMLParser
from io import BytesIO
from pathlib import Path
import re
from publish_scta_priority import read as read_remote
import xml.etree.ElementTree as ET

BASE = 'https://linguistics.rub.de/rem/'
EVIDENCE = BASE + 'access/index.html'
DETAILS = BASE + 'corpus/details.html'
RIGHTS = 'https://creativecommons.org/licenses/by-sa/4.0/'
LICENCE = 'CC-BY-SA-4.0'
PREAMBLE = (b'This is XeTeX, Version 3.141592653-2.6-0.999993 (TeX Live 2022/dev/Debian) '
            b'(preloaded format=xelatex)\n restricted \\write18 enabled.\nentering extended mode\n')
CREDIT = ('Adam Roussel, Thomas Klein, Stefanie Dipper, Klaus-Peter Wegera and Claudia Wich-Reif '
          '(2024), Referenzkorpus Mittelhochdeutsch (1050–1350), project citation v2.1, '
          'ISLRN 937-948-254-174-0. Reading-text export labelled v2.0. CC BY-SA 4.0.')
READINGS = {
    'dipl': ('Diplomatischer Lesetext', 'diplomatic'),
    'mod': ('Modernisierter Lesetext', 'modernized'),
    'norm': ('Normalisierter Lesetext', 'normalized'),
}
# Printed titles and limits are the actual reading-text exports. Metadata at the
# corpus site can give different endpoints. Keep anonymous sources anonymous.
WORKS = {
    'M340': ('johannes-tauler', 'Johannes Tauler', 'Johannes Tauler: Predigten (W2)',
             'Wien, ÖNB Cod. 2744', 3139, '1r,1', '178r,16',
             'Actual export runs 1r,1–27v,1, 78v,20–105r,20 and 152v,1–178r,16. '
             'These limits differ from the current ReM catalogue.'),
    'M322': ('nikolaus-von-strassburg','Nikolaus von Straßburg','Nikolaus von Straßburg: Predigten (C)',
             'St. Florian, Stiftsbibliothek Cod. XI 284', 4382, '37ra,1', '85rb,3',
             'ReM marks 51vb,14–72ra,1 as pre-edited. The normalized export is held '
             'because it has 1,849 placeholder-only reference blocks.'),
    'M523': ('hugo-von-konstanz','Hugo von Konstanz','Hugo von Konstanz: Predigten',
             'Karlsruhe, Landesbibliothek Cod. St. Georgen 31', 1154, '133r,1', '177r,9',
             'ReM reports that correction is still outstanding.'),
    'M113': ('anonymous','Anonymous','St. Trudperter Hohes Lied (A)',
             'Wien, ÖNB Cod. 2719', 1358, '1r,1', '111v,15',
             'Three selections, 1r,1–10v,17, 45v,2–55v,12 and 101r,6–111v,15.'),
    'M113Y': ('anonymous','Anonymous','St. Trudperter Hohelied (A)',
              'Wien, ÖNB Cod. 2719', 1521, '10v,18', '45v,1',
              'Further section of the same manuscript as M113. The three consecutive '
              'source labels 33r,15 are grouped under that reference, including two '
              'empty continuations in the modernized source.'),
    'M547': ('anonymous','Anonymous','Kölner Klosterpredigten',
             'Philipp Strauch, Niederdeutsches Jahrbuch 37 (1911)', 1025, '21,1', '48,44',
             'Edition page and line references. The text jumps from 28,21 to 32,1. '
             'ReM marks correction only through 40,16.'),
    'M076A': ('anonymous','Anonymous','Gebetbuch Hildegard von Bingen (Bildbeischriften)',
              'München, Bayerische Staatsbibliothek Clm 935', 73, '2r,1', '72r,1',
              'Anonymous text captions only. Hildegard occurs in the manuscript title.'),
    'M076B': ('anonymous','Anonymous','Gebetbuch Hildegard von Bingen (Mariengebete)',
              'München, Bayerische Staatsbibliothek Clm 935', 18, '23r,1', '24r,7',
              'Anonymous Marian prayers. Hildegard occurs in the manuscript title.'),
}


class Grants(HTMLParser):
    def __init__(self):
        super().__init__()
        self.urls = set()

    def handle_starttag(self, name, attrs):
        tag = dict(attrs)
        if name == 'a' and tag.get('rel') == 'license':
            self.urls.add(tag.get('href','').replace('http:', 'https:').rstrip('/')+'/')


def check_rights(page):
    grants = Grants()
    grants.feed(page.decode('utf-8'))
    if grants.urls != {RIGHTS}:
        raise ValueError('missing or changed ReM licence')


def extract(raw):
    import pypdf
    if pypdf.__version__ != '6.21.4':
        raise ValueError('ReM conversion requires pypdf 6.21.4')
    # The official PDFs contain exactly this 155-byte XeTeX log before %PDF.
    # Do not attempt to repair arbitrary leading content or execute it.
    pdf = raw.removeprefix(PREAMBLE)
    if not pdf.startswith(b'%PDF-') or not pdf.rstrip().endswith(b'%%EOF'):
        raise ValueError('invalid ReM PDF')
    parts = pypdf.PdfReader(BytesIO(pdf)).pages
    return [p.extract_text(extraction_mode='layout') for p in parts]


def parse(ident, kind, pages):
    _, _, title, _, count, first, last, _ = WORKS[ident]
    heading = ident + ': ' + title
    footer = 'Referenzkorpus Mittelhochdeutsch v2.0 (https://linguistics.rub.de/rem)'
    marker = re.compile(r'^(\d+(?:[rv][ab]?)?,\d+)(?: (.*))?$')
    blocks = []
    for no, page in enumerate(pages, 1):
        lines = [' '.join(line.split()) for line in page.splitlines() if line.strip()]
        if (not lines or lines[0] != heading+' '+READINGS[kind][0] or lines[-1] != footer+' '+str(no)):
            raise ValueError(f'wrong ReM identity or page order: {ident} {kind} {no}')
        lines = lines[1:-1]
        if no == 1 and (not lines or lines.pop(0) != heading):
            raise ValueError('missing ReM heading')
        for line in lines:
            m = marker.fullmatch(line)
            if m:
                ref, contents = m[1], m[2] or ''
                if blocks and blocks[-1][0] == ref:
                    if (ident, ref) != ('M113Y', '33r,15'):
                        raise ValueError('unexpected duplicate ReM reference')
                    blocks[-1][1].append(contents)
                else:
                    blocks.append((ref,[contents]))
            elif blocks:
                blocks[-1][1][-1] += ' '+line
            else:
                raise ValueError('unreferenced text')
    if (len(blocks) != count or len({r for r,_ in blocks}) != count or
            blocks[0][0] != first or blocks[-1][0] != last or
            any(not ''.join(parts).strip() for _,parts in blocks)):
        raise ValueError('ReM reference extent changed '+ident)
    if ident == 'M113Y' and len(dict(blocks)['33r,15']) != 3:
        raise ValueError('M113Y repeated label changed')
    return blocks


def make(ident, kind, raw, pages):
    author_id, author, title, shelfmark, count, first, last, scope = WORKS[ident]
    label, reading = READINGS[kind]
    blocks = parse(ident, kind, pages)
    url = BASE+'pub/texts/'+ident+'_'+kind+'.pdf'
    source_url = DETAILS+'#'+ident
    edition = f'ReM {ident} · {shelfmark} · {label}'
    notes = (f'{reading.capitalize()} Middle High German reading text, {count} reference blocks '
             f'from {first} to {last} in {len(pages)} PDF pages. {scope} '
             'Text-only TEI conversion of the project’s born-digital PDF. '
             'Layout whitespace collapsed and wrapped lines joined. '
             'Exported spellings, gaps, punctuation and special glyphs retained. '
             'No independent proofreading or completeness claim.')
    meta = dict(author_id=author_id, author=author, work='rem-'+ident.lower(),
                source='rem-2-0-'+kind, title=title, edition=edition, year='',
                credit=CREDIT, source_url=source_url, rights_uri=RIGHTS,
                rights_evidence=EVIDENCE, licence=LICENCE, language='gmh', tier='B',
                quality=reading+'-transcription-pdf-text-excerpt', notes=notes,
                download_url=url, source_sha256=sha256(raw).hexdigest(),
                source_bytes=len(raw), blocks=count, source_pages=len(pages),
                first=first, last=last, reading=kind,
                references_sha256=sha256('\n'.join(r for r,_ in blocks).encode()).hexdigest())
    # Explicit default namespace keeps output independent of other importers'
    # ElementTree namespace registrations.
    tei = ET.Element('TEI', {'xmlns':'http://www.tei-c.org/ns/1.0',
                             'xml:id':ident+'-'+kind, 'xml:lang':'gmh'})
    add = ET.SubElement
    header = add(add(tei, 'teiHeader'), 'fileDesc')
    stmt = add(header,'titleStmt')
    add(stmt,'title').text = title+' · '+label
    add(stmt,'author').text = author
    resp = add(stmt,'respStmt')
    add(resp,'resp').text = 'Reading-text export'
    add(resp,'name').text = CREDIT
    pub = add(header,'publicationStmt')
    add(pub,'publisher').text = 'CrispFolio, text-only TEI conversion'
    add(add(pub,'availability'),'licence',target=RIGHTS).text = LICENCE
    bib = add(add(header,'sourceDesc'),'bibl')
    add(bib,'title').text = edition
    for target in (source_url, url, EVIDENCE):
        add(bib,'ref',target=target).text = target
    add(bib,'note',type='scope').text = notes
    body = add(add(tei,'text'),'body')
    for n,(ref,parts) in enumerate(blocks,1):
        p = add(body,'p',{'n':ref, 'xml:id':f'{ident}-ref-{n}'})
        p.text = parts[0]
        for extra in parts[1:]:
            add(p,'lb',n=ref).tail = ' '+extra if extra else ''
    return meta, ET.tostring(tei,encoding='utf-8',xml_declaration=True)


def acquire(cached=None):
    def read(name, url):
        if cached is not None:
            return (Path(cached)/name).read_bytes()
        return read_remote(url)
    check_rights(read('rem-access-index', EVIDENCE))
    catalog = read('rem-corpus-details', DETAILS).decode('utf-8')
    results = []
    def fetch(item):
        ident,kind = item
        name = f'{ident}_{kind}.pdf'
        if 'id="'+ident+'"' not in catalog or '/'+name+'"' not in catalog:
            raise ValueError('ReM download no longer listed')
        return read(name,BASE+'pub/texts/'+name)
    items = [(i,k) for i in WORKS for k in READINGS if (i,k) != ('M322','norm')]
    hashes = {}
    with ThreadPoolExecutor(max_workers=3) as pool:
        for (ident,kind),raw in zip(items,pool.map(fetch,items)):
            meta,tei = make(ident,kind,raw,extract(raw))
            digest = meta['references_sha256']
            if hashes.setdefault(ident,digest) != digest:
                raise ValueError('ReM readings disagree on reference sequence')
            results.append((meta,tei))
    return results
