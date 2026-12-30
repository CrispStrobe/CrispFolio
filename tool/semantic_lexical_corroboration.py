"""Independent cross-work lexical evidence for conservative passage additions.

Lexical associations are induced solely from manually mapped training units.
They are not a dictionary of reference IDs, and no held-out text is used to
fit them. This is diagnostic code, not an installed alignment model.
"""
from collections import Counter, defaultdict
from dataclasses import dataclass
from itertools import product
import math
import re
import unicodedata

import numpy as np
from scipy.sparse import csr_matrix

from semantic_clause_boundary import balanced, margin, loss
from semantic_paired_block import features, extend, _pack, _geometry
from benchmark_tatoeba_retrieval import csls, mutual


def tokens(text, lang):
    """Light, deliberately lossy stems for evidence only; never edit display."""
    if lang not in ('ar','la'):raise ValueError('Unsupported lexical language')
    if lang=='la':
        # Edition line-wrap hyphens are not lexical boundaries.
        text=re.sub(r'(?<=\w)-\s+(?=\w)', '', text)
        text=unicodedata.normalize('NFKD',text.casefold())
        text=''.join(c for c in text if not unicodedata.combining(c))
        text=text.translate(str.maketrans({'v':'u','j':'i','æ':'ae','œ':'oe'}))
        out=set()
        for word in re.findall('[a-z]+',text):
            if len(word)<4:continue
            for suf in ('ibus','arum','orum','ium','ione','iones','itatis','itate','atus','atum','ata','atis','is','us','um','ae','am','em','es','os','as','a','i','o','e'):
                if word.endswith(suf) and len(word)-len(suf)>=4:
                    word=word[:-len(suf)];break
            out.add(word)
        return frozenset(out)
    t=unicodedata.normalize('NFKD',text)
    t=''.join(c for c in t if not unicodedata.combining(c))
    t=t.translate(str.maketrans({'أ':'ا','إ':'ا','آ':'ا','ى':'ي','ٱ':'ا','ـ':None,'ة':'ه'}))
    out=set()
    for word in re.findall('[\u0621-\u063a\u0641-\u064a]+',t):
        # Do not strip arbitrary single-letter prefixes. Only articulated
        # nominals and explicit common pronominal/plural endings.
        for pre in ('وال','فال','بال','كال','لل','ال'):
            if word.startswith(pre) and len(word)-len(pre)>=3:
                word=word[len(pre):];break
        for suf in ('هما','كم','هم','هن','ها','نا','ات','ون','ين'):
            if word.endswith(suf) and len(word)-len(suf)>=4:
                word=word[:-len(suf)];break
        if len(word)>=3:out.add(word)
    return frozenset(out)


@dataclass(frozen=True)
class Lexicon:
    pairs: tuple  # (Arabic stem, Latin stem, weight, cooccurrences, works)
    train_works: tuple
    train_units: int


def induce(training, *, min_docs=3, min_works=2, min_affinity=.35, min_lift=1.8):
    """Binary document association with cross-work support and reciprocal rank.

    training: iterable of (work ID, Arabic term set, Latin term set). Work IDs
    define disjoint folds only, never enter a prediction. High-frequency terms
    are discarded; ties at the reciprocal top-two cutoff are kept out.
    """
    rows=list(training);n=len(rows)
    if n<min_docs or len({w for w,_,_ in rows})<min_works:
        return Lexicon((),tuple(sorted({w for w,_,_ in rows})),n)
    ap=defaultdict(set);bp=defaultdict(set)
    for i,(_,a,b) in enumerate(rows):
        for x in a:ap[x].add(i)
        for y in b:bp[y].add(i)
    aa=sorted(x for x,v in ap.items() if min_docs<=len(v)<=.6*n)
    bb=sorted(y for y,v in bp.items() if min_docs<=len(v)<=.6*n)
    def matrix(vocab,posts):
        ix=[(r,c) for c,t in enumerate(vocab) for r in sorted(posts[t])]
        if not ix:return csr_matrix((n,len(vocab)),dtype=np.int32)
        i,j=zip(*ix)
        return csr_matrix((np.ones(len(ix),dtype=np.int32),(i,j)),shape=(n,len(vocab)))
    counts=(matrix(aa,ap).T@matrix(bb,bp)).tocoo()
    cand=[];f=defaultdict(list);r=defaultdict(list)
    # Pre-filter the sparse co-occurrences without iterating millions of
    # count-one pairs in Python. Final weights use the original scalar math.
    ad=np.array([len(ap[x]) for x in aa]);bd=np.array([len(bp[y]) for y in bb]);
    products=ad[counts.row]*bd[counts.col]
    mask=(counts.data>=min_docs)&(counts.data/np.sqrt(products)>=min_affinity)&(counts.data*n/products>=min_lift)
    for i,j,c in zip(counts.row[mask],counts.col[mask],counts.data[mask]):
        c=int(c)
        x,y=aa[i],bb[j];dx,dy=len(ap[x]),len(bp[y]);aff=c/math.sqrt(dx*dy);lift=c*n/(dx*dy)
        if aff<min_affinity or lift<min_lift:continue
        works=len({rows[k][0] for k in ap[x]&bp[y]})
        if works<min_works:continue
        weight=aff*math.log(lift)
        key=(round(weight,12),c,works)
        cand.append((x,y,weight,c,works,key));f[x].append(key);r[y].append(key)
    def qualified(values):
        # Reject a tie straddling cutoff instead of lexical-order guessing.
        best=sorted(values,reverse=True)
        if len(best)>2:return frozenset(v for v in best[:2] if v>best[2])
        return frozenset(best)
    forward={x:qualified(v) for x,v in f.items()};reverse={y:qualified(v) for y,v in r.items()}
    pairs=tuple(sorted((x,y,float(w),c,k) for x,y,w,c,k,key in cand
                       if key in forward[x] and key in reverse[y]))
    return Lexicon(pairs,tuple(sorted({w for w,_,_ in rows})),n)


