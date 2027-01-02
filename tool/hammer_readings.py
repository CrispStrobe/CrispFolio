"""Proofread historical texts by Hammer-Purgstall and translations involving him."""
import hashlib
import html
import re
from publish_scta_priority import read as read_remote
from xml.etree import ElementTree as ET

HAMMER = ('joseph-von-hammer-purgstall', 'Joseph von Hammer-Purgstall')
EVLIYA = ('evliya-celebi', 'Evliya Çelebi')
TRAVELS = 'Narrative of Travels in Europe, Asia, and Africa, in the Seventeenth Century'
DATA = {
    '31713': (HAMMER, 'geschichte-der-ilchane-1', 'Geschichte der Ilchane, das ist der Mongolen in Persien, Bd. I',
              'Darmstadt, Carl Wilhelm Leske, 1842', 'de', '', 'Wolfgang Menges, Karl Eichwalder, Carl Hudkins',
              'First volume only, with five books and four supplements. The transcription incorporates printed errata.', 779),
    '53023': (HAMMER, 'geschichte-der-assassinen', 'The History of the Assassins, Derived from Oriental Sources',
              'London, Smith and Elder, 1835', 'en', 'Oswald Charles Wood', 'Turgut Dincer',
              'Historical English translation from German, including seven books, authorities and notes.', 303),
    '53597': (EVLIYA, 'narrative-of-travels-1', TRAVELS + ', Vol. I',
              'London, Oriental Translation Fund, 1834', 'en', HAMMER[1], 'Turgut Dincer, Les Galloway',
              'Abridged historical English translation from Ottoman Turkish. Volume I of the translation.', 8),
    '54255': (EVLIYA, 'narrative-of-travels-2', TRAVELS + ', Vol. II',
              'London, Oriental Translation Fund, 1850', 'en', HAMMER[1], 'Turgut Dincer, Les Galloway',
              'Abridged historical English translation from Ottoman Turkish. Volume II of the translation.', 0),
    '56464': (('mohammed-fasli','Mohammed Fasli'), 'gul-and-bulbul', 'The Rose and the Nightingale (Gül and Bülbül)',
              'Turkish Literature, revised edition, New York, P. F. Collier & Son, copyright 1901', 'en',
              'J. von Hammer-Purgstall and Epiphanius Wilson', 'Juliet Sutherland, Chuck Greif',
              'Only the metrical translation in the anthology, credited as printed. Stanzas and verse line breaks retained.', 0),
}


def clean(s):
    return ' '.join(s.split())


def parsed(data):
    s=data.decode('utf-8')
    body=s.split('<body>',1)[1].split('</body>')[0]
    body=re.sub(r'&([a-zA-Z0-9]+);',lambda m:m[0] if m[1] in ('amp','lt','gt','apos','quot') else html.unescape(m[0]),body)
    if '<!DOCTYPE' in body or '<!ENTITY' in body:
        raise ValueError('unexpected declaration')
    return ET.fromstring('<body>'+body+'</body>')


