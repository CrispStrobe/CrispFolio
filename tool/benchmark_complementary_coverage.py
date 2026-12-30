"""Non-overlapping content-region evidence for additive split recovery.

Research only. Gold coordinates are confined to preparation/evaluation.
Fit the lexicon and select a policy using only the original development fold.
All later folds reuse that exact policy, including its decision to abstain.
"""
import argparse
from collections import Counter
from itertools import product
import json
from pathlib import Path
import random
import xml.etree.ElementTree as ET

import numpy as np

from benchmark_cited_semantic import (load_vectors, read_stage, sha, stage_audit,
    text_fingerprints, train_lexicon, scenarios, natural_scenarios)
from benchmark_tatoeba_retrieval import csls, mutual, json_bytes
from semantic_lexical_corroboration import tokens
from mirror_alcorpus import reading_text

# Fixed before qualification. The strict comparison is against immutable CSLS.
# Region-only is a same-model diagnostic, not independent lexical evidence.
GRID = [
    dict(regionFloor=floor, regionGap=gap, pooledGap=pool, lexicalMinimum=lex,
         requireAnchorLexical=anchor)
    for lex, anchor, floor, gap, pool in product((1, 2, 0), (True, False),
        (.65, .72, .79), (.0, .005, .015), (.0, .01))
    if lex or not anchor
]
STAGES = ('development', 'holdout', 'natural', 'confirmation', 'saffar')
ROOT = Path(__file__).resolve().parent


