#!/usr/bin/env python3
"""Independent *edition agreement* pilot, not translation gold or OCR CER.

Compare four chapter bodies of Deane's 1903 Proslogium in VN with the
independently scan-adjudicated Catecharium witness of the same printed edition.
Only summary measurements and hashes are retained, never comparator text.
"""
import argparse
import hashlib
from html import unescape
import json
from pathlib import Path
import re
import unicodedata
import xml.etree.ElementTree as ET

from vetera_catalogue import NS, ID
CHAPTERS=(0,2,15,26)
REFERENCE='https://lectiostudies.com/archive/works/proslogion-proemium-pl-st-anselm-of-canterbury/'


def tokens(s):
    s=unicodedata.normalize('NFKC',s).casefold()
    return re.findall(r'[^\W_]+',s,re.UNICODE)


def edit(a,b):
    prev=list(range(len(b)+1))
    for i,x in enumerate(a,1):
        cur=[i]
        for j,y in enumerate(b,1):cur.append(min(cur[-1]+1,prev[j]+1,prev[j-1]+(x!=y)))
        prev=cur
    return prev[-1]


def reading(el):
    if el.tag==NS+'note':return ''
    return (el.text or '')+''.join(reading(c)+(c.tail or '') for c in el)


def sha(raw):return hashlib.sha256(raw).hexdigest()


def evaluate(raw,cache):
    root=ET.fromstring(raw);body=root.find(NS+'text/'+NS+'body');rows=[]
    for n in CHAPTERS:
        d=next(x for x in body.iter(NS+'div') if x.get('n')==str(n) and any(c.get('type')=='translation' for c in x))
        tr=next(c for c in d if c.get('type')=='translation');a=tokens(' '.join(reading(p) for p in tr.iter(NS+'p')))
        ref=(cache/f'vn-deane-{n}.html').read_bytes();html=ref.decode();parts=re.findall(r'<div class="haydock-prose lectio-reading-prose min-w-0">(.*?)</div>',html,re.S)
        if not parts:raise ValueError('independent reader body not found')
        b=tokens(' '.join(unescape(re.sub(r'<[^>]+>',' ',p)) for p in parts))
        if not a or not b:raise ValueError('empty sample')
        distance=edit(a,b);rows.append(dict(chapter=n,section=d.get(ID),reference=REFERENCE+str(n),reference_sha256=sha(ref),vn_words=len(a),reference_words=len(b),token_edit_distance=distance))
    return dict(vn_sha256=sha(raw),comparator='Catecharium, independently scan-adjudicated Deane 1903 edition, Toronto scan plus consensus from four copies',
                metric='case-folded NFKC word tokens; punctuation ignored; edit distance / reference token count; not ground-truth CER/WER or translation accuracy',samples=rows,
                total_reference_words=sum(r['reference_words'] for r in rows),total_edits=sum(r['token_edit_distance'] for r in rows))

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('--tei',type=Path,required=True);p.add_argument('--cache',type=Path,required=True);p.add_argument('--output',type=Path,required=True);args=p.parse_args();result=evaluate(args.tei.read_bytes(),args.cache);args.output.write_text(json.dumps(result,indent=2)+'\n');print(result)
