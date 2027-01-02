#!/usr/bin/env python3
"""Review separately granted modern-source Hallberg translations.
Never treat the corpus-level CC BY grant as permission for underlying works.
"""
import argparse,csv,hashlib,json,re,zipfile
from html.parser import HTMLParser
from pathlib import Path
from collections import Counter
from hallberg_bulk import SOURCE, BASE_REV, TitlePages, baseline, source_stats, json_bytes
import mirror_hq_etext as hq
from arabic_coverage import entry, measure
from mirror_dcgas_arabic import merge

ROOT=Path(__file__).resolve().parents[1]
# Independently checked original grants and translation colophons. Keep both
# licence notices, including the first edition port/version where relevant.
GRANTS={
 '60808479':('CC-BY-4.0','A','CC-BY-3.0','https://creativecommons.org/licenses/by/3.0/','https://cdn.mises.org/essons_for_the_young_economist_murphy_0.pdf','Copyright 2010 Ludwig von Mises Institute; publisher PDF copyright page'),
 '69241384':('CC-BY-NC-SA-4.0','B','CC-BY-NC-SA-3.0-US','https://creativecommons.org/licenses/by-nc-sa/3.0/us/','https://bitsbook.com/wp-content/uploads/2008/12/chapter1.pdf','Copyright 2008 Hal Abelson, Ken Ledeen, Harry Lewis; original first edition CC BY-NC-SA 3.0 US, later same-elements adapter licence permitted'),
 '79150957':('CC-BY-NC-4.0','B','CC-BY-NC-3.0','https://creativecommons.org/licenses/by-nc/3.0/','https://archives.lessig.org/index4caa4caa.html?p=3782','Lawrence Lessig, Bloomsbury Academic CC BY-NC release; translation colophon specifies original version 3.0'),
 '97027908':('CC-BY-SA-4.0','B','CC-BY-SA-2.5','https://creativecommons.org/licenses/by-sa/2.5/','https://lessig.org/product/codev2','Lawrence Lessig Code v2 original grant; CC BY-SA 2.5 section 4(b) permits later same-elements version'),
}
HELD={
 '24715864':'unversioned NC grant; no exact version independently verified',
 '30475042':'original BY-NC-SA 1.0 section 4(b) requires the same licence; later adapter 4.0 not independently authorized',
 '42071582':'ND prohibited by policy',
 '79060903':'original rights reserved; design-only licence',
 '80460295':'unversioned NC grant; no exact version independently verified',
 '91941494':'ND prohibited by policy',
}
COL_HASH={'60808479':'74ca667c78d00ea5010af4ef096813418f95a30c1f3c92ea187bd3768d813d89','69241384':'c88e7301e3ef91bff1aae6eb446cb113772e4292ce92ccafd13ea8e29bc20ab5','79150957':'b6efebabfd8922d4df306da83ae09d4efa8599f5c24be0e3b69f8f094caa8735','97027908':'fae043fa624daf9d63062129788dfc5d3ef7636833a623528452e4bfebb6cf31'}
NOTICE={'60808479':('نسب المصنف، الإصدار ٤٫٠','نسب المصنف، الإصدار ٣٫٠ غير موطنة'),'69241384':('نسب المصنف، غير تجاري، الترخيص بالمثل، الإصدار ٤٫٠','نسب المصنف، غير تجاري، الترخيص بالمثل، الإصدار ٤٫٠'),'79150957':('نسب المصنف، غير تجاري، الإصدار ٤٫٠','نسب المصنف، غير تجاري، الإصدار ٣٫٠ غير موطنة'),'97027908':('نسب المصنف، الترخيص بالمثل، الإصدار ٤٫٠','نسب المصنف، الترخيص بالمثل، الإصدار ٢٫٥ عام')}

def sha(raw):return hashlib.sha256(raw).hexdigest()
class Colophon(HTMLParser):
    def __init__(self):super().__init__(convert_charrefs=True);self.depth=0;self.count=0;self.data=[]
    def handle_starttag(self,tag,attrs):
        if tag!='div':return
        if 'copyright' in dict(attrs).get('class','').split():self.count+=1;self.depth=1
        elif self.depth:self.depth+=1
    def handle_endtag(self,tag):
        if tag=='div' and self.depth:self.depth-=1
    def handle_data(self,d):
        if self.depth:self.data.append(d)

def checked(key,html):
    if key not in GRANTS or sha(html)!=COL_HASH[key]:raise ValueError('unreviewed or changed colophon')
    c=Colophon();c.feed(html.decode('utf-8'));c.close()
    if c.count!=1 or c.depth:raise ValueError('ambiguous colophon')
    s=hq.normalize(''.join(c.data));marker='جميع حقوق النشر الخاصة بتصميم';original='جميع حقوق النشر الخاصة بنص العمل الأصلي';start=s.find(marker)
    if start<0:raise ValueError('missing rights text')
    rights=s[start:];parts=rights.split(original)
    if len(parts)!=2 or 'الترجمة العربية لنص هذا الكتاب' not in parts[0] or not all(hq.normalize(n) in p for n,p in zip(NOTICE[key],parts,strict=True)):raise ValueError('rights text changed')
    title=TitlePages();title.feed(html[:html.index(b'<div class="copyright">')].decode('utf-8'));title.close()
    roles=title.roles
    if not any(r['role']=='ترجمة' for r in roles) or not any(r['role']=='تأليف' for r in roles):raise ValueError('translator or author missing')
    return rights,roles

