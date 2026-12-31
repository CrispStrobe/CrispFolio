"""Fresh natural Arabic–Latin structural references; retain no text in receipts.

Fixed before vector computation. References come from edition markup, not
alignment scores. Numbered paragraphs split only at printed punctuation.
"""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import re
from urllib.request import urlopen
import xml.etree.ElementTree as ET

from mirror_alcorpus import reading_text
from prepare_e5_parent_challenge import norm, paragraph_record, matched
from prepare_parallel_robustness import windows, json_bytes
from prepare_parallel_stress import HF

REV='367369bf22532f512d5437ff9c759f08babc27b6'
# A fixed roster, not selected using E5 or alignment results.
NUMBERED=(
    ('william-interpretation','aver-mcint.ar','aver-mcint.la',13,17,'anonymous, surely William of Luna'),
    ('giles-aphorisms','mesue-aph.ar','mesue-aph-b.la',50,59,'Giles of Santarem'),
)
HERMANN=(
    ('hermann-vi','albu-intro.ar','albu-intro-her.la',603,613,346,351),
    ('hermann-vii','albu-intro.ar','albu-intro-her.la',863,867,475,480),
)
PRIOR=('aver-mcanprio.ar','aver-mcanprio.la',32,37,11,15)


def split_punctuation(text):
    """Preserve existing punctuation, merge very short fragments; no word cuts."""
    text=norm(text)
    pieces=re.split(r'(?<=[.!?؟؛،])\s+',text)
    out=[];pending=''
    for value in pieces:
        pending=(pending+' '+value).strip()
        if len(pending.split())>=5:
            out.append(pending);pending=''
    if pending:
        if out:out[-1]+=' '+pending
        else:out.append(pending)
    if not out or ' '.join(out)!=text:raise ValueError('Non-lossless punctuation split')
    return out


def numbered_records(paragraphs,first,last):
    selected=[(i,p) for i,p in enumerate(paragraphs) if p.get('n') in {str(n) for n in range(first,last+1)}]
    if [p.get('n') for _,p in selected]!=[str(n) for n in range(first,last+1)]:
        raise ValueError('Missing, duplicate or reordered numbered paragraph')
    ids=[i for i,_ in selected]
    if ids!=list(range(ids[0],ids[-1]+1)):raise ValueError('Unnumbered intervening material')
    return [(norm(reading_text(p)),[p.get('n')]) for _,p in selected],ids


def is_marker(node,unit):
    return node.tag.endswith('}milestone') and node.get('unit')==unit


def atoms(paragraphs,unit):
    """Read true editorial spans across p boundaries, discard open endpoints."""
    current=None;text='';out=[]
    for p in paragraphs:
        if [m for m in p.iter() if is_marker(m,unit)]!=[m for m in p if is_marker(m,unit)]:
            raise ValueError('Nested target marker')
        text+=' '+(p.text or '')
        for node in p:
            if is_marker(node,unit):
                if current is not None:out.append((current,norm(text)))
                current=node.get('n');text=node.tail or ''
            else:text+=reading_text(node)+(node.tail or '')
    # The final marker may be open-ended; never use its span.
    if any(not k or not t for k,t in out):raise ValueError('Empty span')
    if len({k for k,t in out})!=len(out):raise ValueError('Repeated marker')
    return out


def marker_paragraph(p,unit):
    marks=[m.get('n') for m in p if is_marker(m,unit)]
    if not marks or len(marks)!=len([m for m in p.iter() if is_marker(m,unit)]):
        raise ValueError('Unsupported paragraph markers')
    before=p.text or ''
    for n in p:
        if is_marker(n,unit):break
        before+=reading_text(n)+(n.tail or '')
    if before.strip():raise ValueError('Open leading span')
    return norm(reading_text(p)),marks


