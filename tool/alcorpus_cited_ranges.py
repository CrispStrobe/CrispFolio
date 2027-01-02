"""Resolve edition-specific explicit cross references to bounded ranges.

Only reviewed schemes with a pin-verified TEI pair are eligible. No matching
by bare number across works, no interpolation across an unresolved boundary,
no assertion of equivalent words, no reader publication.
"""
import argparse
from collections import Counter
from dataclasses import dataclass
import json
from pathlib import Path
import re
from prepare_excerpt_comparability import NS, verified

XML_ID = '{http://www.w3.org/XML/1998/namespace}id'


@dataclass(frozen=True)
class Scheme:
    work: str
    citing: str
    ref: str
    unit: str
    target_kind: str
    # Non-identical bibliography variants require specific reviewed anchors
    # in BOTH citations, not a fuzzy match or an arbitrary same-work guess.
    bibliography_parts: tuple[str, ...] = ()


SCAN_WORKS = tuple('alcorpus-'+w for w in (
    'alcab-intro','alex-sens','alhaz-conf','averiunior-int','aver-mcint','fara-int',
    'ibntum-unione','jazzar-obl','juzjani-prol','kindi-grad','kindi-som','nico-plan',
    'ps-aris-caus','ps-fara-flos','thab-almag','theod-habit','zahel-elect'))

SCHEMES = (
    Scheme('alcorpus-alex-sens','ar','Théry','section','page-line'),
    Scheme('alcorpus-fara-int','la','ara','paragraph','paragraph'),
    Scheme('alcorpus-juzjani-prol','la','Madkour','section','page-line',
           ('al-Šifāʾ: al-Manṭiq: 1 – al-Madḫal','Ibrahim Madkour','(Cairo, 1952), pp. 1–4')),
    Scheme('alcorpus-aver-mcint','la','ar','page','page'),
    Scheme('alcorpus-jazzar-obl','ar','la','paragraph','milestone-paragraph',
           ('Gerrit Bos','Liber de oblivione','226–232')),
)


def normalized(node):
    return ' '.join(''.join(node.itertext()).split())


def bibliography(src, tgt, scheme):
    citations=[b for b in src.iter(NS+'bibl') if b.get(XML_ID)==scheme.ref and b.get('type')=='secondary']
    primary=[b for b in tgt.iter(NS+'bibl') if b.get('type')!='secondary' and not b.get(XML_ID)]
    if len(citations)!=1 or len(primary)!=1:
        raise ValueError('Missing or ambiguous edition bibliography')
    a,b=map(normalized,(citations[0],primary[0]))
    if not a or not b or (a!=b and (not scheme.bibliography_parts or
        not all(s in a and s in b for s in scheme.bibliography_parts))):
        raise ValueError('Cited edition differs from target primary edition')
    return {'edRef':'#'+scheme.ref,'citingBibliography':a,'targetBibliography':b}


def body(root):
    b=root.find(NS+'text/'+NS+'body')
    if b is None: raise ValueError('Missing TEI body')
    return b


# Restrict marker search to the principal reading structure. Never recover a
# citation from apparatus, marginal annotations, or alternate readings.
BLOCKED={'note','bibl','app','rdg','lem','choice','add','del','fw','gap'}


def events(node):
    if node.tag.rsplit('}',1)[-1] in BLOCKED:return
    yield node
    for child in node:
        yield from events(child)


def source_marker_nodes(root, scheme):
    tag='pb' if scheme.unit=='page' else 'milestone'
    out=[]
    for x in events(body(root)):
        if x.get('edRef')!='#'+scheme.ref:continue
        if x.tag!=NS+tag or (tag=='milestone' and x.get('unit')!=scheme.unit) or not x.get('n'):
            raise ValueError('Unreviewed marker for cited edition')
        out.append((x,x.get('n')))
    return out


def source_markers(root,scheme):
    return [label for _,label in source_marker_nodes(root,scheme)]


