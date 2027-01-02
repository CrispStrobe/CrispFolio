"""Page-anchored reading comparison of Textor derivatives and openMGH TEI.

Counts measure differences, not accuracy. Excludes apparatus/notes and uses
reading branches. No source text is published by this tool.
"""
import argparse
from collections import Counter, defaultdict
from difflib import SequenceMatcher
from hashlib import sha256
import json
from pathlib import Path
import re
import unicodedata
import xml.etree.ElementTree as ET

NS = '{http://www.tei-c.org/ns/1.0}'
BLOCK = {'ab', 'p', 'l', 'head', 'div', 'lg', 'u', 'item', 'list', 'table', 'row', 'cell'}
OMIT = {'note', 'rdg', 'fw', 'figure', 'standOff', 'teiHeader', 'gap', 'del', 'listBibl'}

def tag(node):
    return node.tag.removeprefix(NS)

def selected(root):
    texts = list(root.iter(NS+'text'))
    if root.tag == NS+'teiCorpus':
        texts = [x for x in texts if x.get('type')=='testo' and
                 x.get('{http://www.w3.org/XML/1998/namespace}lang')=='la']
    return [b for t in texts for b in t.findall(NS+'body')]

def pages(raw):
    root = ET.fromstring(raw)
    bodies = selected(root)
    if not bodies:
        raise ValueError('No original reading body')
    page = ''
    parts = defaultdict(list)
    markers = Counter()
    markup = Counter()
    def add(s):
        if s: parts[page].append(s)
    def walk(el):
        nonlocal page
        t = tag(el)
        if t in OMIT: return
        markup[t] += 1
        if t == 'pb':
            page = re.sub(r'^\((.*?)\)$',r'\1',(el.get('n') or '').strip())
            markers[page] += 1
            return
        if t == 'lb':
            add('' if el.get('break')=='no' else '\n'); return
        if t in {'choice','app'}:
            preferred = ('corr','reg','expan','sic','orig','abbr') if t=='choice' else ('lem',)
            for name in preferred:
                child=el.find(NS+name)
                if child is not None:
                    walk(child); break
            return
        if t in BLOCK: add(' ')
        add(el.text)
        for child in el:
            walk(child); add(child.tail)
        if t in BLOCK: add(' ')
    for body in bodies: walk(body)
    def normalize(s):
        s=unicodedata.normalize('NFC',s)
        # Rejoin only printed line-end hyphenation, not intra-line hyphens.
        s=re.sub(r'(?<=\w)[-‐]\s*\n\s*(?=\w)', '',s)
        return re.findall(r'[^\W\d_]+|\d+',s.casefold(),flags=re.UNICODE)
    return {k:normalize(''.join(v)) for k,v in parts.items() if normalize(''.join(v))},markers,markup

def compare(a,b,examples=False):
    left,lm,lt=pages(a);right,rm,rt=pages(b)
    common=sorted(set(left)&set(right)-{''})
    totals=Counter();changes=[]
    for p in common:
        if lm[p]!=1 or rm[p]!=1: totals['ambiguous_pages']+=1; continue
        x,y=left[p],right[p]
        totals.update(mgh_tokens=len(x),textor_tokens=len(y),compared_pages=1)
        if x==y: totals['identical_pages']+=1;totals['equal_tokens']+=len(x);continue
        for op,i,j,k,l in SequenceMatcher(None,x,y,autojunk=False).get_opcodes():
            if op=='equal':totals['equal_tokens']+=j-i
            else:
                totals['mgh_changed_tokens']+=j-i;totals['textor_changed_tokens']+=l-k
                totals['changed_spans']+=1
                if examples and len(changes)<40:
                    changes.append(dict(page=p,op=op,mgh=' '.join(x[i:j])[:150],textor=' '.join(y[k:l])[:150],
                                        before=' '.join(x[max(0,i-3):i]),after=' '.join(x[j:j+3])))
    return dict(mgh_sha256=sha256(a).hexdigest(),textor_sha256=sha256(b).hexdigest(),
      mgh_page_count=len(set(left)-{''}),textor_page_count=len(set(right)-{''}),
      mgh_only_pages=len(set(left)-set(right)-{''}),textor_only_pages=len(set(right)-set(left)-{''}),
      mgh_total_tokens=sum(map(len,left.values())),textor_total_tokens=sum(map(len,right.values())),
      **dict(totals),mgh_markup=dict(lt),textor_markup=dict(rt),**({'examples':changes} if examples else {}))

if __name__=='__main__':
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('mgh',type=Path);p.add_argument('textor',type=Path);p.add_argument('--examples',action='store_true')
    a=p.parse_args();print(json.dumps(compare(a.mgh.read_bytes(),a.textor.read_bytes(),a.examples),ensure_ascii=False,indent=2))