def acquire(cache,base,output):
    inputs=json.loads(hq.REGISTRY.read_bytes())['inputs']
    for k in ('metadata','html','txt'):hq.fetch(inputs[k],cache)
    md={r['booknr']:r for r in csv.DictReader((cache/'metadata.tsv').open(encoding='utf-8'),delimiter='\t')};old,aliases=baseline(base,md)
    found=[];coverage=[]
    with zipfile.ZipFile(cache/'corpus-html.zip') as h,zipfile.ZipFile(cache/'corpus-txt.zip') as t:
        for key,(licence,tier,original,original_uri,original_url,original_credit) in sorted(GRANTS.items()):
            m=md[key];html=h.read('corpus-html/'+key+'.html');raw=t.read('corpus-txt/'+key+'.txt');grant,roles=checked(key,html)
            if key in old or m['translation']!='TRUE' or any(v['sha256']==sha(raw) for v in old.values()):raise ValueError('not an independent translation')
            digest=sha(raw);a,name=aliases.get(m['author'],('hindawi-author-'+sha(m['author'].encode())[:12],m['author']));w='hindawi-'+key;s='hindawi-hallberg-'+key;sid=f'{a}/{w}/{s}';vid='ar-etext';path=f'authors/{a}/works/{w}/{s}/{vid}.txt';stats=source_stats(raw.decode('utf-8'));uri='https://creativecommons.org/licenses/'+licence.removeprefix('CC-').removesuffix('-4.0').lower()+'/4.0/'
            if stats['arabic_words']<100:raise ValueError('missing Arabic body')
            credit=f"{m['origtitle']} — {original_credit}, {original_uri}, {original_url}; Hindawi Arabic translation {licence}, {uri}; Hallberg Arabic E-Book Corpus v1 (2024), {SOURCE}, dataset CC BY 4.0; title-page contributors: "+'; '.join(r['role']+': '+r['name'] for r in roles)
            notes='Modern Arabic translation; text-only source bytes, both original and translation licence notices retained. '+('Optional noncommercial/sharealike Tier B; not App Store content. ' if tier=='B' else '')+'Source marks only, not gold.'
            url='https://www.hindawi.org/books/'+key+'/'
            source=dict(id=sid,author=a,work=w,source=s,title=m['title'],publisher='Hindawi Foundation',edition='Arabic E-Book Corpus v1',year=m['pubdate'][:4],licence=licence,tier=tier,credit=credit,url=url,notes=notes,quality='born-digital-edition',collection='hallberg-mixed',rights={'uri':uri,'evidence':grant,'original_licence':original,'original_uri':original_uri,'original_grant_source':original_url},contributors=roles,original_title=m['origtitle'],original_language=m['origlang'],original_publication_metadata=m['origpubdate.full'],category=m['category.main'],translation_status='modern Arabic translation')
            variant=dict(id=sid+'/'+vid,author=a,work=w,source=s,variant=vid,path=path,language='ar',format='txt',licence=licence,tier=tier,credit=credit,bytes=len(raw),sha256=digest,quality='born-digital-edition',notes=notes,source_url=url,pointing=stats,vocalization='partial-or-unverified',vocalization_origin='source-supplied',original_licence=original,original_licence_uri=original_uri)
            rec=dict(authors=dict(id=a,name=name,works_path=f'authors/{a}/works'),works=dict(id=f'{a}/{w}',author=a,work=w,title=m['title'],directory=f'authors/{a}/works/{w}'),sources=source,variants=variant)
            p=output/path;p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(raw);found.append(rec);coverage.append(entry('hq-arabic.'+key,variant,measure(raw,'txt',digest)))
    return {'schema':1,'baseline':BASE_REV,'records':found,'coverage':coverage,'withheld':HELD,'colophon_sha256':COL_HASH}

def restore(output,tables):
    records={}
    for p in (output/'audit').glob('hallberg-mixed-*.json'):
        raw=p.read_bytes()
        if not p.name.endswith('-'+sha(raw)+'.json'):raise ValueError('mixed audit digest changed')
        for r in json.loads(raw)['records']:
            v=r['variants'];raw=(output/v['path']).read_bytes()
            if (len(raw),sha(raw))!=(v['bytes'],v['sha256']):raise ValueError('mixed source payload changed')
            if records.setdefault(v['id'],r)!=r:raise ValueError('mixed source collision')
    previous=output/'catalog/variants.jsonl'
    if previous.is_file():
        for v in map(json.loads,previous.read_text().splitlines()):
            if v.get('source') in {'hindawi-hallberg-'+k for k in GRANTS} and v['id'] not in records:
                raise ValueError('missing mixed translation audit for '+v['id'])
    merge(tables,{},list(records.values()));return len(records)

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('cache',type=Path);p.add_argument('base',type=Path);p.add_argument('output',type=Path);p.add_argument('audit',type=Path);p.add_argument('--publish',action='store_true');a=p.parse_args();audit=acquire(a.cache,a.base,a.output);raw=json_bytes(audit)
    if a.publish:
        from mirror_dcgas_arabic import publish
        if a.audit.read_bytes()!=raw:raise ValueError('reviewed mixed translation receipt changed')
        publish(a.output,audit['records'],raw,audit_prefix='hallberg-mixed',message='Four separately licensed Hallberg translations')
    else:a.audit.write_bytes(raw)
    print(len(audit['records']),Counter(r['variants']['tier'] for r in audit['records']),sha(raw))
