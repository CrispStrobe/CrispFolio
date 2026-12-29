"""Reproducible Early Islamic Works metadata snapshot and optional OpenITI mirror.

Requires lxml for HTML discovery, huggingface_hub only for publication.
Never copies third-party images or embedded third-party editions.
"""
import argparse
import collections
import gzip
import hashlib
import json
from pathlib import Path
import re
from urllib.parse import urljoin, urlsplit
from urllib.request import urlopen

BASE = 'https://islamicworks.vercel.app/'
LICENCE = 'CC-BY-4.0'
OPENITI_REV = 'cfc4157a3cf2054c0888f133970a4eaa3e22e58c'
EDITIONS = [
    ('al-shaybani', 'al-asl', '0189MuhammadShaybani.Asl.Sham19Y0014285-ara1.mARkdown', 'Dār Ibn Ḥazm, Beirut 2012', 13241456, 'bb0f57311ee26a7dca2559c63da632176ad43e8a08cbd446d1f9d4d2f1cb4773'),
    ('al-shafii', 'al-umm', '0204Shafici.Umm.JK000147-ara1', 'Dār al-Maʿrifa, Beirut, 1393 AH', 10828604, '9e5e2a1c82a59d0c05f3b3bd697e94bce968571e7cf720a3de3c3667786948ff'),
    ('abu-ubayd', 'gharib-al-hadith', '0224QasimIbnSallam.GharibHadith.JK000718-ara1', 'Muḥammad ʿAbd al-Muʿīd Ḫān, Beirut, 1396 AH', 1505848, '3d3ddc5fdfd36be3681fa95bb1d75e44e0c752b774b49fc55eae327e3e263637'),
    ('al-qasim-al-rassi', 'al-radd-ala-al-nasara', '0246QasimRassi.RaddCalaNasara.Zaydiyya0000075BK5-ara1', 'Zaydiyya electronic Majmūʿ; print edition unconfirmed', 93145, '7deb8c71540ee41e65d90c82207dfa1a20171863eaa5f7ebdaf72ba23eb1eab0'),
]
PAGES = {'works': 'islamic-works', 'work-ms': 'work-manuscripts', 'quran-ms': 'quran-manuscripts', 'evidence': 'evidence', 'coverage': 'quran-coverage', 'about': 'about'}
COUNTED = {'exact', 'partial', 'conservative'}
REVIEWS = [
    {'work':'muwatta','reader':'hadith.malik-ibn-anas.muwatta','witness':'muwatta-perf731','relation':'chapter-candidate','anchor':'Bāb al-tarġīb fī l-ṣadaqa','source':'https://papyri.info/current/129999'},
    {'work':'sira-ibn-hisham','candidate_reader':'Ibn Hišām, Tashkeela','witness':'sira-ibn-hisham-perf-665','relation':'passage-candidate','anchor':'2507.1','source':'https://oi.uchicago.edu/sites/default/files/uploads/shared/docs/oip75.pdf'},
    {'work':'gharib-hadith','witness':'gharib-hadith-leiden','relation':'work-witness','facsimile':'https://commons.wikimedia.org/wiki/File:Or._298.pdf','media_licence':'CC-BY-4.0','media_status':'link; bytes not verified'},
    {'work':'kitab-asl','witness':'kitab-al-asl-itq-tadbir-raqqada-1-265','relation':'chapter-candidate','anchor':'manumission and tadbīr','media_status':'link only; third-party rights'},
    {'work':'refutation-of-the-christians','related_author':'Yaḥyā ibn ʿAdī','relation':'preserved-in-quoted-reply','source':BASE+'works/refutation-of-the-christians'},
    {'work':'refutation-of-the-christians-al-qasim','relation':'distinct-work','not_same_as':'refutation-of-the-christians'},
    {'work':'radd-nasara','relation':'surviving-excerpt','translation_status':'1927 Finkel excerpt; individually review rights'},
    {'work':'constitution-of-medina','relation':'translation-candidate','edition':'Muir 1894 abridged','alignment':'different recension; no exact alignment'},
    {'work':'farewell-sermon','relation':'translation-candidate','edition':'Lane-Poole 1882 selection','alignment':'different recension; no exact alignment'},
    {'work':'banat-suad','relation':'translation-candidate','edition':'Redhouse 1881','alignment':'reordered and unmatched verses'},
]

def sha(b):
    return hashlib.sha256(b).hexdigest()

