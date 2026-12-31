"""Audit structurally comparable multilingual witnesses, never semantic links."""
from __future__ import annotations
import argparse, itertools, json, re
from collections import defaultdict
from pathlib import Path
from otzar_acquire import dump, sha


def reference_paths(text, path=()):
    if isinstance(text,str):
        if re.sub(r'<[^>]*>','',text).strip():yield path
    elif isinstance(text,list):
        for i,v in enumerate(text,1):yield from reference_paths(v,path+(i,))
    elif isinstance(text,dict):
        for k,v in text.items():yield from reference_paths(v,path+(k,))
    else:raise ValueError('unsupported text node')


def schema_sig(data):
    def node(n):
        return {k:n[k] for k in ('key','depth','sectionNames','addressTypes') if k in n} | ({'nodes':[node(x) for x in n['nodes']]} if 'nodes' in n else {})
    if data.get('sectionNames'):return {'sectionNames':data['sectionNames'],'addressTypes':data.get('addressTypes')}
    if isinstance(data.get('schema'),dict):return node(data['schema'])
    return None


def audit(registry, payload):
    by_work=defaultdict(list)
    for r in registry['works']:
        if r['provider']=='sefaria':by_work[(r['author'],r['work'])].append(r)
    pairs=[]
    for rr in by_work.values():
        if len({r['language'] for r in rr})<2:continue
        versions=[]
        for r in rr:
            raw=(payload/r['path']).read_bytes()
            if sha(raw)!=r['sha256']:raise ValueError('unverified source')
            d=json.loads(raw);versions.append((r,set(reference_paths(d['text'])),schema_sig(d)))
        for (a,ap,asig),(b,bp,bsig) in itertools.combinations(versions,2):
            if a['language']==b['language']:continue
            common=len(ap&bp);same=asig==bsig and asig is not None
            pairs.append({'title':a['title'],'left':a['id'],'right':b['id'],'left_language':a['language'],'right_language':b['language'],
              'left_segments':len(ap),'right_segments':len(bp),'common_reference_paths':common,'left_only':len(ap-bp),'right_only':len(bp-ap),
              'same_reference_schema':same,'left_coverage':round(common/max(1,len(ap)),6),'right_coverage':round(common/max(1,len(bp)),6),
              'review_status':'unreviewed-structural-candidates' if same else 'schema-review-required'})
    return {'scope':'Unreviewed source reference candidates only; not semantic alignments or proof of translation completeness. No links automatically shipped.','pairs':pairs}

if __name__=='__main__':
    p=argparse.ArgumentParser();p.add_argument('registry',type=Path);p.add_argument('payload',type=Path);p.add_argument('output',type=Path);a=p.parse_args();a.output.write_bytes(dump(audit(json.loads(a.registry.read_text()),a.payload)))