@dataclass(frozen=True)
class LexicalEvidence:
    count: np.ndarray
    exclusive: np.ndarray
    score: np.ndarray


def evidence(source,target,lexicon):
    """Distinct lexical matches, no token reuse or positional/ID evidence.

    Exclusive pairs have both terms appearing in exactly one unit across
    the *complete* current pools. A missing translation can still resemble
    another unit; exclusivity is evidence and not a guarantee of truth.
    """
    n,m=len(source),len(target);ac=Counter(t for a in source for t in a);bc=Counter(t for b in target for t in b)
    count=np.zeros((n,m),dtype=int);exclusive=count.copy();score=np.zeros((n,m))
    by=defaultdict(list)
    for a,b,w,_,_ in lexicon.pairs:by[a].append((b,w))
    for i,a in enumerate(source):
        for j,b in enumerate(target):
            opts=[]
            for x in a:
                for y,w in by.get(x,()):
                    if y in b:
                        # Local informativeness discounts ubiquitous terms.
                        weight=w*math.log1p(n/ac[x])*math.log1p(m/bc[y])
                        opts.append((ac[x]==bc[y]==1,weight,x,y))
            useda=set();usedb=set()
            for unique,w,x,y in sorted(opts,key=lambda z:(-int(z[0]),-z[1],z[2],z[3])):
                if x in useda or y in usedb:continue
                useda.add(x);usedb.add(y);count[i,j]+=1;exclusive[i,j]+=int(unique);score[i,j]+=w
    return LexicalEvidence(count,exclusive,score)


def supported(e,i,j,aa,bb,pol):
    if e.count[i,j]<pol['lexCount'] or e.exclusive[i,j]<pol['exclusive']:return False
    ax=[x for x in range(e.score.shape[0]) if x not in aa]
    bx=[y for y in range(e.score.shape[1]) if y not in bb]
    if not ax or not bx:return False
    outside=max(e.score[ax,j].max(),e.score[i,bx].max())
    # Strict lexical competition against outside units, never just inside block.
    return (e.score[i,j]>outside+pol['lexMargin']
            and e.score[i,j]>outside*pol.get('lexRatio',1.)
            and e.score[i,j]>=pol.get('minEvidence',0.))


def candidate_features(raw_a,raw_b,norm_a,norm_b):
    """Semantic complete blocks and independently plausible residual 1:1/cross links."""
    raw=balanced(raw_a,raw_b);norm=balanced(norm_a,norm_b)
    r,n=csls(raw),csls(norm);prev=mutual(r);common=prev&mutual(n)
    blocks=features(raw_a,raw_b,norm_a,norm_b,prev,common)
    ar,an,ag=_pack(raw_a,norm_a);br,bn,bg=_pack(raw_b,norm_b)
    cr=ar@br.T;cn=an@bn.T;sr=csls(cr);sn=csls(cn)
    ao={x:i for i,g in enumerate(ag) for x in g};bo={y:j for j,g in enumerate(bg) for y in g}
    fine=defaultdict(list)
    for x,y in sorted(mutual(sr)&mutual(sn)):
        fine[ao[x],bo[y]].append((min(float(cr[x,y]),float(cn[x,y])),min(margin(sr,x,y),margin(sn,x,y))))
    singles=[];cross=[]
    for i,j in product(range(len(raw_a)),range(len(raw_b))):
        if (i,j) in prev:continue
        geom=_geometry(common,(i,),(j,),len(raw_a),len(raw_b))
        if geom and not any(x==i or y==j for x,y in prev):
            singles.append(((i,j),geom,min(raw[i,j],norm[i,j]),max(loss(r,i,j),loss(n,i,j)),tuple(fine[i,j])))
    # Natural 2x2 partial overlaps: two verified diagonal anchors, propose a
    # single off-diagonal edge; never manufacture the opposite edge.
    for i,j in product(range(len(raw_a)-1),range(len(raw_b)-1)):
        aa=(i,i+1);bb=(j,j+1);diag={(i,j),(i+1,j+1)}
        if not diag<=common:continue
        if any((x in aa or y in bb) and (x,y) not in diag for x,y in prev):continue
        if _geometry(common,aa,bb,len(raw_a),len(raw_b)) is None:continue
        for edge in ((i,j+1),(i+1,j)):
            x,y=edge
            if fine[edge]:cross.append((edge,aa,bb,min(raw[x,y],norm[x,y]),tuple(fine[edge])))
    return prev,blocks,singles,cross


