"""Full pinned ALCorpus discovery and local importer marker manifest.

Only explicit edition-specific bibliography citations and reviewed marker
schemes. Alternate translations have separate IDs, no inferred relation.
The local manifest contains only coordinates and source hashes, not text.
"""
import argparse
from collections import Counter, defaultdict
from dataclasses import dataclass
import hashlib
import json
from pathlib import Path
import re
from alcorpus_cited_ranges import (SCHEMES, Scheme, XML_ID, NS, body, events,
    bibliography, normalized, source_marker_nodes, target_marker_nodes, resolve, verified)


@dataclass(frozen=True)
class Pair:
    source: str
    target: str
    scheme: Scheme


PAIRS = tuple(Pair(s.work+'.'+s.citing,s.work+('.la' if s.citing=='ar' else '.ar'),s) for s in SCHEMES) + (
    Pair('alcorpus-albu-intro-her.la','alcorpus-albu-intro.ar',Scheme('alcorpus-albu-intro','la','Burnett','section','milestone-section')),
    Pair('alcorpus-albu-intro-js.la','alcorpus-albu-intro.ar',Scheme('alcorpus-albu-intro','la','Burnett','section','milestone-section')),
    Pair('alcorpus-avic-an.la','alcorpus-avic-an.ar',Scheme('alcorpus-avic-an','la','ar','page','page')),
    Pair('alcorpus-fara-scien-gc.la','alcorpus-fara-scien.ar',Scheme('alcorpus-fara-scien','la','ar','unnumbered','page-line')),
)
ROMAN = {s:i for i,s in enumerate(('I','II','III','IV','V','VI','VII','VIII'),1)}


def section_key(s):
    m=re.fullmatch(r'([IVX]+)\.([1-9][0-9]*)\.([1-9][0-9]*)([a-z]?)',s or '')
    return (ROMAN[m[1]],int(m[2]),int(m[3]),m[4]) if m and m[1] in ROMAN else None


def resolve_sections(citing,target):
    """Use physical edition order and unique, ordered hierarchical addresses.

    No requirement that labels be numerically consecutive: a book may omit
    a section or subdivide it into a/b/c. Never bridge an unresolved citation
    or a duplicated/irregular interior target marker.
    """
    cc,tc=Counter(citing),Counter(target)
    index={x:i for i,x in enumerate(target,1) if tc[x]==1 and section_key(x) is not None}
    mapped=[index.get(x) if cc[x]==1 else None for x in citing]
    bad=set();hi=0
    for i,x in enumerate(mapped):
        if x is None:continue
        if hi>=x:bad.add(i)
        hi=max(hi,x)
    lo=len(target)+1
    for i in range(len(mapped)-1,-1,-1):
        x=mapped[i]
        if x is None:continue
        if lo<=x:bad.add(i)
        lo=min(lo,x)
    links=[];rejected=[]
    for i,(a,b) in enumerate(zip(mapped,mapped[1:])):
        reason=None
        if a is None or b is None:reason='unresolved-or-duplicate-boundary'
        elif i in bad or i+1 in bad:reason='nonmonotone-boundary'
        else:
            segment=target[a-1:b];keys=[section_key(x) for x in segment]
            if any(k is None or tc[x]!=1 for k,x in zip(keys,segment)) or any(x>=y for x,y in zip(keys,keys[1:])):
                reason='ambiguous-or-nonmonotone-target-range'
        if reason:rejected.append({'citingStartOrdinal':i+1,'labels':citing[i:i+2],'reason':reason})
        else:links.append({'citingStartOrdinal':i+1,'citingEndExclusiveOrdinal':i+2,
            'targetStartOrdinal':a,'targetEndExclusiveOrdinal':b,'labels':citing[i:i+2]})
    return links,rejected


def target_nodes(root,kind):
    if kind!='milestone-section':return target_marker_nodes(root,kind)
    return [(x,x.get('n')) for x in events(body(root)) if x.tag==NS+'milestone' and x.get('unit')=='section'
            and not x.get('edRef') and not x.get('ed')]


def marker_paths(root,nodes):
    """Exact element-child paths relative to outer text; independent of whitespace."""
    text=root.find(NS+'text');wanted={node:i for i,(node,_) in enumerate(nodes)};out=[None]*len(nodes)
    def walk(x,path):
        if x in wanted:
            i=wanted[x];out[i]={'path':path,'tag':x.tag.rsplit('}',1)[-1],'n':x.get('n'),
                'unit':x.get('unit'),'edRef':x.get('edRef'),'label':nodes[i][1]}
        for j,c in enumerate(x):walk(c,path+[j])
    walk(text,[])
    if None in out:raise ValueError('Marker missing in outer text')
    return out


def canonical(x):return json.dumps(x,ensure_ascii=False,sort_keys=True,separators=(',',':')).encode()


