"""Pinned, passage-disjoint natural parent challenge; never publish source text."""
import argparse
import hashlib
import json
from pathlib import Path
from urllib.request import urlopen
import xml.etree.ElementTree as ET

from mirror_alcorpus import reading_text
from prepare_e5_parent_natural import EXCLUDED, GREEK, PUNCT, norm, project
from prepare_parallel_robustness import windows, json_bytes
from prepare_parallel_stress import HF, UGARIT

# Frozen before generating qualification embeddings. Corpus-order row subsets;
# the independent Ugarit annotations were already used in other ARI-06 work.
ROSTER = {
    'iliad-later': [61,62,63,64,65,66,67,68,69,70,71,76,78,79,80,81,82,84,85,86,87,88,89],
    'crito-later-a': [150,151,152,154,155,156,157,158,159,164,166,167,168,169,170,172,173,174,175,177,178,182,183],
    'crito-later-b': [200,201,202,203,204,205,206,207,208,209,210,211,214,218,219,221,222,224,225],
    'cyropaedia-later': [233,234,239,262,263,264,265,266,267],
}
# Real scholarly Arabic section boundaries versus original Latin paragraphs.
BITRUJI = {3: (14,20), 5: (23,30), 8: (45,49)}
# A second work, two different original paragraphings in Book VIII of the
# Great Introduction. Earlier cited-range experiments considered this work.
MASHAR = (905,915,1069,1077)
# Further passage-disjoint confirmation; the remaining Greek roster uses
# natural commas as clause boundaries because long sentences are scarce.
CONFIRM_GREEK = {
    'iliad-early': [6,7,8,9,10,12,13,14,15,16,20,21,22,24,25,27],
    'iliad-further': [93,94,96,97,98,99,101,102,103,104,105,107,112,113,114,115,116,117,119,120,121,123],
    'crito-tail': [226,227,228,229,230,231,232],
}
CONFIRM_BITRUJI = {6: (30,37), 10: (56,62)}
CONFIRM_MASHAR = (308,317,409,416)
# Every remaining nonduplicate Ugarit row, grouped in corpus order;
# a harder short-parent check, especially Crito's long multi-clause tail.
RESIDUAL_GREEK = {
    'iliad-residual': [50,51,53,54,58],
    'crito-residual-a': [124,128,130,131,132,133,134,135],
    'crito-residual-b': [136,137,138,140,141,143,147,148],
}
RESIDUAL_BITRUJI = {4: (20,23), 12: (75,83)}
RESIDUAL_MASHAR = (543,555,667,680)


def marker(node):
    return (node.tag.endswith('}milestone') and node.get('unit') in ('section','unnumbered'))


def sections(paragraph):
    """Split at existing editorial section markers, keeping their full texts."""
    all_markers = [m for m in paragraph.iter() if marker(m)]
    if all_markers != [m for m in paragraph if marker(m)]:
        raise ValueError('Nested section marker')
    result, current, text = [], None, paragraph.text or ''
    for node in paragraph:
        if marker(node):
            if current is not None:
                result.append((current, norm(text)))
            current, text = node.get('n'), node.tail or ''
        else:
            text += reading_text(node) + (node.tail or '')
    if current is not None:
        result.append((current, norm(text)))
    if any(not k or not t for k,t in result):
        raise ValueError('Empty formal section')
    return result


def paragraph_record(p):
    marks = [m.get('n') for m in p if marker(m)]
    if not marks or len(marks) != len([m for m in p.iter() if marker(m)]):
        raise ValueError('Unmarked or nested paragraph')
    before = p.text or ''
    for node in p:
        if marker(node):
            break
        before += reading_text(node) + (node.tail or '')
    if before.strip():
        raise ValueError('Text precedes the first section marker')
    return norm(reading_text(p)), marks


def matched(left, right):
    """Exact shared marker sequence; gold is section-overlap proxy only."""
    a, b = ([k for _, marks in side for k in marks] for side in (left,right))
    if a != b or len(a) != len(set(a)) or not a:
        raise ValueError('Different or repeated marker sequence')
    if len(left) == len(right):
        raise ValueError('No natural granularity difference')
    gold = {(i,j) for i,(_,x) in enumerate(left) for j,(_,y) in enumerate(right) if set(x)&set(y)}
    return gold, a