def _fine(pairs,pol):return any(c>=pol['fineFloor'] and gap>0 for c,gap in pairs)


def predict(prev,blocks,singles,cross,lex,pol):
    if pol is None:return set(prev)
    eligible=[]
    for b in blocks:
        if pol.get('touchExisting') and len(b.edges)>1 and not b.edges&prev:continue
        if all(supported(lex,i,j,b.source,b.target,pol) for i,j in (b.edges if pol.get('allConstituents') else b.edges-prev)):eligible.append(b)
    out=extend(prev,eligible,pol['semantic'])
    # Determine independent residual additions against original anchors.
    proposals=[]
    if pol['single']:
        for (i,j),geom,cos,gap,pairs in singles:
            if (geom in pol['semantic']['geometry'] and cos>=pol['coarseFloor'] and gap<=pol['singleLoss']
                    and _fine(pairs,pol) and supported(lex,i,j,(i,),(j,),pol)):
                proposals.append(((i,j),frozenset({i}),frozenset({j})))
    if pol['cross']:
        for (i,j),a,b,cos,pairs in cross:
            if (cos>=pol['coarseFloor'] and _fine(pairs,pol) and supported(lex,i,j,a,b,pol)):
                proposals.append(((i,j),frozenset(a),frozenset(b)))
    # Do not arbitrate conflicts by score. Keep complete accepted blocks;
    # abstain on any other overlapping inferred block/cross proposal.
    inferred=out-prev
    for edge,a,b in proposals:
        if edge in out:continue
        if any(i in a or j in b for i,j in inferred):continue
        if any(e!=edge and (a&x or b&y) for e,x,y in proposals):continue
        out.add(edge)
    return out


def grid():
    # Preregistered finite grid. No holdout contact in selection.
    out=[]
    for cnt,exclusive,lmargin,semantic_mode,single,cross in product((1,2,3),(0,1,2),(0.,.20),('block','exact'),(False,True),(False,True)):
        if exclusive>cnt:continue
        semantic=dict(floor=.72,margin=.005,coverage=.25,votes=1,coarseLoss=.06,geometry=['closed','bracket'])
        if semantic_mode=='exact':semantic.update(pairVotes=1,pairCoverage=.25,pairMargin=0.,pairOrder=True,touchSplit=False)
        out.append(dict(lexCount=cnt,exclusive=exclusive,lexMargin=lmargin,semantic=semantic,
            single=single,cross=cross,coarseFloor=.65,fineFloor=.78,singleLoss=.09))
    return out


def expanded_grid():
    """Independent expanded-training experiment; stronger absolute evidence.

    Cross authors, shape constraints and strict novelty safety are unchanged.
    More lexical coverage is not permission to promote a spurious link.
    """
    out=[]
    for cnt,ex,ratio,mode,structure,all_edges in product((2,3,4,5,6),(1,2,3),(1.,1.35),('block','exact'),('blocks','single','cross','both'),(False,True)):
        if ex>cnt:continue
        sem=dict(floor=.72,margin=.005,coverage=.25,votes=1,coarseLoss=.06,geometry=['closed','bracket'])
        if mode=='exact':sem.update(pairVotes=1,pairCoverage=.25,pairMargin=0.,pairOrder=True,touchSplit=True)
        out.append(dict(lexCount=cnt,exclusive=ex,lexMargin=.20,lexRatio=ratio,minEvidence=.5,
            semantic=sem,single=structure in ('single','both'),cross=structure in ('cross','both'),
            coarseFloor=.65,fineFloor=.78,singleLoss=.09,touchExisting=True,allConstituents=all_edges))
    return out
