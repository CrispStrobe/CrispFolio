"""Pinned Arabic–Latin full-unit lexical and genuine-boundary cohorts.

Fresh reference edges are manually checked by opening/ending propositions and
internal clause comparisons before scores. Only local text caches contain text.
Reference IDs are for evaluation, never input to inference.
"""
import argparse
import json
from pathlib import Path
import xml.etree.ElementTree as ET
from collections import Counter

from benchmark_tatoeba_retrieval import digest, json_bytes
from prepare_alcorpus_paragraph_splits import NS, REVISION, reading
from prepare_boundary_bridge_panels import normalize_arabic
from prepare_paired_historical_panels import PANELS as FIRST, groups, windows, body
from prepare_paired_historical_confirmation import PANELS as SECOND, extract

ROOT=Path(__file__).parent.parent / 'docs' / 'benchmarks'
# Original paragraph indices, not standardized gold ranks. Section labels
# [II]/[III] in Latin are excluded, as are the prologue and colophon.
KINDI={3:(3,),4:(3,),5:(4,),6:(5,),7:(6,7),8:(7,),9:(8,),10:(8,),
       11:(9,),12:(10,),13:(10,11,12),14:(13,14),15:(16,17),16:(18,19),
       17:(19,),18:(19,),19:(19,20),20:(21,),21:(22,),22:(23,24,25,26),
       23:(28,),24:(28,29),25:(30,),26:(31,),27:(32,33),28:(34,)}
KINDI_TOPICS={3:'known faculties and their operations',4:'five senses absent in sleep',
 5:'cessation of sensory use',6:'completed definition of sleep',
 7:'phantasia and material versus dematerialized forms',8:'stronger imagination in sleep',
 9:'absorption in waking thought',10:'exceptional thinkers',11:'thought ending in sleep',
 12:'seal and different materials',13:'subtle material, sensory variation and composing forms',
 14:'definition of dream',15:'prophetic dreams and knowledge of the soul',
 16:'Plato and Aristotle, objects of knowledge',17:'sensing and sensed form',
 18:'individuals and species',19:'soul as locus of objects, natural knowledge',
 20:'varying preparedness for prophetic dreams',21:'symbolic dreams',
 22:'degrees of estimation, contraries and confused dreams',23:'cooling and moistening the brain',
 24:'cause of moistening and sensory quiescence',25:'intense thought',26:'fatigue and final cause',
 27:'rest, digestion, recovery and prolonged wakefulness',28:'benefit of sleep'}
ANIMA_TOPICS=['existence of soul','ancient definitions','soul not body','degrees of action',
 'faculties of the soul','nutrition','sensation and apprehension','touch','taste']
POST_TOPICS=['prior knowledge','scientific knowledge by cause','demonstration and first principles',
 'necessity','universal demonstration','necessary premises','no change of genus',
 'universal conclusions','proper principles','principles and predicates','forms and plurality',
 'syllogistic question','that and why','first figure']


def load(sources,work,lang,registry):
    row=registry[work+'.'+lang];raw=(sources/f'{work}.{lang}.xml').read_bytes()
    if digest(raw)!=row['sha256'] or row['licence']!='CC-BY-SA-4.0':raise ValueError('Unverified edition')
    tree=ET.fromstring(raw)
    if not any(n.get('target')=='https://creativecommons.org/licenses/by-sa/4.0/' for n in tree.iter(NS+'licence')):
        raise ValueError('Edition licence missing')
    return tree,{k:row[k] for k in ('sha256','credit','path','licence')}


def fresh_specs():
    return {
      'kindi-sleep-natural':('alcorpus-kindi-som',sorted(KINDI),sorted({j for js in KINDI.values() for j in js}),
        [(i,j) for i,js in KINDI.items() for j in js], [KINDI_TOPICS[i] for i in sorted(KINDI)],
        'Actual paragraph segmentation. Zero-based TEI paragraph indices; edges checked by translated corresponding clauses, not Cartesian products. Exclude prologue, Latin bracketed section labels and closing material; no absence assertion for excluded text.'),
      'avic-anima-early':('alcorpus-avic-an',list(range(9)),list(range(9)),[(i,i) for i in range(9)],ANIMA_TOPICS,
        'First nine chapter divisions, books I and II; Latin chapter numbering 1–5 then 1–4, Arabic openings independently matched.'),
      'aristotle-posterior-i':('alcorpus-aris-anpost',list(range(1,15)),list(range(14)),[(i+1,i) for i in range(14)],POST_TOPICS,
        'Arabic first paragraph is attribution only; match following 14 actual chapter-sized paragraphs to numbered Latin 1–14 using opening propositions.')}