def dump(obj):
    return (json.dumps(obj, ensure_ascii=False, sort_keys=True, separators=(',', ':'))+'\n').encode()

def fetch(url):
    with urlopen(url, timeout=120) as r:
        return r.read()

def text(node, xp):
    return ' '.join(' '.join(x.text_content().split()) for x in node.xpath(xp))

def cls(name):
    return 'contains(concat(" ",normalize-space(@class)," ")," '+name+' ")'

def links(node):
    return [{'url':urljoin(BASE,x.get('href')), 'label':' '.join(x.text_content().split())}
            for x in node.xpath('.//a[@href]') if x.get('href').startswith(('https://','http://','works/','texts/','authors/','suras/','evidence/')) and x.text_content().strip()]

def pages(folder, key):
    from lxml import html
    page=html.parse(str(folder/(key+'.html')))
    documents=[page]
    rest=page.xpath('//*[@data-rest]/@data-rest')
    if rest:
        documents.append(html.parse(str(folder/(key+'-rest.html'))))
    total=page.xpath('//*[@data-rest]/@data-total')
    if total and (len(total)!=1 or sum(len(d.xpath('//article[@id]')) for d in documents)!=int(total[0])):
        raise ValueError('listing count mismatch: '+key)
    yield from documents

def snapshot(folder):
    from lxml import html
    about=(folder/'about.html').read_text()
    if 'Creative Commons Attribution 4.0 International' not in about or 'not covered by this licence' not in about:
        raise ValueError('licence statement changed')
    records=[]
    def add(kind, ident, title, source, **fields):
        if not re.fullmatch(r'[a-z0-9][a-z0-9-]*', ident) or not title:
            raise ValueError(f'bad entry {kind} {ident}')
        records.append(dict(kind=kind,id=ident,title=title,source_url=BASE+source,licence=LICENCE,credit='Early Islamic Works',**fields))
    for page in pages(folder,'works'):
        for a in page.xpath('//article[@id]'):
            ident=a.get('id'); title=text(a,'.//h3/a')
            add('author',ident,title,'authors/'+ident,date=text(a,'.//*['+cls('life')+']'),region=text(a,'.//*['+cls('region')+']'),death_ah=a.get('data-death-ah'))
            for w in a.xpath('.//ul['+cls('works-list')+']/li'):
                anchor=w.xpath('.//*['+cls('wtitle')+']/a')[0]; slug=anchor.get('href').split('/')[-1]
                add('work',slug,anchor.text_content().strip(),'works/'+slug,author_id=ident,date=text(w,'.//*['+cls('wdate')+']'),genre=text(w,'.//*['+cls('wgenre')+']'),attestation=text(w,'.//*['+cls('badge')+']'),description=text(w,'.//*['+cls('work-summary')+']'),links=links(w))
    for key,kind in [('quran-ms','quran-manuscript'),('work-ms','work-manuscript')]:
        for page in pages(folder,key):
            for a in page.xpath('//article[@id]'):
                ident=a.get('id'); anchor=a.xpath('.//h3/a')[0]
                meta={}
                for span in a.xpath('.//*['+cls('ms-meta')+']/span'):
                    label=text(span,'./strong').rstrip(':').lower()
                    if label: meta[label]=' '.join(span.text_content().split()).split(':',1)[-1].strip()
                facets={k[5:]:v.strip('|').split('|') for k,v in a.attrib.items() if k.startswith('data-') and k!='data-search' and v.strip('|')}
                add(kind,ident,anchor.get('title') or anchor.text_content().strip(),'works/'+ident,region=text(a,'.//*['+cls('region')+']'),details=meta,facets=facets,links=links(a))
    for page in pages(folder,'evidence'):
        for a in page.xpath('//article[@id]'):
            ident=a.get('id')
            add('evidence',ident,text(a,'.//h3/a'),'evidence/'+ident,date=text(a,'.//*['+cls('nt-when')+']'),region=text(a,'.//*['+cls('ev-loc')+']'),medium=a.get('data-medium'),topics=a.get('data-types','').split(),description=text(a,'.//*['+cls('nt-text')+']/p[1]'),links=links(a))
    if len({(x['kind'],x['id']) for x in records})!=len(records): raise ValueError('duplicate ids')
    counts=collections.Counter(x['kind'] for x in records)
    for k,n in [('author',400),('work',1000),('quran-manuscript',1800),('work-manuscript',290),('evidence',190)]:
        if counts[k]<n: raise ValueError('incomplete '+k)
    doc=html.parse(str(folder/'coverage.html'))
    cov=json.loads(doc.xpath('//script[@id="qc-data"]/text()')[0])
    if len(cov['v'])!=114 or sum(cov['v'])!=6236 or any(type(v)!=int or v<=0 for v in cov['v']): raise ValueError('verse inventory')
    ids={r['id'] for r in records if r['kind']=='quran-manuscript'}
    seen=set()
    for m in cov['mss']:
        if m['id'] in seen or m['id'] not in ids or m['early']>m['late']: raise ValueError('invalid witness '+m['id'])
        seen.add(m['id'])
        for a,b in m['r']:
            if not 0<=a<=b<6236: raise ValueError('invalid verse span')
    cov.update(credit='Early Islamic Works',licence=LICENCE,source_url=BASE+'quran-coverage',range_units='zero-based inclusive verse ordinal; coverage, not collated readings')
    return records,cov,counts

