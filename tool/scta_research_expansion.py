#!/usr/bin/env python3
"""SCTA 2026.10 supplementary TEI + identifier-only research data.

Do not use the aggregate data grant to override an individual TEI restriction.
Only these specifically reviewed source corpora are mirrored. Question titles
are retained only for xml:id verified against cleared component TEI.
"""
import argparse
from collections import Counter, defaultdict
import csv
import gzip
import hashlib
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET
from mirror_medieval_texts import fetch

REV='370b483a8b3824bf7b934e87dacffa3dff50b2a0'
HF='https://huggingface.co/datasets/scta/scta-corpus/resolve/'+REV+'/'
API='https://scta.info/api/corpus/v1/texts/'
NS='{http://www.tei-c.org/ns/1.0}'
XML='{http://www.w3.org/XML/1998/namespace}'
SPECS={
'P8h6b5':('porphyry','Porphyry','Isagoge (SCTA: Isogoge)','CC-BY-NC-SA-4.0','fa480defe11ae19374e7b5cb8364d31c7698809dd324fcb585186e2647dfcc0a',64649),
'UD1xh4':('heinrich-bullinger','Heinrich Bullinger','Sermonum decades','CC-BY-NC-SA-4.0','e927b571c8f3f883170420f3c73ef4750139827120904979b27370c019205407',4621135),
'candiasentcommentary':('peter-of-candia','Peter of Candia','Sentences Commentary','CC-BY-NC-SA-4.0','5264c9e143836a32be50a48f49d89cb80b9c3ac1e2289e995e3676b90974e294',781693),
'da-28':('john-of-jandun','John of Jandun','Quaestiones in De anima Aristotelis, redactio secunda','CC-BY-SA-4.0','5bf058fd0fc0350f6d51c37affd4d5863b315424b2690bf133cde3ba4fd66a64',186881),
'da-3':('guillelmus-hedonensis','Guillelmus Hedonensis','Tractatus de anima','CC-BY-SA-4.0','f986eaa8f971ffa91713e73c7ac71b6cd8c68c56e7aae18d32714e43145bbdbd',101193),
'glossaordinaria':('anonymous-glossa-ordinaria','Anonymous','Glossa ordinaria interlinearia','CC-BY-NC-SA-4.0','0ce7d9fc02ae6cf228358a6d646460d78c5cc52e835756245bb3ba1595640663',50971),
'zef3dd':('johann-gerhard','Johann Gerhard','Loci Theologici','CC-BY-NC-SA-4.0','93d38c8494a4a21770ad4d4f8a3ec374720c58ebc9437b64dd88a443b4de2e07',6042947),
}
def sha(b):return hashlib.sha256(b).hexdigest()
def json_bytes(d):return (json.dumps(d,ensure_ascii=False,sort_keys=True,separators=(',',':'))+'\n').encode()
def txt(n):return ' '.join(''.join(n.itertext()).split()) if n is not None else ''

def checked(doc,wanted):
    h=doc.find(NS+'teiHeader')
    if h is None:return False
    a=h.findall(NS+'fileDesc/'+NS+'publicationStmt/'+NS+'availability')
    if len(a)!=1 or a[0].get('status')!='free':return False
    urls={x.replace('http:','https:').rstrip('/') for x in re.findall(r'https?://creativecommons\.org/[^"\s<>]+',ET.tostring(h,encoding='unicode'))}
    k=wanted.removeprefix('CC-').removesuffix('-4.0').lower()
    if urls!={'https://creativecommons.org/licenses/'+k+'/4.0'}:return False
    label=txt(a[0])
    if wanted=='CC-BY-SA-4.0':
        if label not in ('Published under a Attribution-ShareAlike 4.0 International (CC BY-SA 4.0)','Published under a Creative Commons Attribution-ShareAlike 4.0 License'):return False
    elif label!='Published under a Attribution-NonCommercial-ShareAlike 4.0 International (CC BY-NC-SA 4.0)':return False
    body=doc.find(NS+'text/'+NS+'body')
    return body is not None and bool(txt(body))