def target_marker_nodes(root,kind):
    page=None;out=[]
    for x in events(body(root)):
        # Only the target's primary edition markers, not its references to
        # some other edition or manuscript.
        if x.get('edRef') or x.get('ed'):continue
        tag=x.tag.rsplit('}',1)[-1]; n=x.get('n')
        if kind in ('page','page-line') and tag=='pb':
            if not n:raise ValueError('Unnumbered primary page')
            page=n;out.append((x,n))
        elif kind=='page-line' and tag=='lb':
            if page is None or n is None:raise ValueError('Unlocated primary line')
            out.append((x,f'{page}, {n}'))
        elif kind=='paragraph' and tag=='p':
            # Keep even unnumbered paragraphs in the physical sequence.
            out.append((x,n or None))
        elif kind=='milestone-paragraph' and tag=='milestone' and x.get('unit')=='paragraph':
            if not n:raise ValueError('Unnumbered target milestone')
            out.append((x,n))
    return out


def target_markers(root,kind):
    return [label for _,label in target_marker_nodes(root,kind)]


def resolve(citing, target, kind):
    """One-based boundary ordinals, half-open, in each pinned marker stream.

    Never bridge a missing or ambiguous *citing* marker. For paragraph
    ranges, require the target's entire physical sequence (including closing
    boundary) to be consecutively and uniquely numbered. Non-monotone
    citation edges are withheld locally, not repaired by sorting.
    """
    if kind not in ('paragraph','milestone-paragraph','page','page-line'):
        raise ValueError('Unreviewed marker kind')
    cc,tc=Counter(citing),Counter(target)
    index={x:i for i,x in enumerate(target,1) if x and tc[x]==1}
    mapped=[index.get(x) if cc[x]==1 else None for x in citing]
    # Global uniqueness and order relative to all resolved markers. A
    # displaced/backtracking reference must not authorize overlapping links.
    bad=set(); high=0
    for i,x in enumerate(mapped):
        if x is None:continue
        if high>=x:bad.add(i)
        high=max(high,x)
    low=len(target)+1
    for i in range(len(mapped)-1,-1,-1):
        x=mapped[i]
        if x is None:continue
        if low<=x:bad.add(i)
        low=min(low,x)
    accepted=[]; rejected=[]
    for i,(lo,hi) in enumerate(zip(mapped,mapped[1:])):
        reason=None
        if lo is None or hi is None:reason='unresolved-or-duplicate-boundary'
        elif i in bad or i+1 in bad:reason='nonmonotone-boundary'
        elif kind in ('paragraph','milestone-paragraph','page'):
            segment=target[lo-1:hi]
            if (not all(x and re.fullmatch(r'[0-9]+',x) and tc[x]==1 for x in segment)
                or [int(x) for x in segment]!=list(range(int(segment[0]),int(segment[0])+len(segment)))):
                reason='ambiguous-or-nonconsecutive-target-range'
        elif kind=='page-line':
            segment=target[lo-1:hi]
            if any(not x or tc[x]!=1 or not re.fullmatch(r'[0-9]+(?:, [0-9]+)?',x) for x in segment):
                reason='ambiguous-target-range'
            else:
                keys=[(int(x.split(',')[0]),int(x.split(',')[1]) if ',' in x else -1) for x in segment]
                if any(a>=b for a,b in zip(keys,keys[1:])):reason='nonmonotone-target-range'
        else:raise ValueError('Unreviewed marker kind')
        if reason:rejected.append({'citingStartOrdinal':i+1,'labels':citing[i:i+2],'reason':reason})
        else:accepted.append({'citingStartOrdinal':i+1,'citingEndExclusiveOrdinal':i+2,
            'targetStartOrdinal':lo,'targetEndExclusiveOrdinal':hi,'labels':citing[i:i+2]})
    return accepted,rejected


def load_witness(source,registry,records,work,lang):
    w=records[work+'.'+lang]
    if w['licence']!=registry['licence'] or w['language']!=lang:raise ValueError('Incorrect witness')
    return verified((source/(w['id']+'.xml')).read_bytes(),w['bytes'],w['sha256']),{k:w[k] for k in ('id','bytes','sha256','path','credit')}