def prepare(source, output, fetch=False, confirmation=False, residual=False):
    if confirmation and residual:raise ValueError("Choose one roster")
    source.mkdir(parents=True, exist_ok=True)
    inputs, strings, panels = {}, {}, {}

    def checked(name, url, size, sha, licence, credit):
        path = source/name
        if not path.exists() and fetch:
            with urlopen(url, timeout=90) as response:
                raw = response.read(size+1)
            if len(raw) != size or hashlib.sha256(raw).hexdigest() != sha:
                raise ValueError('Unverified download '+name)
            path.write_bytes(raw)
        raw = path.read_bytes()
        if len(raw) != size or hashlib.sha256(raw).hexdigest() != sha:
            raise ValueError('Unverified source '+name)
        inputs[name] = dict(url=url,bytes=size,sha256=sha,licence=licence,credit=credit)
        return raw

    def unit(text):
        return [strings.setdefault(w,len(strings)) for w in windows(text)]

    def panel(name,pair,a,b,gold,unknown,evidence,roster):
        panels[name] = dict(pair=pair,sides=[[unit(t) for t in s] for s in (a,b)],
                            sure=sorted(gold),unknown=sorted(unknown),evidence=evidence,roster=roster)

    raw = checked('grc-eng-goldstandards.json',UGARIT+'grc-eng/grc-eng-goldstandards.json',167981,
                  '20f274234b87e05aa04b43f3f7f4a3069e24d792856bfd01f0c5cc5622e2ce45',
                  'CC-BY-SA-4.0 annotations; local-only text','Ugarit Alignment Gold Standards')
    checked('LICENSE-CC-BY-SA.md',UGARIT+'LICENSE-CC-BY-SA.md',20132,
            'f68d5a3f2bcfd9d310380132048d079898d0b67c7e457bfc3ee60397b6a3c8bd','CC-BY-SA-4.0','Ugarit licence')
    rows=json.loads(raw)
    prior=set(EXCLUDED)|{i for ids in GREEK.values() for i in ids}
    roster=RESIDUAL_GREEK if residual else CONFIRM_GREEK if confirmation else ROSTER
    if confirmation or residual:prior|={i for ids in ROSTER.values() for i in ids}
    if residual:prior|={i for ids in CONFIRM_GREEK.values() for i in ids}
    selected=[i for ids in roster.values() for i in ids]
    if len(rows)!=274 or len(selected)!=len(set(selected)) or prior.intersection(selected):
        raise ValueError('Greek roster overlap')
    for lang in ('grc','eng'):
        old={norm(rows[i][lang]) for i in prior}
        if any(norm(rows[i][lang]) in old for i in selected):
            raise ValueError('Exact prior row overlap')
    if residual:
        old_by_lang={lang:{norm(rows[i][lang]) for i in prior} for lang in ('grc','eng')}
        eligible={i for i,row in enumerate(rows) if i not in prior and
                  all(norm(row[lang]) not in old_by_lang[lang] for lang in ('grc','eng'))}
        if set(selected)!=eligible:
            raise ValueError('Residual roster must exhaust unused nonduplicate rows')
    for name,ids in roster.items():
        a,b,gold,unknown,possible=[],[],set(),set(),set()
        for i in ids:
            x,y,s,u,p=project(rows[i],PUNCT|{','} if confirmation or residual else PUNCT)
            for edges,out in ((s,gold),(u,unknown),(p,possible)):
                out.update((len(a)+k,len(b)+l) for k,l in edges)
            a.extend(x);b.extend(y)
        if max(len(a),len(b))<5 or len(gold)<=min(len(a),len(b)):
            raise ValueError('No natural split')
        panel(name,'grc-eng',a,b,gold,unknown,'human-sure word-edge projection',dict(rows=ids,possibleOnly=sorted(possible)))

    registry=json.loads(Path(__file__).with_name('alcorpus_works.json').read_bytes())
    if registry['revision']!='367369bf22532f512d5437ff9c759f08babc27b6':
        raise ValueError('Changed ALCorpus revision')

    def paras(name):
        w=next(w for w in registry['works'] if w['id']=='alcorpus-'+name)
        if w['licence']!='CC-BY-SA-4.0':raise ValueError('Unverified rights')
        raw=checked(name,HF+registry['revision']+'/'+w['path'],w['bytes'],w['sha256'],w['licence'],w['credit'])
        return ET.fromstring(raw).findall('.//{*}body//{*}p')

    a,b=paras('alpet-celorum.ar'),paras('alpet-celorum.la')
    # Only the selected chapters of the first two Arabic paragraphs.
    src=[item for p in a[:3 if confirmation or residual else 2] for item in sections(p)]
    for ch,(start,end) in (RESIDUAL_BITRUJI if residual else CONFIRM_BITRUJI if confirmation else BITRUJI).items():
        left=[(t,[key]) for key,t in src if key.startswith(str(ch)+'.')]
        right=[paragraph_record(p) for p in b[start:end]]
        gold,labels=matched(left,right)
        panel('bitruji-'+str(ch),'ar-la',[t for t,_ in left],[t for t,_ in right],gold,set(),
              'editorial section membership proxy',dict(chapter=ch,markers=labels,latinParagraphs=list(range(start,end))))

    a,b=paras('albu-intro.ar'),paras('albu-intro-js.la')
    i,k,j,l=RESIDUAL_MASHAR if residual else CONFIRM_MASHAR if confirmation else MASHAR
    left,right=[paragraph_record(p) for p in a[i:k]],[paragraph_record(p) for p in b[j:l]]
    gold,labels=matched(left,right)
    panel('mashar-vi' if residual else 'mashar-iv' if confirmation else 'mashar-viii','ar-la',[t for t,_ in left],[t for t,_ in right],gold,set(),
          'editorial section membership proxy',dict(arParagraphs=list(range(i,k)),latinParagraphs=list(range(j,l)),markers=labels))
    output.mkdir(parents=True,exist_ok=True)
    encoded=json_bytes(dict(pairs={'windows':{'rows':[dict(source=w,target=w) for w in strings]}}))
    (output/'encoding.json').write_bytes(encoded)
    manifest=dict(schema='parallel-robustness-v1',encodingSha256=hashlib.sha256(encoded).hexdigest(),
                  inputs=inputs,panels=panels,excludedGreekRows=sorted(prior))
    if confirmation or residual: manifest['greekPunctuation']=sorted(PUNCT|{','})
    (output/'manifest.json').write_bytes(json_bytes(manifest))


if __name__=='__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('sources',type=Path);parser.add_argument('output',type=Path)
    parser.add_argument('--fetch',action='store_true');group=parser.add_mutually_exclusive_group()
    group.add_argument('--confirmation',action='store_true');group.add_argument('--residual',action='store_true')
    args=parser.parse_args()
    prepare(args.sources,args.output,args.fetch,args.confirmation,args.residual)
