"""Conservative continuous reading comparison for Textor/MGH derivatives.

Exact unique five-token anchors partition the ordered streams. Within each
bounded gap use exact token alignment and count pure split/join variation
separately. A missing page marker is not a missing reading if the adjacent
page group independently agrees. Never infer textual accuracy from agreement.
"""
from bisect import bisect_left
from collections import Counter
from copy import deepcopy
from difflib import SequenceMatcher
from hashlib import sha256
import xml.etree.ElementTree as ET
from compare_textor_mgh import pages, NS

def component(raw, names):
    """Select exact, unique source work divisions; no inferred boundaries."""
    root=ET.fromstring(raw)
    all_works=[d for d in root.iter(NS+'div') if d.get('type')=='work']
    picked=[]
    for name in names:
        matches=[d for d in all_works if d.get('n')==name]
        if len(matches)!=1: raise ValueError('Ambiguous reference work '+name)
        picked.append(matches[0])
    if not picked or [all_works.index(d) for d in picked]!=sorted(all_works.index(d) for d in picked):
        raise ValueError('Bad work order')
    result=ET.Element(NS+'TEI')
    body=ET.SubElement(ET.SubElement(result,NS+'text'),NS+'body')
    body.extend(deepcopy(d) for d in picked)
    return ET.tostring(result,encoding='utf-8')

def unique_windows(tokens,n=5):
    seen={}
    for i in range(len(tokens)-n+1):
        k=tuple(tokens[i:i+n])
        seen[k]=i if k not in seen else -1
    return {k:i for k,i in seen.items() if i>=0}

def anchor_chain(a,b,n=5):
    right=unique_windows(b,n)
    pairs=sorted((i,right[k]) for k,i in unique_windows(a,n).items() if k in right)
    tails=[]; indices=[]; prev=[]
    for i,(_,j) in enumerate(pairs):
        pos=bisect_left(tails,j)
        prev.append(indices[pos-1] if pos else -1)
        if pos==len(tails):tails.append(j);indices.append(i)
        else:tails[pos]=j;indices[pos]=i
    chain=[]; i=indices[-1] if indices else -1
    while i>=0:chain.append(pairs[i]);i=prev[i]
    out=[]
    for i,j in reversed(chain):
        if not out or (i>=out[-1][0]+n and j>=out[-1][1]+n):out.append((i,j))
    return out

def align(a,b):
    counts=Counter(ref_tokens=len(a),textor_tokens=len(b));maxgap=0
    anchors=anchor_chain(a,b); x=y=0
    for i,j in anchors+[(len(a),len(b))]:
        u,v=a[x:i],b[y:j]
        maxgap=max(maxgap,len(u),len(v))
        if max(len(u),len(v))>5000:
            raise ValueError('Unanchored gap >5000 tokens; review manually')
        for op,m,n,p,q in SequenceMatcher(None,u,v,autojunk=False).get_opcodes():
            if op=='equal':counts['equal_tokens']+=n-m
            elif ''.join(u[m:n])==''.join(v[p:q]):
                counts['boundary_equiv_ref']+=n-m;counts['boundary_equiv_textor']+=q-p
            else:
                counts['changed_ref']+=n-m;counts['changed_textor']+=q-p
        if i<len(a):
            if a[i:i+5]!=b[j:j+5]:raise AssertionError('Bad anchor')
            counts['equal_tokens']+=5
        x,y=i+5,j+5
    assert counts['equal_tokens']+counts['boundary_equiv_ref']+counts['changed_ref']==len(a)
    assert counts['equal_tokens']+counts['boundary_equiv_textor']+counts['changed_textor']==len(b)
    return dict(counts,anchors=len(anchors),max_gap=maxgap)

def compare_continuous(reference,textor,scope=None):
    scoped=component(reference,scope) if scope else reference
    a,am,at=pages(scoped);b,bm,bt=pages(textor)
    common=[p for p in a if p and p in b]
    if common!=[p for p in b if p and p in a] or any(am[p]!=1 or bm[p]!=1 for p in common):
        raise ValueError('Non-monotone or ambiguous common page markers')
    # Bind any missing page markers to adjacent common anchors, verifying local
    # coverage rather than letting an entire omitted page vanish in a volume average.
    def groups(seq):
        out={'':[]}; current=''
        for p,t in seq.items():
            if p in common:current=p;out[p]=[]
            out[current].append((p,t))
        return out
    ga,gb=groups(a),groups(b);miss=[]
    for p in ga:
        aa,bb=ga[p],gb[p]
        pa=[k for k,_ in aa];pb=[k for k,_ in bb]
        if pa==pb:continue
        u=[t for _,ts in aa for t in ts];v=[t for _,ts in bb for t in ts]
        z=align(u,v)
        miss.append(dict(anchor=p,reference_pages=pa,textor_pages=pb,**z))
    res=align([t for ts in a.values() for t in ts],[t for ts in b.values() for t in ts])
    return dict(reference_sha256=sha256(reference).hexdigest(),textor_sha256=sha256(textor).hexdigest(),
                scoped_sha256=sha256(scoped).hexdigest(),scope=scope or [],
                reference_pages=len(set(a)-{''}),textor_pages=len(set(b)-{''}),
                common_pages=len(common),missing_marker_groups=miss,
                reference_markup=dict(at),textor_markup=dict(bt),**res)