def extract(ident,raw,record):
    (author_id,author),work,title,edition,language,translator,proofreaders,scope,count=DATA[ident]
    if b'Public domain in the USA' not in record or ('/ebooks/'+ident).encode() not in record:
        raise ValueError('missing edition-specific public domain notice')
    root=parsed(raw)
    headings=list(root.iter('h2'))
    blocks=list(root)
    if ident=='56464':
        if 'THE ROSE AND THE NIGHTINGALE' not in ''.join(headings[-2].itertext()):
            raise ValueError('anthology structure changed')
        blocks=blocks[blocks.index(headings[-2]):blocks.index(headings[-1])]
        while ''.join(blocks[-1].itertext()).strip().strip('[]').isdigit():
            blocks.pop()
    else:
        first=next(i for i,e in enumerate(blocks) if e.tag=='h1' and not e.get('class'))
        last=next(i for i,e in enumerate(blocks) if e.get('class') in ('ppnote','transnote'))
        blocks=blocks[first:last]
    root[:]=blocks
    full=clean(' '.join(root.itertext()))
    expected={'31713':['Erster Band.', 'Mit vier Beilagen.', '1842.', 'Fünftes Buch.', 'IV. Beilage.'],
              '53023':['OSWALD CHARLES WOOD','1835.', 'BOOK VII.','AUTHORITIES.'],
              '53597':['EVLIYÁ EFENDÍ.', 'M.DCCC.XXXIV.', 'SECTION XXX.'],
              '54255':['EVLIYA EFENDI.', 'M.DCCC.L.', 'JOURNEY TO BRUSSA.'],
              '56464':['M O H A M M E D F A S L I','Hammer-Purgstall and Epiphanius Wilson','The Close of the Book']}
    for marker in expected[ident]:
        if marker not in full:
            raise ValueError('missing edition marker '+marker)
    url='https://www.gutenberg.org/ebooks/'+ident
    download=f'https://www.gutenberg.org/files/{ident}/{ident}-h/{ident}-h.htm'
    credit=f'{author}, {edition}. '+(f'Translation: {translator}. ' if translator else '')+f'E-text: {proofreaders} and the Online Distributed Proofreading Team.'
    tei=ET.Element('TEI',{'xmlns':'http://www.tei-c.org/ns/1.0','xml:lang':language,'xml:id':'text-'+ident})
    fd=ET.SubElement(ET.SubElement(tei,'teiHeader'),'fileDesc')
    ts=ET.SubElement(fd,'titleStmt')
    ET.SubElement(ts,'title').text=title
    ET.SubElement(ts,'author').text=author
    if translator:
        ET.SubElement(ts,'editor',role='translator').text=translator
    av=ET.SubElement(ET.SubElement(fd,'publicationStmt'),'availability')
    ET.SubElement(av,'p').text='Public-domain historical text. Text-only conversion by CrispFolio.'
    ET.SubElement(ET.SubElement(fd,'sourceDesc'),'bibl').text=credit+' '+scope
    body=ET.SubElement(ET.SubElement(tei,'text'),'body')
    footnotes={}
    for elt in root.iter('div'):
        if elt.get('class')=='footnote':
            key=next(x.get('id') for x in elt.iter('a') if x.get('id','').startswith('Footnote_'))
            if key in footnotes:
                raise ValueError('duplicate note '+key)
            footnotes[key]=elt
    if len(footnotes)!=count:
        raise ValueError('note count changed')
    used=set()
    def append(target,text):
        if not text:
            return
        if len(target):
            target[-1].tail=(target[-1].tail or '')+text
        else:
            target.text=(target.text or '')+text
    def inline(e,target):
        cl=e.get('class','')
        if cl=='pagenum':
            anchor=next((x.get('id') for x in e.iter() if x.get('id')),None)
            if not anchor:
                raise ValueError('page without anchor')
            ET.SubElement(target,'pb',n=anchor.split('_',1)[-1])
        elif cl=='fnanchor':
            ref=e.get('href')[1:]
            used.add(ref)
            foot=footnotes[ref]
            label=clean(''.join(e.itertext())).strip('[]')
            val=clean(' '.join(''.join(x.itertext()) for x in foot))
            val=re.sub(r'^\[?'+re.escape(label)+r'\]?\s*','',val)
            if not val:
                raise ValueError('empty note')
            ET.SubElement(target,'note',n=label).text=val
        elif e.tag=='br':
            ET.SubElement(target,'lb')
            append(target,' ')
        elif e.tag=='img':
            append(target,e.get('alt',''))
        else:
            append(target,e.text)
            for x in e:
                inline(x,target)
                append(target,x.tail)
    def walk(e):
        cl=e.get('class','')
        if cl in ('footnote','footnotes','figcenter') or e.tag in ('hr','img'):
            return
        if e.tag in ('h1','h2','h3','p','li','tr') or cl in ('stanza','sidenote','pagenum'):
            if clean(''.join(e.itertext()))=='FOOTNOTES:':
                return
            t=ET.Element('p')
            if e.tag.startswith('h') or cl=='sidenote':
                t.set('type','heading' if cl!='sidenote' else 'marginal')
            if e.tag=='tr':
                for i,cell in enumerate(e):
                    if i: append(t,' | ')
                    inline(cell,t)
            elif cl=='stanza':
                t.set('type','stanza')
                for i,line in enumerate(e):
                    if i and line.tag=='div':
                        ET.SubElement(t,'lb')
                        append(t,' ')
                    inline(line,t)
                    append(t,line.tail)
            else:
                inline(e,t)
            if not clean(''.join(t.itertext())):
                body.extend(t.findall('pb'))
                return
            t.set('n',str(len(body)+1))
            body.append(t)
        elif e.tag in ('body','blockquote','div','table','ol','ul'):
            if (e.text or '').strip() or any((x.tail or '').strip() for x in e):
                raise ValueError('unhandled block text '+e.tag)
            for child in e:
                walk(child)
        elif ''.join(e.itertext()).strip():
            raise ValueError('unknown block '+e.tag)
    walk(root)
    if used!=set(footnotes):
        raise ValueError('unlinked notes')
    text=clean(' '.join(body.itertext()))
    if 'gutenberg' in text.lower() or len(text)<100000:
        raise ValueError('contaminated or truncated text')
    data=ET.tostring(tei,encoding='utf-8',xml_declaration=True)
    stats=dict(paragraphs=len(body.findall('p')),pages=len(list(body.iter('pb'))),distinct_notes=count,
               stanzas=len(body.findall("p[@type='stanza']")))
    meta=dict(author_id=author_id,author=author,work=work,source='proofread-'+ident,title=title,edition=edition,
              year=edition[-4:],credit=credit,source_url=url,rights_uri='https://creativecommons.org/publicdomain/mark/1.0/',
              rights_evidence=url,licence='LicenseRef-Public-Domain',language=language,tier='A',
              quality='historical-proofread-etext',notes=scope+' Historical text only. Source proofreading and spellings retained. Page anchors and linked notes preserved, tables flattened by row.',
              download_url=download,source_sha256=hashlib.sha256(raw).hexdigest(),source_bytes=len(raw),**stats)
    return meta,data


def acquire(cached=None):
    rows=[]
    for ident in DATA:
        def read(name,url):
            if cached:
                return (cached/name).read_bytes()
            return read_remote(url)
        raw=read(ident+'.html',f'https://www.gutenberg.org/files/{ident}/{ident}-h/{ident}-h.htm')
        info=read(ident+'.info','https://www.gutenberg.org/ebooks/'+ident)
        rows.append(extract(ident,raw,info))
    return rows