def acquire(folder):
    from lxml import html
    folder.mkdir(parents=True,exist_ok=True)
    for key,page in PAGES.items():
        b=fetch(BASE+page); (folder/(key+'.html')).write_bytes(b)
        rest=html.fromstring(b).xpath('//*[@data-rest]/@data-rest')
        if rest:
            url=urljoin(BASE,rest[0])
            if urlsplit(url).netloc!=urlsplit(BASE).netloc: raise ValueError('offsite list')
            (folder/(key+'-rest.html')).write_bytes(fetch(url))

def edition_url(name):
    a,w,*_=name.split('.')
    return f'https://raw.githubusercontent.com/OpenITI/RELEASE/{OPENITI_REV}/data/{a}/{a}.{w}/{name}'

def build(folder,out):
    records,cov,counts=snapshot(folder)
    out.mkdir(parents=True,exist_ok=True)
    files={}
    def write(path,b):
        dest=out/path;dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(b);files[path]={'bytes':len(b),'sha256':sha(b)}
    for kind in sorted(counts):
        b=b''.join(dump(x) for x in records if x['kind']==kind)
        write(f'{kind}.jsonl.gz',gzip.compress(b,mtime=0))
    write('quran-coverage.json.gz',gzip.compress(dump(cov),mtime=0))
    write('relationships.json',dump(REVIEWS))
    # Compact searchable metadata pack, tab-delimited, no embedded third-party text.
    def clean(x): return ' '.join(str(x or '').split())
    rows=[]
    for r in records:
        body=' · '.join(clean(x) for x in [r['title'],r.get('date'),r.get('genre'),r.get('attestation'),r.get('region'),r.get('description'),r.get('details'),r['source_url']] if x)
        rows.append(r['kind']+'.'+r['id']+'\t'+body+'\n')
    write('reader.tsv.gz',gzip.compress(''.join(rows).encode(),mtime=0))
    stats={'counts':dict(counts),'coverage_rows':len(cov['mss']),'counted_rows':sum(m['p'] in COUNTED and not m.get('pen') for m in cov['mss']),'licence':LICENCE,'credit':'Early Islamic Works','source':BASE,'licence_url':BASE+'about#licence','files':files,'upstream':{p.name:sha(p.read_bytes()) for p in sorted(folder.glob('*.html')) if p.name!='home.html' and p.name!='search.html'},'method':'public listing HTML and qc-data; JSONL endpoint was unavailable; listings can change independently'}
    (out/'receipt.json').write_bytes(dump(stats))
    return stats

def coverage(cov,year=None,earliest=False,script=None,material=None,region=None):
    counts=[0]*6236; matches=[]
    for m in cov['mss']:
        if m['p'] not in COUNTED or m.get('pen'): continue
        if year is not None and m['early' if earliest else 'late']>year: continue
        if script and script not in m['script'] or material and material!=m['material'] or region and region!=m['region']: continue
        matches.append(m)
        for v in {i for a,b in m['r'] for i in range(a,b+1)}: counts[v]+=1
    return counts,matches

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--cache',type=Path,required=True);p.add_argument('--output',type=Path,required=True);p.add_argument('--offline',action='store_true'); a=p.parse_args()
    if not a.offline: acquire(a.cache)
    print(json.dumps(build(a.cache,a.output),ensure_ascii=False))
if __name__=='__main__': main()