def nodes(tree,name,lang):
    if name=='avic-anima-early':
        ds=[d for d in tree.iter(NS+'div') if d.get('type')=='chapter']
        if len(ds)!=30:raise ValueError('Unexpected chapter census')
        if lang=='la' and [d.get('n') for d in ds[:9]]!=['1','2','3','4','5','1','2','3','4']:
            raise ValueError('Unexpected Latin number sequence')
        return [body(d) for d in ds]
    ps=list(tree.iter(NS+'p'))
    expected={'kindi-sleep-natural':{'ar':31,'la':36},'aristotle-posterior-i':{'ar':54,'la':53}}
    if len(ps)!=expected[name][lang]:raise ValueError('Unexpected paragraph census')
    if name=='aristotle-posterior-i' and lang=='la' and [p.get('n') for p in ps[:14]]!=[str(i) for i in range(1,15)]:
        raise ValueError('Unexpected Latin paragraph sequence')
    return [reading(p) for p in ps]


def prepare(source,stage):
    reg=json.loads(Path(__file__).with_name('alcorpus_works.json').read_text())
    if reg['revision']!=REVISION:raise ValueError('Registry revision mismatch')
    registry={r['id']:r for r in reg['works']}
    panels={};audits={};strings={}
    if stage=='fresh':
        specs=fresh_specs()
    else:
        specs={name:(work,list(range(len(topics))),list(range(len(topics))),[(i,i) for i in range(len(topics))],topics,note)
               for name,(work,topics,note) in {**FIRST,**SECOND}.items()}
    for name,(work,ai,bi,edges,topics,note) in specs.items():
        sides={}; witnesses={}
        for lang,ids in [('ar',ai),('la',bi)]:
            tree,w=load(source,work,lang,registry);witnesses[lang]=w
            values=nodes(tree,name,lang) if stage=='fresh' else (groups(tree,lang,name) if name in FIRST else extract(tree,lang,name))
            rows=[]
            for i in ids:
                value=values[i];raw=windows(value,lang);norm=[' '.join(normalize_arabic(token) or token for token in x.split()) if lang=='ar' else x for x in raw]
                refs=[f'{a}:{b}' for a,b in edges if (a if lang=='ar' else b)==i]
                if not refs or not value.strip() or any(len(a.split())!=len(b.split()) for a,b in zip(raw,norm)):
                    raise ValueError(f'Empty reference or mismatched normalization {name} {lang} {i}: {refs}, {[len(x.split()) for x in raw]}, {[len(x.split()) for x in norm]}')
                for x in raw+norm:strings.setdefault(x,None)
                rows.append(dict(id=i,refs=refs,text=value,raw=raw,norm=norm))
            sides[lang]=rows
        panels[name]=sides
        audits[name]=dict(work=work,referenceType='Manually checked structural/paragraph overlap proxies; not word-level gold',
            mapping=note,topics=topics,witnesses=witnesses,referenceEdges=edges,sourceIds=ai,targetIds=bi,
            windowCounts={l:[len(x['raw']) for x in sides[l]] for l in sides})
    manifest=json_bytes({'pairs':{'windows':{'rows':[{'source':w,'target':w} for w in strings]}}})
    units=json_bytes(panels)
    return manifest,units,dict(stage=stage,source='Arabic and Latin Corpus v0.4.0',doi='10.5281/zenodo.21065898',
        mirrorRevision=REVISION,licence='CC-BY-SA-4.0',manifestSha256=digest(manifest),unitsSha256=digest(units),
        uniqueWindows=len(strings),panels=audits)


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('stage',choices=['dev','fresh']);p.add_argument('sources',type=Path);p.add_argument('output',type=Path)
    a=p.parse_args();m,u,r=prepare(a.sources,a.stage);a.output.mkdir(exist_ok=True,parents=True)
    (a.output/'encoding.json').write_bytes(m);(a.output/'units.json').write_bytes(u);print(json.dumps(r,indent=2))

if __name__=='__main__':main()
