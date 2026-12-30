"""Translator-isolated E5 + lexical corroboration of editorial range retrieval.

Citations define reference units and evaluation edges only. The scorer sees
texts/vectors and full-roster competition, not reference IDs, order, the
translator, or whether a unit is a combined interval. Missing partners and
asymmetric boundaries are explicitly synthetic stress cases; this is not
human-annotated word or natural omission gold. Raw texts and vectors stay local.
"""
import argparse
from collections import Counter
import hashlib
from itertools import product
import json
from pathlib import Path
import random

import numpy as np

from benchmark_tatoeba_retrieval import csls, mutual, json_bytes
from semantic_lexical_corroboration import induce, evidence, tokens

MODEL = '0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8'
TRAIN = {
    'alcorpus-fara-int.la': 'anonymous, surely Dominicus Gundisalvi',
    'alcorpus-juzjani-prol.la': 'Avendauth',
    'alcorpus-aver-mcint.la': 'anonymous, surely William of Luna',
    'alcorpus-avic-an.la': 'Dominicus Gundisalvi and Avendauth',
}
DEV = {
    'alcorpus-alex-sens.la': 'Gerard of Cremona',
    'alcorpus-fara-scien-gc.la': 'Gerard of Cremona',
    'alcorpus-jazzar-obl.la': 'Constantine the African',
}
TEST = {
    'alcorpus-albu-intro-her.la': 'Hermann of Carinthia',
    'alcorpus-albu-intro-js.la': 'John of Seville',
}
STAGES = {'train': TRAIN, 'development': DEV, 'holdout': TEST, 'natural': TEST, 'confirmation': TEST}
SCHEMA = 'ari06-cited-semantic-transfer-v1'
# Fixed before reading holdout. All policies are ADDITIONS only. The primary
# family is selected by development gain, never by qualification results.
GRID = [
    dict(family=family, cosine=cosine, gap=gap, rankGap=rank_gap,
         unionGain=union_gain, lexCount=lex_count)
    for family, cosine, gap, rank_gap, union_gain, lex_count in product(
        ('semantic', 'lexical'), (.68, .75, .82), (.005, .015, .03),
        (.005, .015), (0., .005), (1, 2))
    if family == 'lexical' or lex_count == 1
]


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def read_stage(directory, stage):
    raw = (directory / 'encoding.json').read_bytes()
    data = json.loads(raw)
    if (data['schema'] != 'ari06-cited-semantic-local-v1' or data['stage'] != stage
            or data['revision'] != '367369bf22532f512d5437ff9c759f08babc27b6'
            or {k: p['translator'] for k, p in data['pairs'].items()} != STAGES[stage]):
        raise ValueError('Wrong translator-isolated stage')
    for la, p in data['pairs'].items():
        if p['latinId'] != la or not p['arabicId'].endswith('.ar'):
            raise ValueError('Wrong edition')
        for side in ('latin', 'arabic'):
            if p[side + 'Id'] not in data['packs']:
                raise ValueError('Missing pack pin')
        if stage not in ('train','natural','confirmation'):
            if p['rows'] != [r for block in p['blocks'] for r in block]:
                raise ValueError('Inconsistent blocks and encoding sequence')
            seen = set()
            for block in p['blocks']:
                if len(block) != 3:
                    raise ValueError('Not a two-interval block')
                a, b, union = block
                ia, ja = map(int, a['id'].split(':'))
                ib, jb = map(int, b['id'].split(':'))
                if ia != ja or ib != jb or ib != ia+1 or union['id'] != f'{ia}:{ib}' or {ia, ib} & seen:
                    raise ValueError('Overlapping or nonadjacent blocks')
                seen.update((ia, ib))
                for side in ('arabic', 'latin'):
                    x, y, z = [r[side] for r in block]
                    if not x[0] < x[1] == y[0] < y[1] or z != [x[0], y[1]]:
                        raise ValueError('Noncontiguous edition slices')
    if stage in ('natural','confirmation'):
        h,j=[data['pairs'][k] for k in TEST]
        if (h['arabicId']!=j['arabicId'] or not h['naturalBlocks']
                or len(h['naturalBlocks'])!=len(j['naturalBlocks'])
                or h.get('exactTwoGroups',h.get('exactFreshGroups'))!=j.get('exactTwoGroups',j.get('exactFreshGroups'))
                or h['eligibleGroups']!=j['eligibleGroups']):
            raise ValueError('Different natural comparison rosters')
        for p in (h,j):
            if p['rows']!=[r for g in p['naturalBlocks'] for r in g]:
                raise ValueError('Natural encoding rows differ')
        end=0
        for coarse,fine in zip(h['naturalBlocks'],j['naturalBlocks']):
            if len(coarse)!=1 or (len(fine)!=2 if stage=='natural' else len(fine) not in (3,4)):
                raise ValueError('Not a natural one-to-two block')
            a=coarse[0]['arabic']; cuts=[r['arabic'] for r in fine]
            if (not end<=a[0]==cuts[0][0] or a[1]!=cuts[-1][1]
                    or any(x>=y for x,y in cuts)
                    or any(x[1]!=y[0] for x,y in zip(cuts,cuts[1:]))):
                raise ValueError('Natural block does not exactly share Arabic cuts')
            end=a[1]
    return data, sha(raw)


