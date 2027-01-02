#!/usr/bin/env python3
"""Reconcile unlinked catalogue languages against a local HF catalogue snapshot.

All external links and matches are leads, not clearance or claims of identity.
No protected edition is fetched; no source is auto-imported.
"""
import argparse
from collections import Counter, defaultdict
import hashlib
import json
from pathlib import Path
import re
from urllib.parse import urlsplit
from alcorpus_catalogue import norm

LANG = {'ar':'Arabic Print or Manuscript','la':'Latin Print or Manuscript'}
EXCLUDED_FORMATS = {'pdf','jpg','png','jpeg','tif','tiff','djvu','image','iiif'}


def aliases(author):
    # Preserve pseudonymous author details; do not strip Ps.- or anonymous labels.
    raw = re.split(r'[(),]', author)
    terms = [norm(x) for x in raw if x.strip()]
    return {t for t in terms if len(t)>2 and t not in {'anonymous','unknown'}}


def title_set(row):
    result = {norm(row.get('title',''))}
    for t in row.get('alternate_titles',[]) or []:
        if isinstance(t,dict): result.add(norm(t.get('title','') or ''))
    return result-{''}


def jsonl(file):
    return [json.loads(l) for l in file.read_text(encoding='utf-8').splitlines() if l.strip()]


def load_index(folder):
    filenames=['authors.jsonl','works.jsonl','sources.jsonl','variants.jsonl','translations.jsonl']
    rows={name:jsonl(folder/name) for name in filenames}
    hashes={name:hashlib.sha256((folder/name).read_bytes()).hexdigest() for name in filenames}
    authors={r['id']:r['name'] for r in rows['authors.jsonl']}
    works={(r['author'],r['work']):r for r in rows['works.jsonl']}
    sources={(r['author'],r['work'],r['source']):r for r in rows['sources.jsonl']}
    index=defaultdict(list)
    for v in rows['variants.jsonl']:
        # Index real textual variants, not facsimiles or metadata-only rows.
        form=(v.get('format') or '').lower()
        if form in EXCLUDED_FORMATS or not v.get('path') or not v.get('sha256'):
            continue
        aid=v.get('author'); work=works.get((aid,v.get('work')),{}); source=sources.get((aid,v.get('work'),v.get('source')),{})
        name=authors.get(aid,'')
        entry={'id':v['id'],'path':v['path'],'language':v.get('language'),
               'author':name,'title':work.get('title') or source.get('title'),
               'titles':sorted(title_set(work)|title_set(source)), 'licence':v.get('licence'),
               'tier':v.get('tier'),'sha256':v['sha256'],'source':source.get('url')}
        for alias in aliases(name): index[(alias,v.get('language'))].append(entry)
    return index,hashes,{k:len(v) for k,v in rows.items()}


def candidates(row,lang,index,limit=8):
    titles={norm(row['title']),norm(row['languages'][lang]['title'])}-{''}
    found={}
    for alias in aliases(row['author']):
        for entry in index.get((alias,lang),[]):
            if entry['id'] in found: continue
            if titles.intersection(entry['titles']):
                found[entry['id']]={k:v for k,v in entry.items() if k!='titles'}|{'status':'exact-title-review; translation identity not established'}
    return sorted(found.values(),key=lambda x:x['id'])[:limit]

