#!/usr/bin/env python3
"""Third held-out retrieval roster for independently corroborated residuals.

No local texts, lexical tables or model vectors are published. Ugarit pairs
are new to retrieval rosters (not audited pretraining holdouts); Biblical
and AlCorpus edition references are explicitly structural proxies.
"""
import argparse
from collections import Counter
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET

from prepare_strict_residual import (UG, LICENCE, PRIOR, norm, ROOT)
from prepare_parallel_robustness import pack, digest
from prepare_parallel_stress import UGARIT, HF, checked, keyed, select
from prepare_bible_boundary_panels import checked as bible_checked, verses, PINS, STEP_URL
from prepare_window_support import add_cross_work_cases
from mirror_alcorpus import NS, metadata, reading_text

BIBLE = (('Jas','JAM',2,26), ('1Jn','1JO',3,24))
BIBLE_CONFIRM = (('Heb','HEB',11,40), ('2Pe','2PE',1,21))
PREVIOUS = PRIOR + ('strict-residual-qualification.json','strict-residual-v2-qualification.json')
ALCORPUS_REV = '367369bf22532f512d5437ff9c759f08babc27b6'


def load_ugarit(source):
    checked(source,'LICENSE-CC-BY-SA.md',20132,LICENCE)
    sources={}
    for language,(size,sha,n) in UG.items():
        rows=json.loads(checked(source,f'grc-{language}-goldstandards.json',size,sha))
        if len(rows)!=n or not all(r['alignment'] for r in rows):raise ValueError('Wrong annotation census')
        sources[language]=rows
    return sources


def examined_ids(sources, receipts):
    selected={k:set() for k in sources}; excluded=set()
    for name in receipts:
        data=json.loads((ROOT/name).read_bytes())
        for p in data['panels']:
            if not p['id'].startswith('ugarit-'):continue
            language={'eng':'eng','la':'lat','lat':'lat'}[p['pair'].split('-')[-1]]
            for i in p['selectedRefs']:
                i=int(i); selected[language].add(i)
                excluded.update(norm(sources[language][i][k]) for k in ('grc',language))
    return selected,excluded


def ugarit_panels(source, confirmation=False):
    data=load_ugarit(source);_,excluded=examined_ids(data,PREVIOUS+ (('dual-residual-qualification.json',) if confirmation else ()))
    panels=[]
    for language,rows in data.items():
        a,b=[Counter(norm(r[k]) for r in rows) for k in ('grc',language)]
        eligible=[(str(i),r) for i,r in enumerate(rows)
                  if a[norm(r['grc'])]==b[norm(r[language])]==1
                  and not ({norm(r['grc']),norm(r[language])}&excluded)]
        use=select(keyed((i,r['grc']) for i,r in eligible),keyed((i,r[language]) for i,r in eligible),6 if confirmation else 12)
        excluded.update(norm(r[k]) for r in use for k in ('source','target'))
        size,sha,_=UG[language]
        panels.append(dict(id=('ugarit-dual-confirm-grc-' if confirmation else 'ugarit-dual-grc-')+language,pair='grc-'+('la' if language=='lat' else language),
                           labelKind='independent candidate sentence pairs; retrieval-held-out rows',
                           availablePairs=len(eligible),rows=use,
                           inputs=[dict(url=UGARIT+f'grc-{language}/grc-{language}-goldstandards.json',bytes=size,sha256=sha,
                                        licence='CC-BY-SA-4.0 annotations; local only',
                                        credit='Palladino, Shamsian, Yousef, Wright, d’Orange Ferreira and dos Reis'),
                                   dict(url=UGARIT+'LICENSE-CC-BY-SA.md',bytes=20132,sha256=LICENCE)]))
    return panels