def records(key,raw):
    a,author,title,licence,digest,size=SPECS[key]
    if len(raw)!=size or sha(raw)!=digest or b'<!DOCTYPE' in raw.upper() or b'<!ENTITY' in raw.upper():raise ValueError('SCTA source changed '+key)
    root=ET.fromstring(raw)
    if root.tag!=NS+'teiCorpus' or not len(root) or any(d.tag!=NS+'TEI' or not checked(d,licence) for d in root):raise ValueError('unverified component '+key)
    groups=defaultdict(list);ids=set()
    for doc in root:
        t=doc.find(NS+'text');lang=t.get(XML+'lang')
        if lang is None and key=='glossaordinaria':lang='la' # reviewed Latin Strasbourg 1481 transcription; TEI does not declare language
        if lang not in ('la','de','en'):raise ValueError('unknown source language')
        groups[lang].append(doc)
        ids.update(x.get(XML+'id') for x in t.iter() if x.get(XML+'id'))
    for lang,docs in sorted(groups.items()):
        data=raw
        if len(docs)!=len(root):
            r=ET.Element(NS+'teiCorpus');r.extend(docs);data=ET.tostring(r,encoding='utf-8',xml_declaration=True)
            if any(not checked(d,licence) for d in ET.fromstring(data)):raise ValueError('serialization lost grant')
        w='scta-'+key.lower();s='scta-research-reading';v=lang+'-tei';sid=f'{a}/{w}/{s}'
        path=f'authors/{a}/works/{w}/{s}/{v}.xml';url='https://scta.info/resource/'+key
        notes=f'SCTA reading text, {len(docs)}/{len(root)} source components in this language variant. Draft transcription; retained individual TEI grants.'
        if key=='glossaordinaria':notes+=' Latin assigned from reviewed transcription; no XML language declaration.'
        credit='Scholastic Commentaries and Texts Archive (SCTA); '+licence+'; individual editors and contributors in original TEI headers.'
        # One source record for the whole corpus, independent of language variant.
        source=dict(id=sid,author=a,work=w,source=s,title=title,publisher='SCTA',licence=licence,tier='B',credit=credit,url=url,quality='scholarly-tei',collection='scta-research-expansion',rights={'uri':'https://creativecommons.org/licenses/'+licence[3:-4].lower()+'/4.0/','evidence':'Individual TEI availability and matching licence URLs'},notes='Reading text; component language variants separated.')
        variant=dict(id=sid+'/'+v,author=a,work=w,source=s,variant=v,path=path,language=lang,format='xml',licence=licence,tier='B',credit=credit,bytes=len(data),sha256=sha(data),quality='scholarly-tei',source_url=url,notes=notes,components=len(docs),total_components=len(root))
        rec={'authors':dict(id=a,name=author,works_path=f'authors/{a}/works'),'works':dict(id=f'{a}/{w}',author=a,work=w,title=title,directory=f'authors/{a}/works/{w}'),'sources':source,'variants':variant}
        yield rec,data,ids

def research(cache,output,manifest_raw):
    m=json.loads(manifest_raw)
    if m['version']!='2026.10' or m['license']!='cc-by-nc-sa-4.0':raise ValueError('SCTA research grant changed')
    target=output/'research'/'scta-2026.10';target.mkdir(parents=True,exist_ok=True)
    (target/'manifest.json').write_bytes(manifest_raw)
    files={}
    for name in ('citationdf.csv.gz','ancestordf.csv.gz','question_titles.json'):
        path=cache/name; raw=path.read_bytes();pin=m['files']['data/'+name]
        if len(raw)!=pin['size'] or sha(raw)!=pin['sha256']:raise ValueError('research file changed '+name)
        files[name]=raw
    # ID-only tables do not reproduce withheld textual readings. Preserve exact
    # upstream bytes and label unresolved/non-SCTA endpoints in the summary.
    stats={}
    for name in ('citationdf.csv.gz','ancestordf.csv.gz'):
        (target/name).write_bytes(files[name]);count=valid=0
        with gzip.open(cache/name,'rt',encoding='utf-8') as f:
            for row in csv.DictReader(f):
                count+=1
                valid+=all(re.fullmatch(r'https?://scta\.info/resource/[^\s,]+',v or '') is not None for v in row.values())
        stats[name]={'rows':count,'two_scta_uris':valid,'status':'identifier-only, endpoints unqualified'}
    out=[];verified=set()
    for key in sorted(SPECS):
        raw=(cache/(key+'.xml')).read_bytes()
        for rec,data,ids in records(key,raw):
            p=output/rec['variants']['path'];p.parent.mkdir(parents=True,exist_ok=True);p.write_bytes(data);out.append(rec);verified.update(ids)
    titles=json.loads(files['question_titles.json'])
    subset={k:v for k,v in titles.items() if k in verified}
    (target/'question_titles_verified_subset.json').write_bytes(json_bytes(subset))
    summary={'schema':1,'source':'https://huggingface.co/datasets/scta/scta-corpus','revision':REV,'licence':'CC-BY-NC-SA-4.0','tier':'B','credit':'Scholastic Commentaries and Texts Archive, SCTA corpus 2026.10; source manifest retained. Question titles subset matched to explicit xml:id in seven independently cleared TEI corpora.','tables':stats,'question_titles_total':len(titles),'question_titles_subset':len(subset),'records':out}
    (target/'summary.json').write_bytes(json_bytes(summary))
    return summary

def retrieve(cache):
    cache.mkdir(parents=True,exist_ok=True)
    if not (cache/'manifest.json').exists():
        from huggingface_hub import hf_hub_download
        for name in ('manifest.json','data/citationdf.csv.gz','data/ancestordf.csv.gz','data/question_titles.json'):
            p=Path(hf_hub_download('scta/scta-corpus',name,repo_type='dataset',revision=REV))
            (cache/name.rsplit('/',1)[-1]).write_bytes(p.read_bytes())
    for key in SPECS:
        p=cache/(key+'.xml')
        if not p.exists():p.write_bytes(fetch(API+key+'?format=xml','scta.info'))

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('cache',type=Path);p.add_argument('output',type=Path);p.add_argument('--fetch',action='store_true');a=p.parse_args()
    if a.fetch:retrieve(a.cache)
    d=research(a.cache,a.output,(a.cache/'manifest.json').read_bytes());print(len(d['records']),d['tables'],d['question_titles_subset'])
if __name__=='__main__':main()