# Individually reviewed counterpart scope and hash. These are not assertions
# that the surviving witness is the exact translation listed by ALCorpus.
REVIEWED = {
    ('transl58','la'): ('averroes/scta-xch7dn/scta-reading/la-tei','5f990ec6ed3457af781d9e745c0a91b1e88692f47235ab447e669ee9ce175525','SCTA draft Long Commentary on Metaphysics; 11 source components'),
    ('transl59','la'): ('averroes/scta-cnag1q/scta-reading/la-tei','a11b349a0d5c92d5f399665fa0e7f903c25dd44a31c4337cb4231e77398bbf8c','SCTA draft Long Commentary on Physics; 8 source components'),
    ('transl114','ar'): ('ikhwan-al-safa/rasail/hindawi-hallberg-95926405/ar-etext','d8fec20f3338ff708c54b0dcaaa84a54a774994098b3006f16f6b916d84793e8','Epistle 14; source line 3407; Latin translation is partial'),
    ('transl115','ar'): ('ikhwan-al-safa/rasail/hindawi-hallberg-95926405/ar-etext','d8fec20f3338ff708c54b0dcaaa84a54a774994098b3006f16f6b916d84793e8','Epistle 4; source line 1318; Latin translation is partial'),
    ('transl116','ar'): ('ikhwan-al-safa/rasail/hindawi-hallberg-82924024/ar-etext','aef30284a29433761ebb7906112e12a51be2dd8a4e08abd06ea38a444215d833','Epistle 52; source line 3744; Latin translation is partial'),
}

def reviewed_counterpart(row, lang, by_id):
    spec=REVIEWED.get((row['id'].split(':')[-1],lang))
    if spec is None:return None
    key,sha,scope=spec
    v=by_id.get(key)
    if not v or v['sha256']!=sha:raise ValueError('reviewed counterpart changed: '+key)
    return {k:v.get(k) for k in ('id','path','sha256','language','licence','tier')}|{'scope':scope,'status':'reviewed work/section counterpart; no passage alignment'}



def missing(catalogue,index,by_id=None):
    by_id=by_id or {}
    result=[]
    for row in catalogue['records']:
        for lang,label in LANG.items():
            side=row['languages'][lang]
            if side['texts']: continue
            details=[d for d in row['details'] if d['label']==label]
            extant='not-extant' if 'not extant' in side['title'].casefold() else 'unspecified' if side['title'].strip() in {'','—','-','–'} else 'check'
            leads=[]
            for d in details:
                for link in d['links']:
                    host=urlsplit(link['url']).netloc
                    kind='possible-etext' if host in {'dare.uni-koeln.de','www.graeco-arabic-studies.org'} else 'edition-or-witness-reference'
                    leads.append({**link,'kind':kind,'rights':'unverified; do not redistribute'})
            matches=candidates(row,lang,index) if extant!='not-extant' else []
            reviewed=reviewed_counterpart(row,lang,by_id)
            state='reviewed-counterpart' if reviewed else 'reported-not-extant' if extant=='not-extant' else 'existing-variant-candidate' if matches else 'external-reference' if leads else 'research-needed'
            result.append({'record_id':row['id'],'source_url':row['source_url'],'author':row['author'],'work':row['title'],'language':lang,
                           'target_title':side['title'],'translator':row['translator'],'subjects':row['subjects'],
                           'extantness':extant,'status':state,'existing_candidates':matches,'reviewed_counterpart':reviewed,'references':leads,'bibliography':details})
    return result


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('catalogue',type=Path);p.add_argument('hf_catalogue',type=Path);p.add_argument('--revision',required=True);a=p.parse_args()
    if not re.fullmatch(r'[0-9a-f]{40,64}',a.revision): raise ValueError('pin the HF catalogue revision')
    cat=json.loads(a.catalogue.read_bytes());index,hashes,counts=load_index(a.hf_catalogue);rows=missing(cat,index,{v['id']:v for v in jsonl(a.hf_catalogue/'variants.jsonl')})
    print(json.dumps({'schema':1,'catalogue_sha256':hashlib.sha256(a.catalogue.read_bytes()).hexdigest(),'source':cat['source_url'],'credit':cat['credit'],'licence':cat['licence'],'tier':'B','hf_revision':a.revision,'hf_catalogue_sha256':hashes,'hf_counts':counts,'summary':{'missing_sides':len(rows),'statuses':dict(Counter(r['status'] for r in rows)),'existing_title_candidates':sum(len(r['existing_candidates']) for r in rows)},'records':rows},ensure_ascii=False,indent=2,sort_keys=True))


if __name__=='__main__':main()