def regions(text, limit=16):
    """Balanced, disjoint word chunks, each word assigned exactly once."""
    words = text.split()
    if not words:
        raise ValueError('Empty passage')
    n = (len(words) + limit - 1) // limit
    return [' '.join(words[i*len(words)//n:(i+1)*len(words)//n]) for i in range(n)]


def normalized(v):
    norm = np.linalg.norm(v)
    if not np.isfinite(norm) or norm < 1e-8:
        raise ValueError('Invalid pooled vector')
    return v / norm


def pooled(vectors, weights=None):
    return normalized(np.average(vectors, axis=0, weights=weights))


def gap(v, i):
    return float(v[i] - max(np.delete(v, i), default=-np.inf))


def exclusive_counts(fine, coarse, selected, pairs):
    """Distinct matches in each assigned parent region.

    A coarse stem matched by any sibling is not exclusive; also disallow
    reuse of a fine stem. Bipartite matching counts distinct term pairs,
    rather than the number of corpus-derived associations for the same term.
    """
    whole = set().union(*coarse)
    hits = [{(a, b) for a, b in pairs if a in terms and b in whole}
            for terms in fine]
    counts = []
    for i, index in enumerate(selected):
        other = {b for j, xs in enumerate(hits) if i != j for _, b in xs}
        good = {(a, b) for a, b in hits[i] if b in coarse[index] and b not in other}
        matched = {}
        def augment(a, seen):
            for b in sorted(y for x, y in good if x == a):
                if b in seen:
                    continue
                seen.add(b)
                if b not in matched or augment(matched[b], seen):
                    matched[b] = a
                    return True
            return False
        for a in sorted({a for a, _ in good}):
            augment(a, set())
        counts.append(len(matched))
    return counts


def directional(fine, coarse, base, pairs):
    """Propose parent blocks using input vectors/terms, never refs or order.

    Each fine member (including the baseline anchor) must have a reciprocal
    best, distinct *region* in the parent, over the complete opposite pool.
    """
    x = np.stack([u['vector'] for u in fine])
    y = np.stack([u['vector'] for u in coarse])
    all_regions = np.concatenate([u['regions'] for u in coarse])
    owner = [(j, k) for j, u in enumerate(coarse) for k in range(len(u['regions']))]
    scores = x @ all_regions.T
    best = {}
    for i, r in enumerate(scores.argmax(axis=1)):
        j, k = owner[r]
        g = min(gap(scores[i], r), gap(scores[:, r], i))
        if g > 0:
            best[i] = (j, k, float(scores[i, r]), g)
    occupied = {i for i, _ in base}
    groups = []
    for anchor, j in sorted(base):
        if anchor not in best or best[anchor][0] != j:
            continue
        members = [anchor] + [i for i, r in best.items() if i not in occupied and r[0] == j]
        if not 2 <= len(members) <= 4:
            continue
        picked = [best[i][1] for i in members]
        if len(set(picked)) != len(members):
            continue
        v = pooled(x[members])
        whole_gap = gap(v @ y.T, j)
        if whole_gap <= 0:
            continue
        counts = exclusive_counts([fine[i]['terms'] for i in members],
                                   coarse[j]['regionTerms'], picked, pairs)
        groups.append(dict(edges=frozenset((i,j) for i in members),
            regionFloor=min(best[i][2] for i in members),
            regionGap=min(best[i][3] for i in members),
            pooledGap=whole_gap, lexicalMinimum=min(counts[1:]), anchorLexical=counts[0]))
    return groups


def features(a, b, pairs):
    base = mutual(csls(np.stack([u['vector'] for u in a]) @
                       np.stack([u['vector'] for u in b]).T))
    forward = directional(a, b, base, pairs)
    backward = directional(b, a, {(j,i) for i,j in base}, [(y,x) for x,y in pairs])
    for g in backward:
        g['edges'] = frozenset((j,i) for i,j in g['edges'])
    return base, forward + backward


def propose(base, groups, policy):
    if policy is None:
        return set(base)
    eligible = [g['edges'] for g in groups
        if g['regionFloor'] >= policy['regionFloor']
        and g['regionGap'] > policy['regionGap']
        and g['pooledGap'] > policy['pooledGap']
        and g['lexicalMinimum'] >= policy['lexicalMinimum']
        and (not policy['requireAnchorLexical'] or g['anchorLexical'] >= policy['lexicalMinimum'])]
    # Reject entire contested blocks, including competing orientations; never
    # resolve conflicts by position, labels, or a lucky tie-breaker.
    result = set(base)
    for block in eligible:
        a, b = map(set, zip(*block))
        if sum(bool(a & {i for i,j in other} or b & {j for i,j in other})
               for other in eligible) == 1:
            result.update(block)
    return result


def saffar(source):
    meta = json.loads((ROOT / 'alcorpus_works.json').read_bytes())
    sides, later, pins = [], [], []
    for name, ids, labels in (
            ('alcorpus-saffar-astrolab.ar', range(17,27), range(10)),
            ('alcorpus-saffar-astrolab-pt.la', range(20,28),
             ([0],[1],[2],[3,4,5],[6],[7],[8],[9]))):
        m = next(x for x in meta['works'] if x['id'] == name)
        raw = (source / (name+'.xml')).read_bytes()
        if sha(raw) != m['sha256'] or len(raw) != m['bytes']:
            raise ValueError('Wrong pinned edition')
        paragraphs = ET.fromstring(raw).findall('.//{*}body//{*}p')
        rows = [(' '.join(reading_text(paragraphs[i]).split()),
                 frozenset([g] if isinstance(g,int) else g), name+':'+str(i))
                for i,g in zip(ids,labels)]
        sides.append(rows)
        # Later continuous tail, independently checked against the pinned
        # reading stream before scoring. Arabic house-setting and its explicit
        # completion (39,40) and the non-original rising-amplitude appendix
        # (42) are absent from this Latin tail. Latin 41 adds a January/calendar
        # procedure not present in the Arabic tail. Annual ascendant: 41:40.
        indices, gold = ((range(33,43), range(10)) if name.endswith('.ar')
                         else (range(34,42), [0,1,2,3,4,5,8,10]))
        later.append([(' '.join(reading_text(paragraphs[i]).split()),
                      frozenset([g]), name+':'+str(i))
                      for i,g in zip(indices,gold)])
        pins.append(dict(id=name, sha256=m['sha256'], bytes=m['bytes'],
                         licence=m['licence'], path=m['path']))
    # Prior mapping from benchmark_chain_transfer.natural_replay; not human
    # gold and not new passages to this project. New translator for this fold.
    a,b = sides
    cases = [('complete',a,b), ('source-omissions',[u for i,u in enumerate(a) if i%4],b),
             ('target-omissions',a,[u for j,u in enumerate(b) if j%4]),
             ('disjoint',a[:3],b[3:])]
    cases.append(('later-natural-omissions',*later))
    rows = []
    for name,x,y in cases:
        x,y = list(x),list(y)
        random.Random('coverage:'+name+':ar').shuffle(x)
        random.Random('coverage:'+name+':la').shuffle(y)
        rows.append(('Saffar-Plato/'+name,x,y))
    return rows, dict(revision=meta['revision'], inputs=pins,
                      translator='Plato of Tivoli', gold='structural paragraph proxies',
                      priorParagraphs=[[17,26],[20,27]],
                      freshParagraphs=[[33,42],[34,41]],
                      reviewer='procedural content read before scoring; not independent human gold')


def load_cases(stage, previous, source):
    if stage == 'saffar':
        cases, audit = saffar(source)
        return cases, {}, audit
    directory = previous / stage
    data,digest = read_stage(directory,stage)
    vectors,va = load_vectors(directory,data,digest)
    if stage in ('natural','confirmation'):
        cases = list(natural_scenarios(data))
    else:
        cases = [(p+'/'+name,a,b) for p,panel in data['pairs'].items()
                 for name,a,b in scenarios(panel)]
    return cases,vectors,dict(stage_audit(data,digest),**va)


def prepare(stage, previous, source, output):
    cases,whole,audit = load_cases(stage,previous,source)
    strings = list(dict.fromkeys(r for _,a,b in cases for u in a+b
                                for r in regions(u[0]) if r not in whole))
    raw = json_bytes(dict(pairs={'regions':dict(rows=[dict(source=s,target=s) for s in strings])}))
    output.mkdir(parents=True,exist_ok=True)
    (output/'encoding.json').write_bytes(raw)
    print(stage,len(strings),'new region vectors',sha(raw))


def score(stage, previous, source, output, lex):
    cases,whole,audit = load_cases(stage,previous,source)
    data = json.loads((output/'encoding.json').read_bytes())
    expected = list(dict.fromkeys(r for _,a,b in cases for u in a+b
                                  for r in regions(u[0]) if r not in whole))
    if [r['source'] for r in data['pairs']['regions']['rows']] != expected or any(
            r['source'] != r['target'] for r in data['pairs']['regions']['rows']):
        raise ValueError('Region sequence does not match reconstructed roster')
    new,va = load_vectors(output,data,sha((output/'encoding.json').read_bytes()))
    vectors = dict(whole,**new)
    def unit(row,lang):
        text = row[0]
        rs = regions(text)
        v = np.stack([vectors[r] for r in rs])
        return dict(vector=whole[text] if text in whole else pooled(v,[len(r.split()) for r in rs]),
                    regions=v, terms=tokens(text,lang),
                    regionTerms=[tokens(r,lang) for r in rs])
    pairs = [(a,b) for a,b,*_ in lex.pairs]
    records=[]
    for key,a,b in cases:
        base,groups = features([unit(u,'ar') for u in a],[unit(u,'la') for u in b],pairs)
        gold = {(i,j) for i,u in enumerate(a) for j,v in enumerate(b) if u[1]&v[1]}
        records.append((key,a,b,gold,base,groups))
    return records,dict(audit,regionInputSha256=sha((output/'encoding.json').read_bytes()),
                       regionVectors=va,wholeVector='original full E5' if whole else 'word-weighted region pool')


def evaluate(cases, policy):
    totals, results = Counter(), {}
    for key,a,b,gold,base,groups in cases:
        out=propose(base,groups,policy)
        nums=dict(gold=len(gold),baselineCorrect=len(base&gold),baselineWrong=len(base-gold),
                  correct=len(out&gold),wrong=len(out-gold),gainedCorrect=len((out-base)&gold),
                  newWrong=len((out-base)-gold),lostCorrect=len((base-out)&gold))
        totals.update(nums)
        def refs(edges):
            return [[a[i][2],b[j][2]] for i,j in sorted(edges)]
        results[key]=dict(nums,addedCorrect=refs((out-base)&gold),addedWrong=refs((out-base)-gold))
    return dict(totals=dict(totals),cases=results)


def safe(row):
    return row['newWrong']==row['lostCorrect']==0


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('action',choices=('prepare','score'))
    parser.add_argument('stage',choices=STAGES)
    parser.add_argument('previous',type=Path)
    parser.add_argument('source',type=Path)
    parser.add_argument('output',type=Path)
    parser.add_argument('--frozen',type=Path)
    args=parser.parse_args()
    if args.stage!='development' and not args.frozen:
        parser.error('Qualification requires frozen development receipt')
    if args.stage=='development' and args.frozen:
        parser.error('Development cannot use a qualification receipt')
    if args.action=='prepare':
        prepare(args.stage,args.previous,args.source,args.output)
        return
    train,train_sha=read_stage(args.previous/'train','train')
    dev,dev_sha=read_stage(args.previous/'development','development')
    lex,la=train_lexicon(train,text_fingerprints(dev))
    if args.stage != 'development':
        test_cases,_,_=load_cases(args.stage,args.previous,args.source)
        texts={'pairs':{'qualification':{'rows':[
            {'source':u[0], 'target':u[0]} for _,a,b in test_cases for u in a+b]}}}
        if text_fingerprints(texts) & (text_fingerprints(train)|text_fingerprints(dev)):
            raise ValueError('Normalized qualification text overlaps training/development')
    c,audit=score(args.stage,args.previous,args.source,args.output,lex)
    identity=dict(trainSha256=train_sha,developmentSha256=dev_sha,lexicon=la,
                  scorerSha256=sha(Path(__file__).read_bytes()))
    if args.stage=='development':
        grid=[dict(policy=p,totals=evaluate(c,p)['totals']) for p in GRID]
        eligible=[r for r in grid if r['policy']['lexicalMinimum']>0
                  and safe(r['totals']) and r['totals']['gainedCorrect']>0]
        selected=max(eligible,key=lambda r:(r['totals']['gainedCorrect'],
                        r['policy']['lexicalMinimum'], r['policy']['requireAnchorLexical']))['policy'] if eligible else None
        # Same-model-only evidence is always diagnostic, not a promotion candidate.
        diagnostics=[r for r in grid if r['policy']['lexicalMinimum']==0 and safe(r['totals'])]
        diagnostic=max(diagnostics,key=lambda r:r['totals']['gainedCorrect'])['policy'] if diagnostics else None
        result=dict(identity=identity,audit=audit,selected=selected,diagnostic=diagnostic,grid=grid,
                    result=evaluate(c,selected),sameModelDiagnostic=evaluate(c,diagnostic))
    else:
        raw=args.frozen.read_bytes()
        frozen=json.loads(raw)
        if frozen['identity']!=identity:
            raise ValueError('Development identity differs; do not retune on qualification')
        result=dict(identity=identity,audit=audit,frozenSha256=sha(raw),selected=frozen['selected'],
                    diagnostic=frozen['diagnostic'],result=evaluate(c,frozen['selected']),
                    sameModelDiagnostic=evaluate(c,frozen['diagnostic']))
    (args.output/'receipt.json').write_text(json.dumps(result,ensure_ascii=False,indent=2)+'\n')
    print(args.stage,result['selected'],result['result']['totals'],
          'diagnostic',result['diagnostic'],result['sameModelDiagnostic']['totals'])


if __name__=='__main__':
    main()
