#!/usr/bin/env python3
"""Local-only lexical evidence from independently fixed bilingual witnesses.

No translation table or source text is distributed. Distinct tokens and
one-to-one weighted matching prevent repeated/common words from inflating
passage support. Scores are heuristic, not confidence probabilities.
"""
from collections import Counter, defaultdict
import math
import re
import unicodedata

import numpy as np
from scipy.optimize import linear_sum_assignment


def normalize_word(word, lang):
    s=''.join(c for c in unicodedata.normalize('NFKD',word.casefold())
              if unicodedata.category(c).startswith('L'))
    if lang=='ar':
        s=s.replace('ى','ي')
        # Alef variants already share a base letter after NFKD. Strip only
        # common proclitics with a remaining lexical stem of ≥3 letters.
        if s.startswith('و') and len(s)>=5:s=s[1:]
        if s.startswith(('بال','كال','فال','وال')) and len(s)>=6:s=s[3:]
        if s.startswith('ال') and len(s)>=5:s=s[2:]
    elif lang=='la':s=s.replace('j','i').replace('v','u')
    elif lang=='grc':s=s.replace('ς','σ')
    return s if len(s)>=3 else ''


def words(text,lang):
    out=set()
    decomp=''.join(c for c in unicodedata.normalize('NFKD',text) if not unicodedata.category(c).startswith('M'))
    for t in re.findall(r'[^\W\d_]+',decomp, re.UNICODE):
        w=normalize_word(t,lang)
        if w:out.add(w)
    return out


def fit(pairs, source_lang, target_lang, *, annotated=False, minimum=2, min_dice=.08):
    """Learn on fixed training pairs. Optional sure-token annotations restrict links.

    Pair counts are document presence, never raw Cartesian occurrence counts.
    Score combines normalized PMI and Dice, with positive association and
    minimum evidence enforced independently of the evaluation roster.
    """
    ca=Counter();cb=Counter();links=Counter();n=0
    for a,b,annotation in pairs:
        aa,bb=words(a,source_lang),words(b,target_lang)
        if not aa or not bb:continue
        ca.update(aa);cb.update(bb);n+=1
        if annotated:
            sa=a.split();sb=b.split();edges=set();seen=set()
            for token in annotation.split():
                m=re.fullmatch(r'(0|[1-9][0-9]*)-(0|[1-9][0-9]*)([SP])',token)
                if not m:raise ValueError('Malformed word alignment')
                i,j=int(m[1]),int(m[2]);e=(i,j)
                if i>=len(sa) or j>=len(sb) or e in seen:raise ValueError('Invalid word coordinate')
                seen.add(e)
                if m[3]=='S':
                    x,y=normalize_word(sa[i],source_lang),normalize_word(sb[j],target_lang)
                    if x in aa and y in bb:edges.add((x,y))
        else:edges=((x,y) for x in sorted(aa) for y in sorted(bb))
        links.update(edges)
    if n==0:raise ValueError('Empty training corpus')
    table=defaultdict(dict)
    for (a,b),c in links.items():
        dice=2*c/(ca[a]+cb[b])
        if c<minimum or dice<min_dice or ca[a]/n>.35 or cb[b]/n>.35:continue
        pmi=math.log(c*n/(ca[a]*cb[b]))
        if pmi<=0 or c==n:continue
        npmi=pmi/-math.log(c/n)
        score=min(1.,dice*max(0.,npmi))
        if score>0:table[a][b]=score
    return dict(table),dict(rows=n,sourceTypes=len(ca),targetTypes=len(cb),links=sum(len(v) for v in table.values()))


def word_evidence(a,b,table):
    """Maximum weight matching on distinct words, with no arbitrary forced links."""
    a,b=sorted(a),sorted(b)
    if not a or not b:return (0.,0)
    mat=np.array([[table.get(x,{}).get(y,0.) for y in b] for x in a])
    i,j=linear_sum_assignment(mat,maximize=True)
    val=mat[i,j];return float(2*val.sum()/(len(a)+len(b))),int((val>0).sum())


def matrix(source,target,table):
    score=np.zeros((len(source),len(target)));count=np.zeros(score.shape,dtype=int)
    for i,a in enumerate(source):
        for j,b in enumerate(target):score[i,j],count[i,j]=word_evidence(a,b,table)
    return score,count
