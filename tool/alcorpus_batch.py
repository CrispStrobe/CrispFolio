#!/usr/bin/env python3
"""Build reproducible candidate evidence across the pinned ALCorpus witnesses.

This produces coordinates and suggestions, not reader-ready alignments or gold.
Source/target order is retained; unique labels may still be coincidental.
"""
import argparse
from collections import Counter, defaultdict
import hashlib
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET
from alcorpus_index import REGISTRY, rows, LICENSE, REVISION
from alcorpus_propose import bibliography, profiles
from mirror_alcorpus import NS, reading_text
from alcorpus_find import verified_tei
from alcorpus_length import length_path

# Reviewed whole-work suffix exceptions already documented in docs/alcorpus.md.
SUFFIXES={'albu-intro':('her','js'),'algorismi-algebra':('gc','rc'),
          'fara-scien':('gc',),'kindi-int':('dg','gc'),'mesue-aph':('a','b'),
          'rhaz-alman':('b',),'saffar-astrolab':('js','pt')}
PARTIAL={'alcorpus-gazali-maqasid.ar':('alcorpus-gazali-maqasid-log.la','logic only'),
         'alcorpus-avic-vircord.ar':('alcorpus-avic-speccord.la','chapters 2–9 only')}
SKIP={'note','figure','fw','front','back','choice'}


def edges(reg):
    works={w['id']:w for w in reg['works']}
    for key,w in sorted(works.items()):
        if w['language']!='ar':continue
        stem=key.removesuffix('.ar')
        targets=[(stem+'.la','whole-work candidate','shared upstream stem')]
        targets.extend((stem+'-'+s+'.la','whole-work candidate','reviewed alternate translation suffix') for s in SUFFIXES.get(stem.removeprefix('alcorpus-'),()))
        if key in PARTIAL: targets.append((PARTIAL[key][0],PARTIAL[key][1],'explicit partial-translation catalogue record'))
        for target,scope,method in targets:
            if target not in works:continue
            v=works[target]
            if w['author']!=v['author']:raise ValueError('author disagreement: '+key+' '+target)
            yield w,v,scope,method


def extract(doc):
    body=doc.find('t:text/t:body',NS)
    if body is None:raise ValueError('missing TEI body')
    refs=bibliography(doc)
    positions=defaultdict(list); labels=defaultdict(list); para=[]; nodes=0; current=None; pending=[]; pages={}
    def add(key,ordinal,loc,dest):
        # Keep unresolved gap (null paragraph) rather than assigning a false anchor.
        dest[key].append({'paragraph':ordinal,'node':loc})
    def walk(el,current=None):
        nonlocal nodes
        kind=el.tag.rsplit('}',1)[-1]
        if kind in SKIP:return
        nodes+=1; loc=nodes
        if kind=='p':
            value=reading_text(el); para.append(value); current=len(para)
            if el.get('n'):add(('p-label',el.get('n')),current,loc,labels)
            while pending:
                key,n,dest=pending.pop(0);add(key,current,n,dest)
        n=el.get('n'); ref=el.get('edRef'); bibl=refs.get(ref)
        key=None; dest=positions
        if n and bibl and kind=='pb':
            pages[bibl]=n;key=('page',bibl,n)
        elif n and bibl and kind=='lb' and bibl in pages:
            key=('page-line',bibl,pages[bibl],n)
        elif n and kind=='milestone':
            unit=el.get('unit','')
            m=re.fullmatch(r'([^,]+),\s*([^,]+)',n)
            if bibl and m: key=('page-line',bibl,m[1].strip(),m[2].strip())
            elif unit in {'par','chunk'} and re.fullmatch(r'\d+[a-z]?',n):
                key=('milestone-'+unit,n);dest=labels
        if key:
            if current is None: pending.append((key,loc,dest))
            else:add(key,current,loc,dest)
        for c in el:walk(c,current)
    walk(body)
    for key,loc,dest in pending:add(key,None,loc,dest)
    return {'paragraphs':para,'positions':positions,'labels':labels,'body_nodes':nodes,
            'division_roots':body.findall('t:div',NS)}


def match(left,right,method):
    evidence=[]
    for key in sorted(left.keys()|right.keys()):
        a,b=left.get(key,[]),right.get(key,[])
        if not a or not b:status='one-sided'
        elif len(a)==len(b)==1 and a[0]['paragraph'] is not None and b[0]['paragraph'] is not None:status='unique-candidate'
        else:status='ambiguous-or-unanchored'
        evidence.append({'key':list(key),'source':a,'target':b,'status':status,'method':method})
    return evidence


def pair_evidence(w,v,scope,method,left,right):
    lp,rp=left['positions'],right['positions']
    # Only coordinates from identical bibliography entries are comparable.
    common={k[1] for k in lp}&{k[1] for k in rp}
    locations=match({k:x for k,x in lp.items() if k[1] in common},{k:x for k,x in rp.items() if k[1] in common},'shared-bibliography-coordinate')
    # Number labels do not establish a shared edition; remain unverified proposals.
    numbered=match(left['labels'],right['labels'],'unique-editorial-label-review')
    structural=profiles(left['division_roots'],right['division_roots'])[:3]
    result=locations+numbered
    counts=Counter(x['method']+' / '+x['status'] for x in result)
    return {'source':w['id'],'target':v['id'],'source_sha256':w['sha256'],'target_sha256':v['sha256'],
            'scope':scope,'work_evidence':method,'source_paragraphs':len(left['paragraphs']),'target_paragraphs':len(right['paragraphs']),
            'source_body_nodes':left['body_nodes'],'target_body_nodes':right['body_nodes'],
            'shared_bibliographies':sorted(common),'summary':dict(counts),'structure_candidates':structural,
            'anchors':result,'length_baseline':length_path([len(p.split()) for p in left['paragraphs']],[len(p.split()) for p in right['paragraphs']]) if scope=='whole-work candidate' else {'status':'abstain-partial-scope','rows':[]},'status':'candidates-only','direction':'both via source/target coordinate pairs'}