def prepare(source,registry):
    if registry['licence']!='CC-BY-SA-4.0' or registry['tier']!='B':raise ValueError('Unexpected rights')
    records={w['id']:w for w in registry['works']};roots={};primary=defaultdict(list)
    if len(records)!=len(registry['works']):raise ValueError('Duplicate witness')
    for id,w in records.items():
        if w['licence']!=registry['licence'] or w['language'] not in ('ar','la'):raise ValueError('Unexpected edition rights/language')
        root=verified((source/(id+'.xml')).read_bytes(),w['bytes'],w['sha256']);roots[id]=root
        bib=[b for b in root.iter(NS+'bibl') if b.get('type')!='secondary' and not b.get(XML_ID)]
        if len(bib)==1 and normalized(bib[0]):primary[normalized(bib[0]),w['language']].append(id)
    discoveries=[];unresolved=Counter()
    for id,root in roots.items():
        other='la' if records[id]['language']=='ar' else 'ar';refs=Counter(x.get('edRef') for x in events(body(root)) if x.get('edRef'))
        for ref,n in sorted(refs.items()):
            cites=[x for x in root.iter(NS+'bibl') if x.get(XML_ID)==ref.lstrip('#') and x.get('type')=='secondary']
            targets=primary.get((normalized(cites[0]),other),[]) if len(cites)==1 and ref.startswith('#') else []
            if targets:discoveries.append({'source':id,'targets':targets,'edRef':ref,'markers':n})
            else:unresolved['references']+=1;unresolved['markers']+=n
    pairs=[];audit=[];controls=Counter()
    for p in PAIRS:
        a,b=roots[p.source],roots[p.target];s=p.scheme
        ref=bibliography(a,b,s)
        # Do not silently accept a newly ambiguous exact discovery. The two
        # old edition-specific bibliography variants stay explicitly reviewed.
        if not s.bibliography_parts and not any(x['source']==p.source and x['edRef']=='#'+s.ref and x['targets']==[p.target] for x in discoveries):
            raise ValueError('Not a unique opposite-language edition citation')
        counts=Counter()
        for id,t in roots.items():
            if records[id]['language']!=records[p.target]['language']:continue
            try:bibliography(a,t,s);ok=True
            except ValueError:ok=False
            counts['positive' if ok and id==p.target else 'wrong' if ok else 'missed' if id==p.target else 'rejectedWrong']+=1
        if counts['wrong'] or counts['missed']:raise ValueError('Edition gate failed')
        controls.update(counts)
        an=source_marker_nodes(a,s);bn=target_nodes(b,s.target_kind)
        c=[x for _,x in an];t=[x for _,x in bn]
        links,withheld=resolve_sections(c,t) if s.target_kind=='milestone-section' else resolve(c,t,s.target_kind)
        pair={'source':p.source,'target':p.target,'edRef':ref['edRef'],'sourceUnit':s.unit,'targetKind':s.target_kind,
            'sourceMarkers':marker_paths(a,an),'targetMarkers':marker_paths(b,bn),'ranges':links}
        pairs.append(pair);audit.append({'source':p.source,'target':p.target,'edRef':ref['edRef'],'sourceUnit':s.unit,'targetKind':s.target_kind,
            'sourceBoundaryCount':len(c),'targetBoundaryCount':len(t),'closedRanges':len(links),
            'withheldIntervals':len(withheld),'withheldReasons':dict(Counter(x['reason'] for x in withheld)),
            'bibliography':ref,'editionGate':dict(counts)})
    used={x[k] for x in pairs for k in ('source','target')}
    manifest={'schema':'alcorpus-cited-reader-input-v1','revision':registry['revision'],'licence':registry['licence'],'tier':registry['tier'],
              'witnesses':{id:{k:records[id][k] for k in ('id','path','sha256','bytes','language')} for id in sorted(used)},'pairs':pairs}
    evidence={'schema':'alcorpus-citation-corpus-audit-v1','revision':registry['revision'],'licence':registry['licence'],'tier':registry['tier'],
        'verifiedWitnesses':len(records),'verifiedBytes':sum(w['bytes'] for w in records.values()),'languageCounts':dict(Counter(w['language'] for w in records.values())),
        'sourceRegistrySha256':hashlib.sha256(canonical(registry)).hexdigest(),'inputManifestSha256':hashlib.sha256(canonical(manifest)).hexdigest(),
        'exactDiscoveries':discoveries,'unresolvedReferenceCounts':dict(unresolved),'editionControls':dict(controls),'schemes':audit,
        'closedRanges':sum(x['closedRanges'] for x in audit),'withheldIntervals':sum(x['withheldIntervals'] for x in audit),
        'scope':'Explicit cited ranges and exact edition-gate controls, not word alignment or natural omission gold.'}
    return manifest,evidence


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('source',type=Path);p.add_argument('manifest',type=Path);a=p.parse_args()
    reg=json.loads(Path(__file__).with_name('alcorpus_works.json').read_text());m,e=prepare(a.source,reg)
    a.manifest.write_bytes(canonical(m));print(json.dumps(e,ensure_ascii=False,indent=1,sort_keys=True))