def text_fingerprints(data):
    # Only use lexical tokens to detect exact normalized text overlap. Do not
    # compare the paired IDs or look at labels. Repeated texts cannot qualify.
    # Preserve token order: the lexical scorer itself uses a set of stems,
    # but this fingerprint uses Unicode-normalized full text.
    import re
    import unicodedata
    def normal(s):
        return ' '.join(re.findall(r'[^\W_]+', ''.join(
            c for c in unicodedata.normalize('NFKD', s.casefold())
            if not unicodedata.combining(c))))
    return {sha(normal(r[s]).encode()) for p in data['pairs'].values()
            for r in p['rows'] for s in ('source', 'target')}


def stage_audit(data, digest):
    return dict(inputSha256=digest, receiptSha256=data['receiptSha256'],
                packs=data['packs'], panels={
                    k: dict(translator=p['translator'], arabic=p['arabicId'],
                            rows=len(p['rows']),
                            **({'eligibleBlocks':p['eligibleBlocks'],
                                'sampleBlocks':[r[2]['id'] for r in p['blocks']]}
                               if 'blocks' in p else {**({'exactTwoGroups':p['exactTwoGroups']} if 'exactTwoGroups' in p else {'exactFreshGroups':p['exactFreshGroups'],'priorInputs':p['priorInputs']}),
                                'eligibleGroups':p['eligibleGroups'],
                                'sharedArabicCuts':[[g[0]['arabic'][0],g[-1]['arabic'][1]] for g in p['naturalBlocks']],
                                'selectedRangeIds':[[r['id'] for r in g] for g in p['naturalBlocks']]}
                               if 'naturalBlocks' in p else {}))
                    for k,p in data['pairs'].items()})


def load_vectors(directory, data, digest):
    texts=list(dict.fromkeys(r[s] for p in data['pairs'].values()
                             for r in p['rows'] for s in ('source','target')))
    raw=(directory/'vectors.jsonl').read_bytes()
    rows=[json.loads(line) for line in raw.splitlines()]
    expected=dict(format='crispfolio-semantic-diagnostic-v1',inputSha256=digest,
                  modelSha256=MODEL,prompt='query: ',count=len(texts),
                  sequenceSha256=sha(json_bytes(texts)))
    if not rows or rows[0]!=expected or len(rows)!=len(texts)+1:
        raise ValueError('Wrong vector cache identity or count')
    result={}
    for i,(text,row) in enumerate(zip(texts,rows[1:])):
        v=np.asarray(row['vector'],dtype=float)
        if (row['index']!=i or row['truncated'] is not False or v.shape!=(384,)
                or not np.isfinite(v).all() or abs(np.linalg.norm(v)-1)>1e-4):
            raise ValueError('Invalid/truncated vector')
        result[text]=v
    return result, dict(vectorSha256=sha(raw),uniqueVectors=len(result),truncatedVectors=0)


def train_lexicon(data, excluded):
    # Exclude exact normalized repeats from training where necessary without
    # fitting on development. The caller rejects any holdout overlap entirely.
    rows=[]
    for panel in data['pairs'].values():
        for r in panel['rows']:
            if text_fingerprints({'pairs':{'p':{'rows':[r]}}}) & excluded:
                continue
            rows.append((panel['arabicId'],tokens(r['source'],'ar'),tokens(r['target'],'la')))
    lex=induce(rows,min_docs=3,min_works=2,min_affinity=.20,min_lift=1.6)
    return lex, dict(trainingRows=len(rows),trainingWorks=list(lex.train_works),
                     associations=len(lex.pairs),associationSha256=sha(json_bytes(lex.pairs)))