def run(snapshot,reg):
    list(rows(reg))
    cache={}
    results=[]
    for w,v,scope,method in edges(reg):
        for edition in (w,v):
            key=edition['id']
            if key not in cache:cache[key]=extract(verified_tei(snapshot,edition))
        results.append(pair_evidence(w,v,scope,method,cache[w['id']],cache[v['id']]))
    return results,cache


def terms_from_reviewed(cache,results):
    # The existing reader documentation independently identifies the 96 numbered
    # paragraphs of this particular pair. Other label matches are NOT gold.
    a,b='alcorpus-aver-mcint.ar','alcorpus-aver-mcint.la'
    result=next(r for r in results if r['source']==a and r['target']==b)
    examples=[]
    def tokens(value,lang):
        if lang=='ar':value=re.sub(r'[\u064b-\u065f\u0670]','',value);pat=r'[\u0621-\u063a\u0641-\u064a\u0671]{3,}'
        else:value=value.casefold();pat=r'[a-z]{3,}'
        return set(re.findall(pat,value))
    for link in result['anchors']:
        if link['key'][0]!='p-label' or link['status']!='unique-candidate' or not link['key'][1].isdigit():continue
        number=int(link['key'][1])
        if not 1<=number<=96:continue
        ai,bi=(link[k][0]['paragraph'] for k in ['source','target'])
        examples.append((number,tokens(cache[a]['paragraphs'][ai-1],'ar'),tokens(cache[b]['paragraphs'][bi-1],'la')))
    if len(examples)!=96:raise ValueError('reviewed paragraph coverage changed')
    ac,bc=Counter(),Counter()
    for _,x,y in examples: ac.update(x);bc.update(y)
    support=defaultdict(list)
    for i,x,y in examples:
        for ar in x:
            if not 3<=ac[ar]<=len(examples)*.5:continue
            for la in y:
                if 3<=bc[la]<=len(examples)*.5:support[(ar,la)].append(i)
    by_ar=defaultdict(list)
    for (ar,la),hits in support.items():
        if len(hits)<3:continue
        dice=2*len(hits)/(ac[ar]+bc[la])
        if dice>=.50:by_ar[ar].append({'ar':ar,'la':la,'cooccurrences':len(hits),'ar_paragraphs':ac[ar],'la_paragraphs':bc[la],
                                    'dice':round(dice,6),'paragraph_labels':sorted(hits),'status':'unqualified-attested-cooccurrence'})
    terms=[t for ar in sorted(by_ar) for t in sorted(by_ar[ar],key=lambda t:(-t['dice'],-t['cooccurrences'],t['la']))[:3]]
    return {'source':a,'target':b,'source_sha256':result['source_sha256'],'target_sha256':result['target_sha256'],
            'reviewed_paragraph_pairs':len(examples),'method':'binary paragraph co-occurrence, Dice; not word alignment or calibrated confidence',
            'reader_evidence':'https://github.com/CrispStrobe/CrispFolio/blob/main/docs/alcorpus-linking.md','terms':terms}


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('snapshot',type=Path);p.add_argument('output',type=Path);a=p.parse_args()
    reg=json.loads(REGISTRY.read_bytes());results,cache=run(a.snapshot,reg);a.output.mkdir(parents=True,exist_ok=True)
    meta={'revision':REVISION,'licence':LICENSE,'tier':'B','credit':'Arabic and Latin Corpus v0.4.0, Dag Nikolaus Hasse et al., https://doi.org/10.5281/zenodo.21065898; derived candidate annotations, no text payload.'}
    summary={'pairs':len(results),'arabic_editions':len({r['source'] for r in results}),'latin_editions':len({r['target'] for r in results}),'pairs_with_coordinate_candidates':sum(any(x['method']=='shared-bibliography-coordinate' and x['status']=='unique-candidate' for x in r['anchors']) for r in results),'pairs_with_label_candidates':sum(any(x['method']=='unique-editorial-label-review' and x['status']=='unique-candidate' for x in r['anchors']) for r in results),'pairs_with_profile_candidates':sum(bool(r['structure_candidates']) for r in results),'unique_candidate_anchors':sum(sum(x['status']=='unique-candidate' for x in r['anchors']) for r in results),'pairs_with_length_baseline':sum(r['length_baseline']['status']=='unqualified-length-path' for r in results)}
    def save(name,data): (a.output/name).write_text(json.dumps(data,ensure_ascii=False,sort_keys=True,indent=2)+'\n',encoding='utf-8')
    # Compact per-edge files allow consumers to fetch only the pair they need.
    index=[]
    for r in results:
        name=r['source']+'--'+r['target']+'.json';save(name,meta|r)
        index.append({k:v for k,v in r.items() if k not in ('anchors','structure_candidates','length_baseline')}|{'path':name,'sha256':hashlib.sha256((a.output/name).read_bytes()).hexdigest()})
    save('index.json',meta|{'summary':summary,'pairs':index,'status':'candidates-only'})
    lexical=terms_from_reviewed(cache,results);save('terms.json',meta|lexical)
    print(json.dumps(summary|{'term_candidates':len(lexical['terms'])},sort_keys=True))


if __name__=='__main__':main()