def bible_panels(source,confirmation=False):
    step=bible_checked(source,'step-tvtms.txt').decode('utf-8-sig')
    if 'Data created by www.STEPBible.org based on work at Tyndale House Cambridge (CC BY 4.0)' not in step:
        raise ValueError('Missing versification grant')
    data=[verses(source,ed) for ed in ('arb-vd','latVUC')]; panels=[]
    for abbr,book,ch,last in BIBLE_CONFIRM if confirmation else BIBLE:
        if re.search(r'\b'+abbr+r'\.'+str(ch)+r':',step):raise ValueError('Listed chapter exception')
        sides=[]
        for side in data:
            v={n:t for (bk,c,n),t in side.items() if bk==book and c==ch}
            if set(v)!=set(range(1,last+1)):raise ValueError('Wrong chapter census')
            sides.append(keyed((f'{book}.{ch}:{n}',v[n]) for n in range(1,last+1)))
        panels.append(dict(id=('bible-dual-confirm-' if confirmation else 'bible-dual-')+book.lower()+str(ch),pair='ar-la',
                           labelKind='common edition verse-reference proxy; no listed TVTMS exceptions in chapter',
                           availablePairs=last,rows=select(*sides,6 if confirmation else 8),
                           inputs=[dict(url='https://ebible.org/Scriptures/'+n,sha256=PINS[n],licence='Public Domain',credit=c)
                                   for n,c in [('arb-vd_vpl.zip','Arabic Van Dyck'),('latVUC_vpl.zip','Clementine Vulgate')]]+
                                  [dict(url=STEP_URL,sha256=PINS['step-tvtms.txt'],licence='CC-BY-4.0',
                                        credit='Tyndale House Cambridge and STEPBible.org')]))
    return panels


def alcorpus_witness(source,slug,language):
    reg=json.loads((Path(__file__).with_name('alcorpus_works.json')).read_bytes())
    if reg['revision']!=ALCORPUS_REV:raise ValueError('Changed corpus revision')
    ident='alcorpus-'+slug+'.'+language
    w=next(w for w in reg['works'] if w['id']==ident)
    raw=checked(source,ident+'.xml',w['bytes'],w['sha256'])
    metadata(slug+'_'+language+'.xml',raw)
    return ET.fromstring(raw),dict(url=HF+ALCORPUS_REV+'/'+w['path'],bytes=w['bytes'],sha256=w['sha256'],
                                licence=w['licence'],credit=w['credit'],edition=w['edition'])


def medieval_panel(source,confirmation=False):
    # Full short paragraphs, not clipped windows. Choose a single matching
    # editorial tract/differentia once, before any similarity scoring.
    slug='albu-coni';section='2' if confirmation else '4';last=12 if confirmation else 11;sides=[]; inputs=[]
    for language in ('ar','la'):
        root,record=alcorpus_witness(source,slug,language)
        d=root.findall(".//t:body//t:div[@type='tractatus'][@n='I']/t:div[@type='differentia'][@n='"+section+"']",NS)
        if len(d)!=1:raise ValueError('Unexpected tractatus/differentia')
        rows=keyed((p.get('n'),reading_text(p)) for p in d[0].findall('.//t:p',NS) if p.get('n'))
        if list(rows)!=[str(i) for i in range(1,last+1)]:raise ValueError('Unverified paragraph numbering')
        sides.append(rows);inputs.append(record)
    refs=[r for r in sides[0] if r in sides[1] and max(len(s[r].split()) for s in sides)<=110]
    use=select(*[keyed(('I.'+section+'.'+r,s[r]) for r in refs) for s in sides],6)
    return dict(id='albu-coni-i'+section,pair='ar-la',labelKind='shared editorial tractatus/differentia/paragraph proxy',
                availablePairs=len(refs),rows=use,inputs=inputs)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('ugarit',type=Path);p.add_argument('bible',type=Path);p.add_argument('alcorpus',type=Path);p.add_argument('output',type=Path)
    p.add_argument('--confirmation',action='store_true');a=p.parse_args()
    panels=ugarit_panels(a.ugarit,a.confirmation)+bible_panels(a.bible,a.confirmation)+[medieval_panel(a.alcorpus,a.confirmation)]
    pack(panels,a.output,'qualification')
    add_cross_work_cases(a.output,[(panels[2]['id'],panels[3]['id']),(panels[3]['id'],panels[4]['id'])])


if __name__=='__main__':main()
