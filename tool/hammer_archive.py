"""Graz correspondence and separately identified uncorrected historical OCR."""
from concurrent.futures import ThreadPoolExecutor
import hashlib
import json
import re
import time
import urllib.request
import urllib.error

import hammer_correspondence as letters
from hammer_readings import HAMMER

PDM = 'https://creativecommons.org/publicdomain/mark/1.0/'
PERSIA = 'geschichtedersch00hamm'
COMMONS = ('https://commons.wikimedia.org/wiki/File:Geschichte_der_sch%C3%B6nen_redek%C3%BCnste_'
           'Persiens,_mit_einer_bl%C3%BCthenlese_aus_zweyhundert_persischen_dichtern_(IA_geschichtedersch00hamm).pdf')
# Read the printed volume titles rather than assigning the set's date to every volume.
OTTOMAN = 'Geschichte des osmanischen Reiches'
ARAB = 'Literaturgeschichte der Araber, Abt. I'
PRINTS = {
    PERSIA: ('schoene-redekuenste-persiens', 'Geschichte der schönen Redekünste Persiens', '1818'),
    'bub_gb_QPPsJ_z7FsgC': ('literaturgeschichte-der-araber-1-1', ARAB+', Bd. I', '1850'),
    'bub_gb_mtxCu9R3im0C': ('literaturgeschichte-der-araber-1-4', ARAB+', Bd. IV', '1853'),
    'bub_gb_fadhAAAAMAAJ': ('osmanische-dichtkunst-4', 'Geschichte der osmanischen Dichtkunst, Bd. IV', '1838'),
    'bub_gb_zmo8AAAAMAAJ': ('osmanisches-reich-2', OTTOMAN+', Bd. II', '1828'),
    'bub_gb_XGw8AAAAMAAJ': ('osmanisches-reich-3', OTTOMAN+', Bd. III', '1828'),
    'bub_gb_z208AAAAMAAJ': ('osmanisches-reich-4', OTTOMAN+', Bd. IV', '1829'),
    'bub_gb_drErAAAAYAAJ': ('osmanisches-reich-6', OTTOMAN+', Bd. VI', '1830'),
    'bub_gb_NcEFAAAAQAAJ': ('osmanisches-reich-7', OTTOMAN+', Bd. VII', '1831'),
    'bub_gb_waorAAAAYAAJ': ('osmanisches-reich-9', OTTOMAN+', Bd. IX', '1833'),
    'bub_gb_V8IFAAAAQAAJ': ('osmanisches-reich-10', OTTOMAN+', Bd. X, Register und Anhang', '1835'),
    'bub_gb_gV0PAAAAQAAJ': ('osmanisches-reich-2aufl-3', OTTOMAN+', 2. verbesserte Auflage, Bd. III', '1835'),
}


def get(url):
    for attempt in range(4):
        try:
            with urllib.request.urlopen(url,timeout=100) as response:
                return response.read()
        except OSError as e:
            if attempt == 3 or isinstance(e, urllib.error.HTTPError) and e.code not in (429,500,502,503,504):
                raise
            time.sleep(2**attempt)


def edition(ident, cached=None):
    work,title,year=PRINTS[ident]
    def read(ext,url):
        return (cached/(ident+ext)).read_bytes() if cached else get(url)
    record='https://archive.org/metadata/'+ident
    obj=json.loads(read('.json',record))
    m=obj['metadata']
    if (m['identifier']!=ident or 'hammer' not in str(m['creator']).lower() or m.get('rights')
            or m.get('access-restricted-item') in ('true',True)):
        raise ValueError('conflicting OCR metadata '+ident)
    if ident==PERSIA:
        # The Commons record identifies the exact Boston copy by IA identifier.
        if m['contributor']!='Boston Public Library' or m['date']!='1818' or m.get('licenseurl'):
            raise ValueError('Persian history record changed')
    elif m.get('licenseurl','').replace('http:', 'https:')!=PDM:
        raise ValueError('no public domain mark '+ident)
    f, = [f for f in obj['files'] if f.get('format')=='DjVuTXT' and not f.get('private')]
    if f['name']!=ident+'_djvu.txt':
        raise ValueError('unexpected OCR filename')
    url='https://archive.org/download/'+ident+'/'+f['name']
    raw=read('.txt',url)
    if (len(raw)!=int(f['size']) or hashlib.sha1(raw).hexdigest()!=f['sha1']
            or len(raw.decode('utf-8'))<1000000 or b'\x00' in raw):
        raise ValueError('incomplete OCR '+ident)
    credit=HAMMER[1]+', '+year+'. '+m['contributor']+' / Internet Archive, '+ident
    meta=dict(author_id=HAMMER[0],author=HAMMER[1],work=work,source='ia-'+ident.lower().replace('_','-'),
              title=title,edition=year+' · '+m['contributor']+' · uncorrected OCR',year=year,
              credit=credit,source_url='https://archive.org/details/'+ident,rights_uri=PDM,
              rights_evidence=COMMONS if ident==PERSIA else record,licence='LicenseRef-Public-Domain',
              language='de',tier='A',quality='raw-ocr',download_url=url,archive_date=m['date'],
              notes='Uncorrected machine text for search. Check quotations against the print. Names, diacritics, non-Latin script and tables are particularly unreliable. Volume dates can differ from the archive set date.',
              source_sha256=hashlib.sha256(raw).hexdigest(),source_bytes=len(raw))
    return meta,raw


def correspondence(ident,cached=None):
    if not re.fullmatch('[1-9][0-9]*',ident):
        raise ValueError('unexpected letter ID')
    raw=(cached/f'letter-{ident}.xml').read_bytes() if cached else get(letters.BASE+'o:hpe.letter.'+ident+'/TEI_SOURCE')
    e=letters.audit_one(ident,raw)
    if e['decision']!='publish-tier-b':
        raise ValueError('no letter body')
    common,v,raw=letters.records(e,raw)
    v['reader_id']='author-expansion.letter-'+ident
    return common,v,raw


def review(cached):
    contexts=json.loads((cached/'gams.json').read_text())
    ids=sorted(set(sum(contexts.values(),[])), key=int)
    entries=[letters.audit_one(i,(cached/f'letter-{i}.xml').read_bytes()) for i in ids]
    return dict(contexts=contexts,letters=[e['id'] for e in entries if e['decision']=='publish-tier-b'],
                metadata_only={e['id']:e['sha256'] for e in entries if e['decision']=='metadata-only'})


def acquire(review,cached=None):
    with ThreadPoolExecutor(max_workers=3) as pool:
        letters_tei=list(pool.map(lambda i:correspondence(i,cached),review['letters']))
        ocr=list(pool.map(lambda i:edition(i,cached),PRINTS))
    return letters_tei,ocr