def audit_discovery(source,registry):
    """Audit all local panel witnesses and real cross-work negative controls.

    Discovery reports only exact bibliography equality and leaves scope to
    review. No source text is returned. The manually reviewed variants are
    checked by their separately pinned scheme.
    """
    records={w['id']:w for w in registry['works']}; roots={}; meta={}
    for work in SCAN_WORKS:
        for lang in ('ar','la'):
            roots[work,lang],meta[work+'.'+lang]=load_witness(source,registry,records,work,lang)
    exact=[]; unresolved=[]
    for (work,lang),root in roots.items():
        other='la' if lang=='ar' else 'ar'
        counts=Counter(x.get('edRef') for x in events(body(root)) if x.get('edRef'))
        for ref,n in sorted(counts.items()):
            cites=[b for b in root.iter(NS+'bibl') if b.get(XML_ID)==ref.lstrip('#') and b.get('type')=='secondary']
            prim=[b for b in roots[work,other].iter(NS+'bibl') if b.get('type')!='secondary' and not b.get(XML_ID)]
            match=(ref.startswith('#') and len(cites)==len(prim)==1 and bool(normalized(cites[0]))
                   and normalized(cites[0])==normalized(prim[0]))
            row={'work':work,'citingLanguage':lang,'edRef':ref,'markers':n}
            (exact if match else unresolved).append(row)
    controls=[]
    for s in SCHEMES:
        tgt='la' if s.citing=='ar' else 'ar'; src=roots[s.work,s.citing]
        for w in SCAN_WORKS:
            try:bibliography(src,roots[w,tgt],s); accepted=True
            except ValueError:accepted=False
            controls.append({'scheme':s.work,'targetWork':w,'expected':w==s.work,'accepted':accepted})
    return {'witnesses':meta,'exactBibliographyDiscoveries':exact,'unresolvedOrVariantReferences':unresolved,
        'crossWorkControls':controls,'summary':{'witnesses':len(meta),'matched':sum(x['accepted'] and x['expected'] for x in controls),
        'missed':sum(not x['accepted'] and x['expected'] for x in controls),
        'wrong':sum(x['accepted'] and not x['expected'] for x in controls),
        'rejectedWrong':sum(not x['accepted'] and not x['expected'] for x in controls)}}


def build(source, registry, schemes=SCHEMES):
    if registry['licence']!='CC-BY-SA-4.0' or registry['tier']!='B':raise ValueError('Unreviewed rights')
    records={w['id']:w for w in registry['works']}; result=[]
    for scheme in schemes:
        target_lang='la' if scheme.citing=='ar' else 'ar'
        roots={};meta={}
        for lang in (scheme.citing,target_lang):
            roots[lang],meta[lang]=load_witness(source,registry,records,scheme.work,lang)
        a,b=roots[scheme.citing],roots[target_lang]
        ref=bibliography(a,b,scheme); c=source_markers(a,scheme); t=target_markers(b,scheme.target_kind)
        if len(c)<2 or len(t)<2:raise ValueError('Insufficient boundary evidence')
        links,unknown=resolve(c,t,scheme.target_kind)
        result.append({'work':scheme.work,'citingLanguage':scheme.citing,'targetLanguage':target_lang,
            'sourceMarkerUnit':scheme.unit,'targetMarkerKind':scheme.target_kind,'bibliography':ref,'witnesses':meta,
            'citingMarkers':c,'targetMarkers':t,'ranges':links,'withheldIntervals':unknown})
    return {'schema':'alcorpus-cited-range-v1','revision':registry['revision'],'licence':registry['licence'],
        'tier':registry['tier'],'readerPromotion':False,'scope':'Half-open ordinal ranges in pinned primary/citation marker streams. Unclosed prefix/suffix and finer text correspondence unknown.',
        'works':result}


def lookup(work,language,ordinal):
    if language not in (work['citingLanguage'],work['targetLanguage']) or type(ordinal) is not int or ordinal<1:
        raise ValueError('Expected edition language and positive marker ordinal')
    # Receipts are derived evidence; structural validation does not replace
    # rebuilding them from the pin-verified TEI when trust is uncertain.
    if resolve(work['citingMarkers'],work['targetMarkers'],work['targetMarkerKind'])!=(work['ranges'],work['withheldIntervals']):
        raise ValueError('Inconsistent derived range receipt')
    prefix='citing' if language==work['citingLanguage'] else 'target'
    matches=[r for r in work['ranges'] if r[prefix+'StartOrdinal']<=ordinal<r[prefix+'EndExclusiveOrdinal']]
    if len(matches)>1:raise ValueError('Ambiguous range')
    return matches[0] if matches else None


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__);parser.add_argument('source',type=Path)
    a=parser.parse_args();registry=json.loads(Path(__file__).with_name('alcorpus_works.json').read_text())
    result=build(a.source,registry);result['discoveryAudit']=audit_discovery(a.source,registry)
    print(json.dumps(result,ensure_ascii=False,indent=1,sort_keys=True))