def prepare(source,output,fetch=False):
    registry=json.loads(Path(__file__).with_name('alcorpus_works.json').read_bytes())
    if registry['revision']!=REV:raise ValueError('Changed source revision')
    inputs={};strings={};panels={};source.mkdir(parents=True,exist_ok=True)
    def root(name):
        w=next(w for w in registry['works'] if w['id']=='alcorpus-'+name)
        url=HF+REV+'/'+w['path'];path=source/name
        if not path.exists() and fetch:
            with urlopen(url,timeout=90) as r:raw=r.read(w['bytes']+1)
            if len(raw)!=w['bytes'] or hashlib.sha256(raw).hexdigest()!=w['sha256']:raise ValueError('Bad download')
            path.write_bytes(raw)
        raw=path.read_bytes()
        if w['licence']!='CC-BY-SA-4.0' or len(raw)!=w['bytes'] or hashlib.sha256(raw).hexdigest()!=w['sha256']:
            raise ValueError('Unverified source '+name)
        inputs[name]=dict(url=url,bytes=w['bytes'],sha256=w['sha256'],licence=w['licence'],credit=w['credit'])
        return ET.fromstring(raw)
    def paras(name):return root(name).findall('.//{*}body//{*}p')
    def panel(name,left,right,roster):
        gold,labels=matched(left,right)
        def unit(t):return [strings.setdefault(w,len(strings)) for w in windows(t)]
        panels[name]=dict(pair='ar-la',sides=[[unit(t) for t,_ in s] for s in (left,right)],
            sure=sorted(gold),unknown=[],evidence='editorial marker membership proxy, not bilingual adjudication',
            roster=dict(roster,markers=labels))
        print(name,len(left),len(right),len(gold),len(strings))
    for name,ar,la,first,last,tr in NUMBERED:
        a,ai=numbered_records(paras(ar),first,last);b,bi=numbered_records(paras(la),first,last)
        # One numbered source paragraph can contain multiple natural clauses.
        a=[(t,ks) for p,ks in a for t in split_punctuation(p)]
        # Repeated keys across children are intentional for this projection;
        # verify exact ordered unique label sequence before mapping instead of
        # using matched(), which requires one unique marker occurrence.
        keys=list(dict.fromkeys(k for _,ks in a for k in ks))
        if keys!=[k for _,ks in b for k in ks] or len(a)==len(b):raise ValueError('No valid natural split')
        gold={(i,j) for i,(_,x) in enumerate(a) for j,(_,y) in enumerate(b) if x==y}
        def unit(t):return [strings.setdefault(w,len(strings)) for w in windows(t)]
        panels[name]=dict(pair='ar-la',sides=[[unit(t) for t,_ in side] for side in (a,b)],sure=sorted(gold),
            unknown=[],evidence='numbered editorial paragraph membership; source punctuation clauses',
            roster=dict(translator=tr,ar=ar,la=la,arParagraphs=ai,latinParagraphs=bi,markers=keys))
        print(name,len(a),len(b),len(gold),len(strings))
    for name,ar,la,i,k,j,l in HERMANN:
        a,b=paras(ar),paras(la)
        panel(name,[paragraph_record(p) for p in a[i:k]],[paragraph_record(p) for p in b[j:l]],
            dict(translator='Hermann of Carinthia',ar=ar,la=la,arParagraphs=list(range(i,k)),latinParagraphs=list(range(j,l))))
    ar,la,ai,aj,i,j=PRIOR
    a,b=[root(name).find('.//{*}body').find('{*}div').findall('.//{*}p') for name in (ar,la)]
    rhs=[marker_paragraph(p,'par') for p in b[i:j]]
    # Next Latin paragraph starts at a marker: the previous complete span is
    # closed. Match the precise ordered sequence in the first Arabic book.
    marker_paragraph(b[j],'par')
    keys=[key for _,ks in rhs for key in ks]
    src=atoms(a[ai:aj],'par');start=next(k for k,(key,t) in enumerate(src) if key==keys[0])
    lhs=[(t,[key]) for key,t in src[start:start+len(keys)]]
    panel('william-prior-analytics',lhs,rhs,dict(translator='anonymous, surely William of Luna',
        ar=ar,la=la,book=1,arParagraphsIncludingClosure=list(range(ai,aj)),latinParagraphs=list(range(i,j)),markerUnit='par'))
    output.mkdir(parents=True,exist_ok=True)
    encoded=json_bytes(dict(pairs={'windows':{'rows':[dict(source=w,target=w) for w in strings]}}))
    (output/'encoding.json').write_bytes(encoded)
    (output/'manifest.json').write_bytes(json_bytes(dict(schema='parallel-robustness-v1',
        encodingSha256=hashlib.sha256(encoded).hexdigest(),inputs=inputs,panels=panels)))


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('source',type=Path);p.add_argument('output',type=Path)
    p.add_argument('--fetch',action='store_true');a=p.parse_args();prepare(a.source,a.output,a.fetch)
