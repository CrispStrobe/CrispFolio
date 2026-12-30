#!/usr/bin/env python3
"""Train local association tables, disjoint from all queried retrieval rows.

Fixed Ugarit examined sure links; separate Arabic/Latin Bible books and
previously examined medieval works. No private or copyrighted source
redistribution. The receipt contains only source pins and aggregate counts.
"""
import argparse
from collections import defaultdict
import json
from pathlib import Path
import re
from hashlib import sha256

from prepare_dual_residual import load_ugarit, examined_ids, alcorpus_witness
from prepare_strict_residual import PRIOR, UG, LICENCE, norm
from prepare_parallel_stress import UGARIT
from prepare_bible_boundary_panels import checked, verses, PINS, STEP_URL
from mirror_alcorpus import NS, reading_text
from semantic_lexical_corroboration import fit

# Disjoint whole training books from Romans, Ephesians, Colossians,
# 1 Corinthians, James and 1 John. Skip every chapter named in TVTMS.
BOOKS=(('Gen','GEN'),('Exo','EXO'),('Mat','MAT'),('Mrk','MAR'),('Luk','LUK'),('Act','ACT'))
MEDIEVAL=('nico-plan','aver-mcint')


def hash_json(value):
    return sha256(json.dumps(value,ensure_ascii=False,sort_keys=True,separators=(',',':')).encode()).hexdigest()


def biblical_pairs(source):
    step=checked(source,'step-tvtms.txt').decode('utf-8-sig')
    if 'Data created by www.STEPBible.org based on work at Tyndale House Cambridge (CC BY 4.0)' not in step:
        raise ValueError('Missing versification licence')
    ar,la=verses(source,'arb-vd'),verses(source,'latVUC')
    groups=[defaultdict(dict),defaultdict(dict)]
    for data,out in zip((ar,la),groups):
        for (book,ch,v),text in data.items():out[(book,ch)][v]=text
    pairs=[];chapters=[]
    for abbr,book in BOOKS:
        for b,ch in sorted(groups[0]):
            if b!=book or re.search(r'\b'+abbr+r'\.'+str(ch)+r':',step):continue
            a,z=groups[0][b,ch],groups[1].get((b,ch),{})
            if set(a)!=set(z) or not a or set(a)!=set(range(1,max(a)+1)):continue
            chapters.append(f'{b}.{ch}')
            pairs.extend((a[v],z[v],None) for v in sorted(a))
    return pairs,chapters


def medieval_pairs(source, ugarit):
    pairs=[];sources=[]
    for slug in MEDIEVAL:
        roots=[]
        for lang in ('ar','la'):
            root,record=alcorpus_witness(ugarit if slug=='aver-mcint' else source,slug,lang)
            roots.append(root);sources.append(record)
        sides=[]
        for root in roots:
            items=defaultdict(list)
            for p in root.findall('.//t:body//t:p',NS):
                if p.get('n') and reading_text(p).strip():items[p.get('n')].append(reading_text(p))
            sides.append({k:v[0] for k,v in items.items() if len(v)==1})
        # Shared unique editorial paragraph identifiers, not span gold.
        pairs.extend((sides[0][r],sides[1][r],None) for r in sides[0] if r in sides[1])
    return pairs,sources


def queried_texts(bundles):
    """Read only unlabeled text/window indexes for exact duplicate exclusion."""
    out=set()
    for b in bundles:
        enc=json.loads((b/'encoding.json').read_bytes()); manifest=json.loads((b/'manifest.json').read_bytes())
        texts=list(dict.fromkeys(r[k] for r in enc['pairs']['windows']['rows'] for k in ('source','target')))
        for panel in manifest['panels']:
            for a,z in panel['cases'].values():
                for unit in a+z:out.add(norm(' '.join(texts[i] for i in unit['windows'])))
    return out


def train(ugarit,bible,alcorpus,bundles):
    excluded=queried_texts(bundles);data=load_ugarit(ugarit);selected,_=examined_ids(data,PRIOR)
    models={};audit={'queryExclusion':dict(rule='Exclude exact normalized candidate text from training; for Bible exclude entire held-out books; no reference labels used for text exclusion',
                                         normalizedUnits=len(excluded),inputSha256=sorted(sha256((b/'encoding.json').read_bytes()).hexdigest() for b in bundles))}
    for lang in ('eng','lat'):
        pair='grc-'+('la' if lang=='lat' else lang)
        ids=sorted(i for i in selected[lang] if not ({norm(data[lang][i][k]) for k in ('grc',lang)} & excluded))
        rows=[data[lang][i] for i in ids];size,sha,_=UG[lang]
        table,counts=fit([(r['grc'],r[lang],r['alignment']) for r in rows],'grc','la' if lang=='lat' else lang,
                         annotated=True,minimum=1,min_dice=.10)
        models[pair]={'annotated':table};audit[pair]=dict(counts=counts,trainingRowIds=ids,
          source=dict(url=UGARIT+f'grc-{lang}/grc-{lang}-goldstandards.json',sha256=sha,bytes=size,licence='CC-BY-SA-4.0 annotations; local only',licenceSha256=LICENCE),
          tableSha256=hash_json(table))
    rows,chapters=biblical_pairs(bible)
    rows=[r for r in rows if not ({norm(r[0]),norm(r[1])}&excluded)]
    tbl,counts=fit(rows,'ar','la',minimum=3,min_dice=.08)
    historical,sources=medieval_pairs(alcorpus,ugarit)
    historical=[r for r in historical if not ({norm(r[0]),norm(r[1])}&excluded)]
    med,mc=fit(historical,'ar','la',minimum=2,min_dice=.08)
    models['ar-la']={'bible':tbl,'medieval':med}
    audit['ar-la']=dict(bible=dict(counts=counts,chapters=chapters,sourceSha256=PINS,referenceUrl=STEP_URL,
                                 editionLicence='Public Domain',referenceLicence='CC-BY-4.0',tableSha256=hash_json(tbl)),
                        medieval=dict(counts=mc,sources=sources,tableSha256=hash_json(med)))
    return models,audit


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('ugarit',type=Path);p.add_argument('bible',type=Path);p.add_argument('alcorpus',type=Path)
    p.add_argument('output',type=Path);p.add_argument('bundles',nargs='+',type=Path);a=p.parse_args()
    tables,audit=train(a.ugarit,a.bible,a.alcorpus,a.bundles)
    a.output.mkdir(parents=True,exist_ok=True)
    (a.output/'tables.local.json').write_text(json.dumps(tables,ensure_ascii=False,sort_keys=True,separators=(',',':')))
    (a.output/'training-audit.json').write_text(json.dumps(audit,ensure_ascii=False,sort_keys=True,indent=2)+'\n')
    print({k:({n:x['counts'] for n,x in v.items()} if k=='ar-la' else v['counts']) for k,v in audit.items() if k!='queryExclusion'})


if __name__=='__main__':main()
