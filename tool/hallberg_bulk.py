#!/usr/bin/env python3
"""Audit every Hallberg v1 book. Publish original bytes with explicit edition rights.

Only PD originals, or PD originals with an explicit CC BY 4.0 Arabic translation
grant and credited translator, pass. No HTML/design assets are redistributed.
"""
import argparse
from collections import Counter, defaultdict
from concurrent.futures import ProcessPoolExecutor
import csv
import codecs
import hashlib
from html.parser import HTMLParser
import json
from pathlib import Path
import re
import unicodedata
import zipfile
import mirror_hq_etext as hq

BASE_REV='a06b41115199ae97a6176890d811d475a18bc0e2'
SOURCE='https://doi.org/10.5878/7rbh-gy93'
BASE='https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/'+BASE_REV+'/'
BOOK=re.compile(r'/hindawi-hallberg-(\d{8})/ar-etext\.txt$')
W=re.compile(r'[\u0621-\u063a\u0641-\u064a\u064b-\u065f\u0670\u0671]+')
LETTER=re.compile(r'[\u0621-\u063a\u0641-\u064a\u0671]')
MARK=re.compile(r'[\u064b-\u0652\u0670]')
VOWEL=re.compile(r'[\u064b-\u0650\u0652]')
FINAL=re.compile(r'[\u064b-\u0650\u0652][\u064b-\u065f\u0670]*$')
INTERNAL=re.compile(r'[\u064b-\u0650\u0652][\u064b-\u065f\u0670]*[\u0621-\u063a\u0641-\u064a\u0671]')
TITLE_ROLES=('تأليف','ترجمة','مراجعة','تحقيق','تقديم','إعداد','جمع','شرح','تعريب','تحرير','اختيار','تصدير','مقدمة','تنقيح')

def sha(data): return hashlib.sha256(data).hexdigest()
def json_bytes(data):return (json.dumps(data,ensure_ascii=False,sort_keys=True,separators=(',',':'))+'\n').encode()
def source_stats(text):
    words=marked=vowels=final=internal=shadda=0
    for word in W.findall(text):
        if not LETTER.search(word):continue
        words+=1
        if not MARK.search(word):continue
        marked+=1
        vowels+=bool(VOWEL.search(word));final+=bool(FINAL.search(word))
        internal+=bool(INTERNAL.search(word));shadda+='ّ' in word
    return dict(arabic_words=words,marked_words=marked,vowel_or_sukun_words=vowels,final_vowel_words=final,internal_vowel_words=internal,shadda_words=shadda)

class TitlePages(HTMLParser):
    def __init__(self):super().__init__(convert_charrefs=True);self.page=False;self.p=None;self.roles=[]
    def handle_starttag(self,tag,attrs):
        if tag=='section':self.page={'title','fp'}<=set(dict(attrs).get('class','').split())
        if self.page and tag=='p':self.p=[]
        if self.p is not None and tag=='br':self.p.append('\n')
    def handle_endtag(self,tag):
        if tag=='p' and self.p is not None:
            raw=''.join(self.p).strip();parts=raw.split('\n',1) if '\n' in raw else raw.split(' ',1)
            if len(parts)==2:
                role=hq.normalize(parts[0]); name=' '.join(parts[1].split())
                if name and role in TITLE_ROLES:self.roles.append({'role':role,'name':name})
            self.p=None
        if tag=='section':self.page=False
    def handle_data(self,data):
        if self.p is not None:self.p.append(data)

def checked_rights(raw,translation):
    marker=b'<div class="copyright">'
    if raw.count(marker)!=1:raise ValueError('missing or ambiguous exact colophon')
    pos=raw.index(marker);frag=raw[pos:pos+32768]
    # The source's colophon is a nested div. The existing parser verifies
    # closing depth, one copyright div, and the precise original-work grant.
    grant=hq.rights(codecs.getincrementaldecoder("utf-8")().decode(frag,final=False).encode("utf-8"))
    pages=TitlePages();pages.feed(raw[:pos].decode('utf-8'));pages.close()
    roles=list(dict.fromkeys((r['role'],r['name']) for r in pages.roles))
    names=[name for role,name in roles if role=='ترجمة']
    if translation:
        if hq.TRANSLATION_RIGHTS not in grant:raise ValueError('translation grant missing')
        if not names:raise ValueError('translation contributor missing')
    return grant,[{'role':r,'name':n} for r,n in roles]

def baseline(folder,md):
    paths={}; aliases=defaultdict(set)
    authors={r['id']:r['name'] for r in map(json.loads,(folder/'authors.jsonl').read_text().splitlines())}
    for v in map(json.loads,(folder/'variants.jsonl').read_text().splitlines()):
        m=BOOK.search(v['path'])
        if not m:continue
        key=m[1]
        if key not in md:raise ValueError('unexpected baseline book '+key)
        if key in paths:raise ValueError('duplicate baseline book '+key)
        paths[key]=v
        aliases[md[key]['author']].add((v['author'],authors[v['author']]))
    return paths,{k:next(iter(v)) for k,v in aliases.items() if len(v)==1}

