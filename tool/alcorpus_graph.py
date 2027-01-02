#!/usr/bin/env python3
"""Conservative work-level inter-tradition edges and attribution profiles.

This is a bibliographic graph, NOT passage alignment. Keep scope explicit and
never conflate commentaries, adaptations, or alternate translations.
"""
import argparse
from collections import defaultdict, Counter
import hashlib
import json
from pathlib import Path
from alcorpus_acquisition import jsonl, EXCLUDED_FORMATS

# Reviewed mappings of specific ALCorpus witnesses to existing canonical work
# identifiers. The source may represent only a subset of the target work.
CROSSWALK={
 'alcorpus-aris-anpost':('translation-of',('aristotle/apo','aristotle/aristotelis-analytica-posteriora'),'whole work; edition scope verify'),
 'alcorpus-aris-anim2':('translation-of',('aristotle/pa','aristotle/aristotelis-de-partibus-animalium'),'ALCorpus Book of Animals II; Parts of Animals'),
 'alcorpus-aris-anim3':('translation-of',('aristotle/ga','aristotle/aristotelis-de-generatione-animalium'),'ALCorpus Book of Animals III; Generation of Animals'),
 'alcorpus-aris-meteora':('translation-of',('aristotle/mete','aristotle/aristotelis-meteorologica'),'books 1–3 only'),
 'alcorpus-aris-caelo':('translation-of',('aristotle/cael','aristotle/aristotelis-de-caelo'),'check edition scope'),
 'alcorpus-aris-metalpha':('translation-fragment-of',('aristotle/meta','aristotle/aristotelis-metaphysica'),'fragment only'),
 'alcorpus-aver-mcint':('commentary-on',('aristotle/int','aristotle/aristotelis-peri-hermeneias'),'Averroes middle commentary, not base translation'),
 'alcorpus-aver-mcanprio':('commentary-on',('aristotle/apr','aristotle/aristotelis-analytica-priora'),'Averroes middle commentary'),
 'alcorpus-aver-mcanpost':('commentary-on',('aristotle/apo','aristotle/aristotelis-analytica-posteriora'),'Averroes middle commentary'),
 'alcorpus-aver-mcpoet':('commentary-on',('aristotle/poet','aristotle/aristotle-poetics'),'Averroes middle commentary'),
 'alcorpus-aver-mcgen':('commentary-on',('aristotle/gc','aristotle/aristotelis-de-generatione-et-corruptione'),'Averroes middle commentary'),
 'alcorpus-aver-lcan':('commentary-on',('aristotle/da','aristotle/aristotle-de-anima'),'Averroes long commentary'),
 'alcorpus-ps-aris-caus':('adapted-from',('proclus/elementatio-theologica-proclus',),'Liber de causis adapts selections of Proclus; not a direct translation')}


def graph(registry,variants):
    by_work=defaultdict(list)
    for v in variants:
        if v.get('language') not in ('grc','ar','la','he') or not v.get('sha256') or not v.get('path') or (v.get('format') or '').lower() in EXCLUDED_FORMATS:continue
        by_work[v['author']+'/'+v['work']].append(v)
    edges=[]
    for w in registry['works']:
        spec=CROSSWALK.get(w['id'].rsplit('.',1)[0])
        if not spec:continue
        relation,targets,scope=spec
        for key in targets:
            for v in by_work[key]:
                if v['language']==w['language']:continue
                if not v.get('licence'):continue
                edges.append({'source':w['id'],'source_sha256':w['sha256'],'source_language':w['language'],'target':v['id'],'target_language':v['language'],'target_sha256':v['sha256'],'target_path':v['path'],'target_licence':v['licence'],'target_tier':v.get('tier'),'relation':relation,'scope':scope,'status':'work-level-review; no passage link'})
    return sorted(edges,key=lambda r:(r['source'],r['target'],r['relation']))


def translator_profiles(catalogue):
    grouped=defaultdict(list)
    for r in catalogue['records']:
        grouped[r['translator']].append({'id':r['id'],'author':r['author'],'title':r['title'],'subjects':r['subjects'],'latin_edition_ids':[x['edition_id'] for x in r['languages']['la']['texts'] if x['edition_id']]})
    return [{'attribution_as_printed':k,'record_count':len(v),'subjects':dict(Counter(s for r in v for s in r['subjects'])),'records':v,'status':'source attribution; not resolved person identity or translator stylometry'} for k,v in sorted(grouped.items())]


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('catalogue',type=Path);p.add_argument('registry',type=Path);p.add_argument('variants',type=Path);p.add_argument('--revision',required=True);a=p.parse_args()
    c=json.loads(a.catalogue.read_bytes());reg=json.loads(a.registry.read_bytes()); edges=graph(reg,jsonl(a.variants));profiles=translator_profiles(c)
    print(json.dumps({'schema':1,'licence':c['licence'],'tier':'B','credit':c['credit'],'hf_revision':a.revision,'pinned_tei_revision':reg['revision'],'catalogue_sha256':hashlib.sha256(a.catalogue.read_bytes()).hexdigest(),'variants_sha256':hashlib.sha256(a.variants.read_bytes()).hexdigest(),'summary':{'edges':len(edges),'greek_edges':sum(x['target_language']=='grc' for x in edges),'source_editions':len({x['source'] for x in edges}),'attribution_profiles':len(profiles)},'edges':edges,'translator_profiles':profiles},ensure_ascii=False,indent=2,sort_keys=True))

if __name__=='__main__':main()