def node(row, side):
    # Keep label outside the score function.
    a,b=map(int,row['id'].split(':'))
    return (row[side],frozenset(range(a,b+1)),row['id'])


def scenarios(panel):
    blocks=panel['blocks']
    n=len(blocks)
    flat_a=[node(r,'source') for group in blocks for r in group[:2]]
    flat_b=[node(r,'target') for group in blocks for r in group[:2]]
    merged_a=[node(g[2],'source') for g in blocks]
    merged_b=[node(g[2],'target') for g in blocks]
    cases={
        'complete':(flat_a,flat_b),
        'source-omissions':([x for k,x in enumerate(flat_a) if k%4],flat_b),
        'target-omissions':(flat_a,[x for k,x in enumerate(flat_b) if k%4]),
        'split-arabic':(flat_a,merged_b),
        'split-latin':(merged_a,flat_b),
        'split-arabic-missing-fine':([x for k,x in enumerate(flat_a) if k%4],merged_b),
        'split-latin-missing-fine':(merged_a,[x for k,x in enumerate(flat_b) if k%4]),
        'split-arabic-missing-coarse':(flat_a,[x for k,x in enumerate(merged_b) if k%3]),
        'split-latin-missing-coarse':([x for k,x in enumerate(merged_a) if k%3],flat_b),
        'disjoint':(flat_a[:2*(n//2)],flat_b[2*(n//2):]),
        'split-disjoint':(flat_a[:2*(n//2)],merged_b[n//2:]),
    }
    # Independently shuffle reference order to make absolute position useless.
    for name,(a,b) in cases.items():
        a,b=list(a),list(b)
        rng=random.Random('ari06-cited-semantic:'+name+':ar')
        rng.shuffle(a)
        rng=random.Random('ari06-cited-semantic:'+name+':la')
        rng.shuffle(b)
        if min(len(a),len(b))>=2:
            yield name,a,b


def gap_at(matrix,i,j,axis):
    candidates=matrix[i,:] if axis==1 else matrix[:,j]
    idx=j if axis==1 else i
    return float(candidates[idx]-np.delete(candidates,idx).max())


def evidence_features(a,b,ar_terms,la_terms,lexicon):
    """The ONLY scorer inputs: E5 vectors and lexical term sets.

    Baseline reciprocal CSLS k10 is immutable. A residual may join two
    genuinely competing fine units to one parent only if the existing
    accepted edge and the proposed one are its unique top two competitors,
    each fine unit independently prefers that parent, and their pooled
    vector prefers that parent over the full opposite roster. Neither
    positions nor knowledge of gold block membership is available.
    """
    raw=a@b.T
    score=csls(raw)
    prev=mutual(score)
    lex=evidence(ar_terms,la_terms,lexicon)
    lengths=np.array([max(1,len(x)) for x in ar_terms])[:,None] * np.array([max(1,len(y)) for y in la_terms])[None,:]
    ls=lex.score/np.sqrt(lengths)
    ia={x:y for x,y in prev}
    ib={y:x for x,y in prev}
    feats=[]
    for i,j in product(range(len(a)),range(len(b))):
        if (i,j) in prev or (i in ia and j in ib):
            continue
        if i not in ia and j not in ib:
            # Full-pool directed reciprocal raw cosine backup, independently
            # screened by lexical evidence for the lexical family below.
            g=min(gap_at(raw,i,j,0),gap_at(raw,i,j,1))
            lg=min(gap_at(ls,i,j,0),gap_at(ls,i,j,1))
            if g>0:
                feats.append(dict(edge=(i,j),kind='single',cosine=float(raw[i,j]),
                     gap=g,rankGap=g,unionGain=0.,lexGap=lg,lexCount=int(lex.count[i,j])))
            continue
        # Orient the matrix so the proposed fine endpoint x is unoccupied
        # and y is already occupied by a baseline fine endpoint z.
        if i not in ia:
            x,y,z=i,j,ib[j]
            fine,coarse=a,b; s=score; c=raw; l=ls
        else:
            x,y,z=j,i,ia[i]
            fine,coarse=b,a; s=score.T; c=raw.T; l=ls.T
        if len(fine)<3:
            continue
        others=[k for k in range(len(fine)) if k not in (x,z)]
        rank_gap=float(min(s[x,y],s[z,y])-s[others,y].max())
        # Both constituents need strong full-roster directional competition.
        direct=min(gap_at(s,x,y,1),gap_at(s,z,y,1))
        if min(rank_gap,direct)<=0:
            continue
        combined=fine[x]+fine[z]
        norm=float(np.linalg.norm(combined))
        if norm==0:
            continue
        pooled=(combined/norm)@coarse.T
        union_gap=float(pooled[y]-np.delete(pooled,y).max())
        # Require the union to recover complementary information, not merely
        # rely on the already accepted unit's high score.
        union_gain=float(pooled[y]-(c[x,y]+c[z,y])/2)
        lex_gap=gap_at(l,x,y,1)
        if union_gap<=0:
            continue
        feats.append(dict(edge=(i,j),kind='split',cosine=float(min(c[x,y],c[z,y])),
             gap=min(direct,union_gap),rankGap=rank_gap,unionGain=union_gain,
             lexGap=lex_gap,lexCount=int(lex.count[i,j])))
    return prev,feats


def propose(previous,features,policy):
    if policy is None:
        return set(previous)
    extra=[]
    for f in features:
        if (f['cosine']<policy['cosine'] or f['gap']<=policy['gap']
                or f['rankGap']<=policy['rankGap']
                or f['kind']=='split' and f['unionGain']<policy['unionGain']):
            continue
        # Single-edge rescue without independent lexical support is not
        # qualified as semantic evidence. Require a separate lexical scorer.
        if f['kind']=='single' and policy['family']!='lexical':
            continue
        if policy['family']=='lexical' and (f['lexCount']<policy['lexCount'] or f['lexGap']<=0):
            continue
        extra.append(f['edge'])
    # No two newly proposed edges may share either endpoint. Baseline edges
    # are retained in every scenario, including baseline mistakes.
    return set(previous)|{(i,j) for i,j in extra if sum(x==i or y==j for x,y in extra)==1}


def score_case(key,a,b,vectors,lexicon):
    x=np.stack([vectors[r[0]] for r in a])
    y=np.stack([vectors[r[0]] for r in b])
    prev,features=evidence_features(x,y,[tokens(r[0],'ar') for r in a],
                                    [tokens(r[0],'la') for r in b],lexicon)
    gold={(i,j) for i,u in enumerate(a) for j,v in enumerate(b) if u[1]&v[1]}
    return key,a,b,gold,prev,features


def cases(data,vectors,lexicon):
    return [score_case(la+'/'+name,a,b,vectors,lexicon)
            for la,p in data['pairs'].items() for name,a,b in scenarios(p)]


def natural_scenarios(data):
    h,j=[data['pairs'][k] for k in TEST]
    for source,target in ((h,j),(j,h)):
        def units(groups,side,edition):
            return [(r[side],frozenset(range(*r['arabic'])),edition+':'+r['id'])
                    for group in groups for r in group]
        n=len(source['naturalBlocks'])
        sa=source['naturalBlocks'];tb=target['naturalBlocks']
        a=units(sa,'source',source['latinId'])
        b=units(tb,'target',target['latinId'])
        rosters={
            'complete':(a,b),
            'source-omissions':([x for k,x in enumerate(a) if k%4],b),
            'target-omissions':(a,[x for k,x in enumerate(b) if k%4]),
            'disjoint':(units(sa[:n//2],'source',source['latinId']),
                        units(tb[n//2:],'target',target['latinId'])),
        }
        direction=source['latinId']+'-to-'+target['latinId']
        for name,(x,y) in rosters.items():
            x,y=list(x),list(y)
            random.Random('natural-ar:'+name).shuffle(x)
            random.Random('natural-la:'+name).shuffle(y)
            if min(len(x),len(y))>=2:
                yield direction+'/'+name,x,y


def natural_cases(data,vectors,lexicon):
    return [score_case(k,a,b,vectors,lexicon) for k,a,b in natural_scenarios(data)]


def evaluate(cases,policy,details=False):
    total=Counter()
    records={}
    for key,a,b,gold,prev,features in cases:
        out=propose(prev,features,policy)
        nums=dict(gold=len(gold),baselineCorrect=len(prev&gold),baselineWrong=len(prev-gold),
                  correct=len(out&gold),wrong=len(out-gold),gainedCorrect=len((out-prev)&gold),
                  newWrong=len((out-prev)-gold),lostCorrect=len((prev-out)&gold))
        total.update(nums)
        if details:
            def coords(edges):
                return [[a[i][2],b[j][2]] for i,j in sorted(edges)]
            records[key]=dict(nums,addedCorrect=coords((out-prev)&gold),
                              addedWrong=coords((out-prev)-gold))
    return dict(total),records


def choose(dev_cases):
    table=[(p,evaluate(dev_cases,p)[0]) for p in GRID]
    good=[(p,m) for p,m in table if m['newWrong']==m['lostCorrect']==0 and m['gainedCorrect']>0]
    # Avoid holdout-driven family selection. Prefer lexical evidence on ties;
    # then use the predeclared grid order.
    primary=max(good,key=lambda x:(x[1]['gainedCorrect'],x[0]['family']=='lexical'))[0] if good else None
    return primary, [dict(policy=p,summary=m) for p,m in table]


def choose_guard(grid):
    """Second predeclared-grid policy with stronger minimum evidence.

    After the first natural failure, select only from the original frozen
    DEVELOPMENT grid, requiring at least two distinct lexical matches and
    both competition gaps >= .015. No natural/holdout labels enter selection.
    This is a new research policy, so prior holdout results are replay only.
    """
    eligible=[r for r in grid if r['policy']['family']=='lexical'
        and r['policy']['lexCount']>=2 and r['policy']['gap']>=.015
        and r['policy']['rankGap']>=.015 and r['summary']['newWrong']==0
        and r['summary']['lostCorrect']==0 and r['summary']['gainedCorrect']>0]
    return max(eligible,key=lambda r:r['summary']['gainedCorrect']) if eligible else None


def cuts(data):
    return [tuple(r['arabic']) for p in data['pairs'].values() for r in p['rows']]


def check_fresh(test,prior):
    if any(max(a,c)<min(b,d) for a,b in cuts(test) for p in prior for c,d in cuts(p)):
        raise ValueError('Confirmation overlaps previously tested Arabic token coordinates')
    if text_fingerprints(test)&set.union(*(text_fingerprints(p) for p in prior)):
        raise ValueError('Confirmation overlaps previous normalized texts')



def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('stage',choices=('development','holdout','natural','guard','confirmation'))
    parser.add_argument('train',type=Path)
    parser.add_argument('development',type=Path)
    parser.add_argument('--holdout',type=Path)
    parser.add_argument('--frozen',type=Path)
    parser.add_argument('--natural',type=Path)
    parser.add_argument('--confirmation',type=Path)
    parser.add_argument('--guard',type=Path)
    parser.add_argument('--prior-holdout',type=Path)
    parser.add_argument('--prior-natural',type=Path)
    args=parser.parse_args()
    train,train_sha=read_stage(args.train,'train')
    dev,dev_sha=read_stage(args.development,'development')
    if set(train['packs']) & set(dev['packs']):
        raise ValueError('Training and development editions overlap')
    if train['receiptSha256']!=dev['receiptSha256']:
        raise ValueError('Different verified citation sources')
    train_hashes,dev_hashes=text_fingerprints(train),text_fingerprints(dev)
    lex,lex_audit=train_lexicon(train,dev_hashes)
    if args.stage=='development':
        if any((args.holdout,args.frozen,args.natural,args.guard,args.confirmation,args.prior_holdout,args.prior_natural)):
            raise ValueError('Development must not read held-out data')
        v,va=load_vectors(args.development,dev,dev_sha)
        c=cases(dev,v,lex)
        primary,grid=choose(c)
        summary,rows=evaluate(c,primary,True)
        result=dict(schema=SCHEMA,stage='development',readerPromotion=False,
            modelSha256=MODEL,train=stage_audit(train,train_sha),lexical=lex_audit,
            development=stage_audit(dev,dev_sha)|va, excludedTrainingOverlap=len(train_hashes&dev_hashes),
            selected=primary,grid=grid,summary=summary,cases=rows)
    else:
        directory={'holdout':args.holdout,'natural':args.natural,'confirmation':args.confirmation}.get(args.stage)
        if (args.stage!='guard' and not directory or not args.frozen
                or sum(x is not None for x in (args.holdout,args.natural,args.confirmation))>(0 if args.stage=='guard' else 1)):
            raise ValueError('Qualification requires frozen development evidence and one stage')
        frozen_raw=args.frozen.read_bytes()
        frozen=json.loads(frozen_raw)
        if (frozen['schema']!=SCHEMA or frozen['stage']!='development'
                or frozen['train']['inputSha256']!=train_sha
                or frozen['development']['inputSha256']!=dev_sha or frozen['lexical']!=lex_audit
                or frozen['selected'] is not None and frozen['selected'] not in GRID):
            raise ValueError('Invalid development policy/inputs')
        # Recompute the exact development decision before loading any held-out
        # input; a modified receipt cannot substitute a different grid policy.
        dv,dva=load_vectors(args.development,dev,dev_sha)
        dc=cases(dev,dv,lex)
        chosen,grid=choose(dc)
        ds,dr=evaluate(dc,chosen,True)
        if (frozen['modelSha256']!=MODEL or frozen['development']['vectorSha256']!=dva['vectorSha256']
                or frozen['selected']!=chosen or frozen['grid']!=grid
                or frozen['summary']!=ds or frozen['cases']!=dr):
            raise ValueError('Frozen decision does not reproduce')
        if args.stage=='guard':
            if any((args.guard,args.prior_holdout,args.prior_natural)):
                raise ValueError('Guard selection may not read prior qualification inputs')
            guard=choose_guard(grid)
            print(json.dumps(dict(schema=SCHEMA,stage='guard',readerPromotion=False,
                developmentReceiptSha256=sha(frozen_raw),selected=guard['policy'] if guard else None,
                summary=guard['summary'] if guard else evaluate(dc,None)[0],
                rule='Development-only original grid: lexical, >=2 distinct lexical matches and both gaps >= .015; previous qualification is replay only.'),
                ensure_ascii=False,indent=1,sort_keys=True))
            return
        test,test_sha=read_stage(directory,args.stage)
        if (test['receiptSha256']!=dev['receiptSha256'] or
                set(test['packs'])&(set(train['packs'])|set(dev['packs']))):
            raise ValueError('Held-out edition/source overlap')
        overlap=text_fingerprints(test)&(train_hashes|dev_hashes)
        if overlap:
            raise ValueError('Held-out normalized text overlap')
        primary=frozen['selected']
        extra={}
        if args.stage=='confirmation':
            if not all((args.guard,args.prior_holdout,args.prior_natural)):
                raise ValueError('Confirmation needs the frozen guard and both earlier rosters')
            guard_raw=args.guard.read_bytes();guard=json.loads(guard_raw)
            chosen_guard=choose_guard(grid)
            if (guard['stage']!='guard' or guard['developmentReceiptSha256']!=sha(frozen_raw)
                    or guard['selected']!=(chosen_guard['policy'] if chosen_guard else None)):
                raise ValueError('Wrong frozen guard')
            primary=guard['selected']
            ph,phs=read_stage(args.prior_holdout,'holdout')
            pn,pns=read_stage(args.prior_natural,'natural')
            if any(p['priorInputs']!={'holdout':phs,'natural':pns} for p in test['pairs'].values()):
                raise ValueError('Wrong excluded prior rosters')
            check_fresh(test,[ph,pn])
            pv,_=load_vectors(args.prior_holdout,ph,phs)
            nv,_=load_vectors(args.prior_natural,pn,pns)
            extra=dict(guardReceiptSha256=sha(guard_raw),priorCoordinateOverlap=0,
                priorNormalizedTextOverlap=0,
                priorReplay={'holdout':evaluate(cases(ph,pv,lex),primary)[0],
                             'natural':evaluate(natural_cases(pn,nv,lex),primary)[0]})
        v,va=load_vectors(directory,test,test_sha)
        c=natural_cases(test,v,lex) if args.stage in ('natural','confirmation') else cases(test,v,lex)
        summary,rows=evaluate(c,primary,True)
        result=dict(schema=SCHEMA,stage=args.stage,readerPromotion=False,modelSha256=MODEL,
            developmentReceiptSha256=sha(frozen_raw),selected=primary,
            holdout=stage_audit(test,test_sha)|va,normalizedTextOverlap=0,
            summary=summary,cases=rows,**extra,
            qualified=(summary['gainedCorrect']>0 and summary['newWrong']==summary['lostCorrect']==0))
    result['scope']=('Natural one-to-two editorial segmentation in independently cited translations; missing partners synthetic; no word-level or natural absence gold.'
                     if args.stage in ('natural','confirmation') else
                     'Editorially bounded retrieval proxy; asymmetric segmentation and missing partners synthetic; no word-level or natural absence gold.')
    print(json.dumps(result,ensure_ascii=False,indent=1,sort_keys=True))


if __name__=='__main__':
    main()