def item(md,html,raw,old,aliases):
    key=md['booknr'];translation=md['translation']=='TRUE'
    try:grant,roles=checked_rights(html,translation)
    except ValueError as e:return {'id':key,'status':'held','reason':str(e),'translation':translation,'html_sha256':sha(html)}
    stats=source_stats(raw.decode('utf-8'))
    if stats['arabic_words']<100:return {'id':key,'status':'held','reason':'less than 100 Arabic words','translation':translation}
    digest=sha(raw)
    if old:
        if old['sha256']!=digest or old['bytes']!=len(raw):raise ValueError('baseline bytes changed '+key)
        return {'id':key,'status':'already-published','translation':translation,'path':old['path'],'sha256':digest,'bytes':len(raw),'pointing':stats,'metadata':md,'html_sha256':sha(html),'rights_evidence':grant,'contributors':roles}
    a,name=aliases.get(md['author'],('hindawi-author-'+sha(md['author'].encode())[:12],md['author']))
    w='hindawi-'+key;s='hindawi-hallberg-'+key;v='ar-etext';sid=f'{a}/{w}/{s}'
    path=f'authors/{a}/works/{w}/{s}/{v}.txt'
    credit=f'Hindawi Foundation; Andreas Hallberg, The Arabic E-Book Corpus v1 (2024), University of Gothenburg, {SOURCE}, CC BY 4.0.'
    if roles:credit+=' Title-page contributors: '+'; '.join(r['role']+': '+r['name'] for r in roles)+'.'
    note='Source-supplied plain text from publisher EPUB; not a critical edition or fully vocalized gold. '+('Modern Arabic translation; distinct witness.' if translation else 'Original Arabic work; source declares public domain.')
    url='https://www.hindawi.org/books/'+key+'/'
    source=dict(id=sid,author=a,work=w,source=s,title=md['title'],publisher='Hindawi Foundation',edition='Arabic E-Book Corpus v1',year=md['pubdate'][:4],licence='CC-BY-4.0',tier='A',credit=credit,url=url,notes=note,quality='born-digital-edition',collection='hallberg-bulk',rights={'uri':hq.CC,'evidence':grant},contributors=roles,original_title=md['origtitle'] or md['title'],original_language=md['origlang'],original_publication_metadata=md['origpubdate.full'],category=md['category.main'])
    if translation:source['translation_status']='modern Arabic translation'
    variant=dict(id=sid+'/'+v,author=a,work=w,source=s,variant=v,path=path,language='ar',format='txt',licence='CC-BY-4.0',tier='A',credit=credit,bytes=len(raw),sha256=digest,quality='born-digital-edition',notes=note,source_url=url,pointing=stats,vocalization='partial-or-unverified',vocalization_origin='source-supplied')
    rec={'authors':dict(id=a,name=name,works_path=f'authors/{a}/works'),'works':dict(id=f'{a}/{w}',author=a,work=w,title=md['title'],directory=f'authors/{a}/works/{w}'),'sources':source,'variants':variant}
    return {'id':key,'status':'eligible-new','translation':translation,'metadata':md,'html_sha256':sha(html),'record':rec,'pointing':stats,'sha256':digest,'bytes':len(raw),'path':path}

def scan_group(cache,output,rows,existing,aliases):
    result=[]
    with zipfile.ZipFile(cache/'corpus-html.zip') as h,zipfile.ZipFile(cache/'corpus-txt.zip') as t:
        for md in rows:
            key=md['booknr'];html=h.read('corpus-html/'+key+'.html');raw=t.read('corpus-txt/'+key+'.txt')
            r=item(md,html,raw,existing.get(key),aliases)
            if r['status']=='eligible-new':
                p=output/r['path'];p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw)
            result.append(r)
    return result

def scan(cache,output,baseline_dir,workers=6):
    pins=json.loads(hq.REGISTRY.read_bytes())['inputs']
    cache.mkdir(parents=True,exist_ok=True)
    for k in ('metadata','html','txt'):hq.fetch(pins[k],cache)
    md={r['booknr']:r for r in csv.DictReader((cache/'metadata.tsv').open(encoding='utf-8'),delimiter='\t')}
    if len(md)!=1745 or not all(re.fullmatch(r'\d{8}',k) for k in md):raise ValueError('incomplete source metadata')
    old,aliases=baseline(baseline_dir,md)
    rows=sorted(md.values(),key=lambda r:r['booknr'])
    with ProcessPoolExecutor(max_workers=workers) as pool:
        futures=[pool.submit(scan_group,cache,output,rows[i::workers],old,aliases) for i in range(workers)]
        result=sorted((r for f in futures for r in f.result()),key=lambda r:r['id'])
    if len(result)!=1745:raise ValueError('incomplete audit')
    # Preserve work/edition identity, but prohibit identical payload duplication.
    seen={v['sha256']:k for k,v in old.items()}
    for r in result:
        if r['status']!='eligible-new':continue
        if r['sha256'] in seen:
            r['status']='exact-payload-duplicate';r['duplicate_of']=seen[r['sha256']]
            (output/r['path']).unlink();continue
        seen[r['sha256']]=r['id']
    stats=Counter(r['status'] for r in result);marked=Counter()
    for r in result:
        if r['status']=='eligible-new':marked.update(r['pointing'])
    return {'schema':1,'source':SOURCE,'licence':'CC-BY-4.0','tier':'A','baseline_revision':BASE_REV,'baseline_sha256':{k:sha((baseline_dir/k).read_bytes()) for k in ('authors.jsonl','variants.jsonl')},'inputs':{k:pins[k] for k in ('metadata','html','txt')},'summary':dict(stats),'new_coverage':dict(marked),'records':result}

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('cache',type=Path);p.add_argument('output',type=Path);p.add_argument('baseline',type=Path);p.add_argument('--workers',type=int,default=6);p.add_argument('--audit',type=Path,required=True);a=p.parse_args()
    audit=scan(a.cache,a.output,a.baseline,a.workers);a.audit.write_bytes(json_bytes(audit));print(audit['summary'],audit['new_coverage'],sha(a.audit.read_bytes()),flush=True)
if __name__=='__main__':main()
