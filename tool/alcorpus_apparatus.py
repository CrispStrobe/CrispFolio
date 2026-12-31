#!/usr/bin/env python3
"""Audit retained editorial apparatus and optional separately obtained website TEI.
No website coordinates are projected onto the immutable editions."""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import xml.etree.ElementTree as ET
from alcorpus_index import REGISTRY, rows
from alcorpus_find import verified_tei
from mirror_alcorpus import NS, reading_text

TAGS={'pb','lb','div','milestone','note','app','rdg','choice','corr','sic','l','lg','head','fw'}
ATTRS={'n','edRef','facs','ref','target','unit','type','{http://www.w3.org/XML/1998/namespace}id'}
SITE={'Aris_Meteora_ar.xml':'alcorpus-aris-meteora.ar','Aris_Meteora_la.xml':'alcorpus-aris-meteora.la',
      'Aver_MCInt_ar.xml':'alcorpus-aver-mcint.ar','Aver_MCInt_la.xml':'alcorpus-aver-mcint.la',
      'Avic_Met_ar.xml':'alcorpus-avic-met.ar','Avic_Met_la.xml':'alcorpus-avic-met.la',
      'Fara_Scien_GC_la.xml':'alcorpus-fara-scien-gc.la','Fara_Scien_ar.xml':'alcorpus-fara-scien.ar'}

def inspect(doc):
    body=doc.find('t:text/t:body',NS)
    if body is None:raise ValueError('missing TEI body')
    tags,attrs=Counter(),Counter()
    for e in body.iter():
        tag=e.tag.rsplit('}',1)[-1]
        if tag in TAGS:
            tags[tag]+=1
            for key in ATTRS.intersection(e.attrib):attrs[tag+'/'+key]+=1
    reading=' '.join(reading_text(body).split())
    return {'tags':dict(tags),'attributes':dict(attrs),'reading_sha256':hashlib.sha256(reading.encode()).hexdigest()}

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('snapshot',type=Path);p.add_argument('--site-samples',type=Path);a=p.parse_args()
    reg=json.loads(REGISTRY.read_bytes());list(rows(reg))
    result={}
    for w in reg['works']:
        result[w['id']]={'edition_sha256':w['sha256'],**inspect(verified_tei(a.snapshot,w))}
    samples=[]
    if a.site_samples:
        for name,key in SITE.items():
            src=a.site_samples/name
            if not src.is_file():continue
            raw=src.read_bytes();doc=ET.fromstring(raw);stats=inspect(doc)
            if key not in result:raise ValueError('missing pinned edition '+key)
            other=result[key]
            samples.append({'website_filename':name,'website_sha256':hashlib.sha256(raw).hexdigest(),
                'edition':key,'body_reading_equal':stats['reading_sha256']==other['reading_sha256'],
                'tags_equal':stats['tags']==other['tags'],'attributes_equal':stats['attributes']==other['attributes'],
                'website_counts':stats,'status':'comparison only; website coordinates not imported'})
    total=Counter()
    for item in result.values():total.update(item['tags'])
    print(json.dumps({'schema':1,'tier':'B','licence':reg['licence'],'revision':reg['revision'],'summary':dict(total),'editions':result,'website_samples':samples},ensure_ascii=False,indent=2,sort_keys=True))
if __name__=='__main__':main()
