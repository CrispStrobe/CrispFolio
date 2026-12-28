#!/usr/bin/env python3
"""Compare independently sourced Greek within the declared Dodds 1–65 scope.

No text from the Dodds payload is written, and no accuracy/gold claim is made.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import unicodedata
import xml.etree.ElementTree as ET

from prepare_vn_commentaries import Q

REGISTRY=Path(__file__).with_name('neoplatonic_witnesses.json')


def tokens(text):
    text=unicodedata.normalize('NFD',text.casefold())
    text=''.join(c for c in text if not unicodedata.category(c).startswith('M'))
    return re.findall(r'[α-ω]+',text)


def edits(left,right,prefix=False):
    """Minimum unit-cost token edits; optional free suffix on right only."""
    row=list(range(len(right)+1))
    for i,a in enumerate(left,1):
        next_row=[i]
        for j,b in enumerate(right,1):
            next_row.append(min(row[j]+1,next_row[-1]+1,row[j-1]+(a!=b)))
        row=next_row
    j=min(range(len(row)),key=lambda j:(row[j],abs(j-len(left)))) if prefix else len(right)
    return row[j],j


def verify(wroot,dodds):
    r=json.loads(REGISTRY.read_bytes())
    for raw,expected in [(wroot,r['inputs']['wroot']['sha256']),(dodds,r['rights_hold']['sha256'])]:
        if hashlib.sha256(raw).hexdigest()!=expected:
            raise ValueError('input digest mismatch')
    gr=json.loads(wroot)['passages']['proclus-elements-creuzer-1822']
    root=ET.fromstring(dodds)
    ds={int(d.get('n'))+1:d for d in root.iter(Q('div')) if d.get('type')=='propositio'}
    if list(ds)!=list(range(1,212)):
        raise ValueError('unexpected original proposition structure')
    numbers=[12,56,57]
    results=[]
    for n in numbers:
        c,=[u for u in gr if u['locator']['prop']==n]
        d=ds[n]
        h=d.find(Q('head')).text
        if not h.startswith('Propositio '+{12:'XII',56:'LVI',57:'LVII'}[n]+': '):
            raise ValueError('wrong Dodds reference')
        lemma=tokens(c['lemma']);other_lemma=tokens(h.split(': ',1)[1])
        a=tokens(c['text']);b=tokens(''.join(d.find(Q('div')).itertext()))
        distance,matched=edits(a,b,prefix=n==12)
        results.append(dict(proposition=n,partial=n==12,
            creuzer_lemma_tokens=len(lemma),dodds_lemma_tokens=len(other_lemma),
            lemma_edits=edits(lemma,other_lemma)[0],creuzer_proof_tokens=len(a),
            dodds_proof_tokens=len(b),dodds_compared_prefix_tokens=matched,proof_edits=distance,
            comparison='free trailing suffix on Dodds (Creuzer excerpt)' if n==12 else 'entire published proofs'))
    return dict(sample='Independent Creuzer 1822 vs existing Dodds Greek, declared scope 1–65 only',
                source_sha256={'creuzer_export':r['inputs']['wroot']['sha256'],'dodds_tei':r['rights_hold']['sha256']},
                normalization='Unicode NFD; remove combining marks; casefold; tokens Greek letter runs; punctuation ignored',
                review='Differences can be edition variants, transcription, or punctuation/tokenization; not a measured error rate.',
                lexical_gold=False,propositions=results)


if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('wroot',type=Path);p.add_argument('dodds',type=Path)
    a=p.parse_args()
    print(json.dumps(verify(a.wroot.read_bytes(),a.dodds.read_bytes()),ensure_ascii=False,indent=2))
