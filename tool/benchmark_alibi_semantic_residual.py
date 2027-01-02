"""Independent ALIBI semantic retrieval: frozen development, then new witnesses.

Local CPU ONNX only; no source text/model/vectors in receipts. Flat word-link
support is not sure span equivalence. Annotation-derived labels are withheld
from embedding and candidate generation. No reader or CI workflow changes.
"""
import argparse
from bisect import bisect_left
from collections import Counter, defaultdict
from hashlib import sha256
from itertools import product
import json
from pathlib import Path
import re
import time

import numpy as np

from benchmark_ces_lexical_residual import norm, require

REVISION = '4cb0097dfa1217623223382eb8de8bc716c507b7'
MODEL_REVISION = '761b726dd34fb83930e26aab4e9ac3899aa1fa78'
MODEL_PINS = {
    'tokenizer.json': '0b44a9d7b51c3c62626640cda0e2c2f70fdacdc25bbbd68038369d14ebdf4c39',
    'onnx/model_quantized.onnx': 'f80102d3f2a1229f387d3c81909990d8945513e347b0eab049f7de3c6f98c193',
}
WORKS = {
    'LaBarbeBleue_BlueBeard': ('LaBarbeBleue', 'BlueBeard'),
    'ChatBotte_MasterCat': ('ChatBotte', 'MasterCat'),
    'LaDerniereClasse_TheLastLesson': ('LaDerniereClasse', 'TheLastLesson'),
    'LAuberge_TheInn': ('LAuberge', 'TheInn'),
    'LaVision_TheVision': ('LaVision', 'TheVision'),
}
DEVELOPMENT = tuple(WORKS)[:2]
QUALIFICATION = tuple(WORKS)[2:]
# Pins are of the exact published derived flat files, not transcriptions here.
PINS = {
    'LaBarbeBleue_BlueBeard': ('b9e2a02b48e63e4d5356e03e94d01a6febaab074bc27baf78aae026c541cefdc', 'f0dba2a674a4bcc80b50e5c788ad30774c0e906933a6046fcb6ce8c34c5c8d4b', '65b7d4ca982a74957d29e409407940ad0a5effdc84d5fe7d2abd57fcdc9d0cdf'),
    'ChatBotte_MasterCat': ('40743a9fe0690631d279671862e0bbf1687a272feb3aa48ee041eb3fdb39013c', '0f802924609eefd7a542ff1d977d609a5665b213d9ae7ecdea2ead93fe2ae2ea', '518c83e307cf1863be1edb8593a555b5ef21a5cf4273960714f917f68c181bb8'),
    'LaDerniereClasse_TheLastLesson': ('f2435a5211318a6b612f57d2c0d8f5e9df1e755ff1c0b0107059fb7d26c66c98', 'b95699a90861107eff896424e9195738a99ad606c600f4d8da9f19c6cf238070', '2c291cd1166d0d56d1fd4d54ef3d0fbe1e5b03cf5f1f42115b17fb4f02cc5166'),
    'LAuberge_TheInn': ('8f7ad6f8769f096ec7525aa41886ddd42f4508620d094eeb64a7258cc7367e86', '26ac7dd07c388c1ef48b3b0259b1d43376a2472ae0e2b4b387b1bc58b155f37e', '3cc7f00a1e235ac2cd2220744c02200855316f8d0a38363a428a3b2a12f479c8'),
    'LaVision_TheVision': ('a6e718634ba78a5a5660ffc37c24bbe8bebce267af76b1304be167deb2a16db8', '695c1230e5a151105f776647db3cbfd75584d1cbe0099629c5871245110a2bf8', '92a29c7059b5cffa0166f14e260413c4aae0a9c48a825f554cb539cbf2f904a2'),
}
# Fixed comparator: strict mutual nearest, raw floor, margin in both directions,
# and a within-parent monotone reciprocal chain as a whole-parent null check.
BASE = (.76, .01, .15)
GRANULARITIES = ('chunk', 'short')
# (maximum source/target anchor gap, max fractional position discrepancy,
#  cosine floor, max global raw-score deficit, adjusted-score margin)
GRID = tuple(product((4, 8, 24, 48), (.15, .30), (.72, .76, .80, .84),
                     (.02, .05, .08), (.005, .015)))


def digest(raw):
    return sha256(raw).hexdigest()


def rows(raw):
    out = []
    for i, line in enumerate(raw.decode('utf-8').splitlines()):
        pair = line.split('\t', 1)
        require(len(pair) == 2 and pair[0] == str(i), 'Missing or repeated row ID')
        out.append(pair[1].split())
    return out


def load_work(root, work):
    files = [f'{s}_sents.txt' for s in WORKS[work]] + [f'ali_w2w_{work}.txt']
    raw = [(root / 'ali' / work / f).read_bytes() for f in files]
    require(tuple(map(digest, raw)) == PINS[work], 'Source fingerprint differs: '+work)
    a, b, pairs = map(rows, raw)
    require(len(a) == len(b) == len(pairs) and all(a) and all(b), 'Invalid flat rows')
    links = []
    for i, row in enumerate(pairs):
        edges = {}
        for value in row:
            match = re.fullmatch(r'(\d+)([-p])(\d+)', value)
            require(match is not None, 'Invalid word link')
            x, k, y = match.groups(); x, y = int(x), int(y)
            require(x < len(a[i]) and y < len(b[i]), 'Out-of-range word link')
            require((x, y) not in edges, 'Duplicate word link')
            edges[x, y] = k
        links.append(edges)
    return (a, b), links, {f'{work}/{f}': dict(sha256=digest(r), bytes=len(r)) for f, r in zip(files, raw)}


def split_short(tokens, limit=8):
    """Independent token-count cuts (not gold-induced span boundaries)."""
    return [tuple(range(i, min(i+limit, len(tokens)))) for i in range(0, len(tokens), limit)]


def make_panel(docs, word_links, granularity):
    # Chunk rows supplied by corpus; short blocks cut separately on each side.
    texts = [[], []]
    maps = [[], []]
    owners = [[], []]
    for d, side in enumerate(docs):
        for row, tokens in enumerate(side):
            cuts = [tuple(range(len(tokens)))] if granularity == 'chunk' else split_short(tokens)
            index = {}
            for cut in cuts:
                for t in cut:
                    index[t] = len(texts[d])
                texts[d].append(' '.join(tokens[t] for t in cut))
                owners[d].append(row)
            maps[d].append(index)
    projected = defaultdict(set)
    for row, edges in enumerate(word_links):
        for (i, j), certainty in edges.items():
            projected[maps[0][row][i], maps[1][row][j]].add(certainty)
    to = defaultdict(set); fr = defaultdict(set)
    for i, j in projected:
        to[i].add(j); fr[j].add(i)
    # A closed projected pair has no word link crossing either block boundary
    # and at least one sure word edge. Possible-only or partial is unknown.
    # No-link blocks are unknown, not annotated omissions. Chunk correspondence
    # instead follows the provided aligned row, even across null subsegments.
    gold = ({(i, i) for i in range(len(docs[0]))} if granularity == 'chunk' else
            {(i, j) for (i, j), certainty in projected.items()
             if '-' in certainty and to[i] == {j} and fr[j] == {i}})
    return dict(texts=texts, gold=gold, projected=set(projected),
                linked=(set(to), set(fr)), owners=owners)


def outcome(panel, direction, i, work, j, source, granularity):
    if work != source:
        return 'wrong'
    pair = (i, j) if direction == 0 else (j, i)
    if pair in panel['gold']:
        return 'correct'
    if granularity == 'short' and (pair in panel['projected'] or
            pair[0] not in panel['linked'][0] or pair[1] not in panel['linked'][1]):
        return 'unknown'
    return 'wrong'


def encode(strings, model, batch=24, threads=2):
    # Lazy optional dependencies: tests and offline scoring need only NumPy.
    import onnxruntime as ort
    from tokenizers import Tokenizer
    for p, h in MODEL_PINS.items():
        require(digest((model/p).read_bytes()) == h, 'Model fingerprint differs: '+p)
    tokenizer = Tokenizer.from_file(str(model/'tokenizer.json'))
    tokenizer.enable_padding(pad_id=1, pad_token='<pad>')
    so = ort.SessionOptions(); so.intra_op_num_threads = threads; so.inter_op_num_threads = 1
    session = ort.InferenceSession(str(model/'onnx/model_quantized.onnx'), sess_options=so,
                                   providers=['CPUExecutionProvider'])
    vectors = []; max_tokens = 0
    for lo in range(0, len(strings), batch):
        enc = tokenizer.encode_batch(['passage: '+s for s in strings[lo:lo+batch]])
        ids = np.asarray([e.ids for e in enc], dtype=np.int64)
        mask = np.asarray([e.attention_mask for e in enc], dtype=np.int64)
        max_tokens = max(max_tokens, int(mask.sum(axis=1).max()))
        require(max_tokens <= 512, 'Input exceeds model context; no truncation')
        output = session.run(['last_hidden_state'], dict(input_ids=ids, attention_mask=mask,
                             token_type_ids=np.zeros_like(ids)))[0]
        vec = (output * mask[:, :, None]).sum(axis=1) / mask.sum(axis=1)[:, None]
        vectors.append(vec / np.linalg.norm(vec, axis=1)[:, None])
    a = np.asarray(np.concatenate(vectors), dtype=np.float64)
    require(a.shape == (len(strings),384) and np.isfinite(a).all(), 'Bad model output')
    return a, dict(count=len(strings), maxTokens=max_tokens, runtime=ort.__version__,
                   inputSha256=digest(json.dumps(strings, ensure_ascii=False,separators=(',',':')).encode()),
                   vectorSha256=digest(a.astype('<f8').tobytes()))


def winners(scores):
    i = np.arange(len(scores)); j = scores.argmax(axis=1)
    best = scores[i, j]
    copy = scores.copy(); copy[i, j] = -np.inf
    return j, best, best - copy.max(axis=1)


def strict(scores, floor, margin):
    a, av, am = winners(scores); b, bv, bm = winners(scores.T)
    return {(i, int(j)) for i, j in enumerate(a) if b[j] == i and av[i] >= floor
            and am[i] > 0 and bm[j] > 0 and min(am[i], bm[j]) >= margin}


def chain_fraction(scores):
    tails = []
    for _, j in sorted(strict(scores, -1, 0)):
        at = bisect_left(tails, j)
        if at == len(tails): tails.append(j)
        else: tails[at] = j
    return len(tails)/len(scores)


def proposal_features(scores, parents, base):
    """Geometry re-ranking only inside adjacent same-parent anchor brackets.

    All bracket pairs compete before endpoint/duplicate veto. Strong global
    scores are still needed; no forcing a link in an empty/weak interval.
    """
    best_a = scores.max(axis=1); best_b = scores.max(axis=0)
    candidates = []
    for lo, hi in parents:
        anchors = sorted((i,j) for i,j in base if lo <= j < hi)
        for (i0,j0),(i1,j1) in zip(anchors, anchors[1:]):
            ds,dt = i1-i0,j1-j0
            if not (2 <= ds <= 48 and 2 <= dt <= 48 and .5 <= dt/ds <= 2):
                continue
            si = np.arange(i0+1, i1); tj = np.arange(j0+1, j1)
            raw = scores[np.ix_(si,tj)]
            distance = abs((si[:,None]-i0)/ds - (tj[None,:]-j0)/dt)
            adjusted = raw - .20*distance
            ax, _, am = winners(adjusted); bx,_,bm = winners(adjusted.T)
            for k, l in enumerate(ax):
                if bx[l] != k or am[k] <= 0 or bm[l] <= 0:
                    continue
                i,j=int(si[k]),int(tj[l])
                candidates.append((i,j,max(ds,dt),float(distance[k,l]),float(raw[k,l]),
                                   max(float(best_a[i]-raw[k,l]),float(best_b[j]-raw[k,l])),
                                   min(float(am[k]),float(bm[l]))))
    # Cross-parent anchored rectangles can compete for a source. Do not retain
    # either proposal in a collision; no second-choice rematching.
    return candidates


def proposed(features, base, veto, policy):
    if policy is None: return set()
    span, distance, floor, deficit, margin = policy
    items = [(i,j) for i,j,s,d,r,f,m in features if s<=span and d<=distance
             and r>=floor and f<=deficit and m>=margin]
    a=Counter(i for i,j in items); b=Counter(j for i,j in items)
    used_a={i for i,j in base}; used_b={j for i,j in base}
    return {(i,j) for i,j in items if a[i]==b[j]==1 and i not in used_a and
            j not in used_b and i not in veto[0] and j not in veto[1]}


def cases(panels, vectors, queries, roster, granularity, seen):
    for work in queries:
        panel=panels[work]
        for d in (0,1):
            x=vectors[work][d]
            for scenario, pool in [('intact',[work]), ('mixed',list(roster)),
                                   ('absent',[w for w in roster if w!=work])]:
                if not pool: continue
                y=np.concatenate([vectors[w][1-d] for w in pool]); labels=[]; parents=[]
                for w in pool:
                    p=len(labels); labels.extend((w,j) for j in range(len(vectors[w][1-d]))); parents.append((p,len(labels)))
                scores=x@y.T
                f,margin,parent=BASE
                supports=[chain_fraction(scores[:,lo:hi]) for lo,hi in parents]
                base={(i,j) for i,j in strict(scores,f,margin) if any(lo<=j<hi and s>=parent
                      for (lo,hi),s in zip(parents,supports))}
                feats=proposal_features(scores,parents,base)
                xt=[norm(s) for s in panel['texts'][d]]
                yt=[norm(panels[w]['texts'][1-d][j]) for w,j in labels]
                ca,cb=Counter(xt),Counter(yt)
                veto=({i for i,s in enumerate(xt) if ca[s]>1 or s in seen},
                      {j for j,s in enumerate(yt) if cb[s]>1 or s in seen})
                adjudicate=lambda i,j:outcome(panel,d,i,*labels[j],work,granularity)
                # Store adjudication only after score generation.
                gold_count=len(panel['gold']) if scenario!='absent' else 0
                yield dict(work=work, direction=d, scenario=scenario, gold=gold_count,
                           base=base, features=feats, veto=veto,
                           outcomes={(i,j):adjudicate(i,j) for i,j in base | {(i,j) for i,j,*_ in feats}},
                           labels=labels, parentSupport=supports)


def report(cases, policy):
    out=[]; unique=set()
    for c in cases:
        additions=proposed(c['features'],c['base'],c['veto'],policy)
        before=Counter(c['outcomes'][e] for e in c['base'])
        changed={k:[] for k in ('correct','wrong','unknown')}
        for i,j in sorted(additions):
            state=c['outcomes'][i,j]; w,k=c['labels'][j]
            changed[state].append([i,w,k])
            if state=='correct': unique.add((c['work'],i,k) if c['direction']==0 else (c['work'],k,i))
        out.append(dict(work=c['work'],direction=c['direction'],scenario=c['scenario'],gold=c['gold'],
                        **{f'baseline{k.title()}':before[k] for k in changed},
                        newCorrect=changed['correct'],newWrong=changed['wrong'],newUnknown=changed['unknown'],lostCorrect=[]))
    t={k:sum(r[k] for r in out) for k in ('gold','baselineCorrect','baselineWrong','baselineUnknown')}
    t.update({k:sum(len(r[k]) for r in out) for k in ('newCorrect','newWrong','newUnknown','lostCorrect')})
    t['uniqueCorrect']=len(unique); t['safe']=not any(t[k] for k in ('newWrong','newUnknown','lostCorrect'))
    return dict(totals=t,cases=out)


def select(cases):
    grid=[]
    for p in GRID:
        t=report(cases,p)['totals']; grid.append(dict(policy=p,totals=t))
    safe=[r for r in grid if r['totals']['safe'] and r['totals']['newCorrect']]
    best=max(safe,key=lambda r:(r['totals']['uniqueCorrect'],r['totals']['newCorrect'],
        -r['policy'][0],-r['policy'][1],r['policy'][2],-r['policy'][3],r['policy'][4])) if safe else None
    return best['policy'] if best else None,grid


def stage(args):
    mode=args.stage; works=DEVELOPMENT if mode=='development' else DEVELOPMENT+QUALIFICATION
    records={w:load_work(args.source,w) for w in works}
    result=dict(revision=REVISION,modelRevision=MODEL_REVISION,modelPins=MODEL_PINS,
                baseline=BASE,stage=mode,sourcePins={w:records[w][2] for w in works},results={})
    frozen=None
    if mode=='qualification':
        raw=args.frozen.read_bytes(); frozen=json.loads(raw)
        require(frozen['stage']=='development' and frozen['modelPins']==MODEL_PINS and
                frozen['revision']==REVISION and tuple(frozen['baseline'])==BASE, 'Bad frozen development receipt')
        result['frozenSha256']=digest(raw)
    # Encode each stage's text sequence once, across both granularities.
    panels={g:{w:make_panel(*records[w][:2],g) for w in works} for g in GRANULARITIES}
    strings=list(dict.fromkeys(s for g in GRANULARITIES for w in works for side in panels[g][w]['texts'] for s in side))
    start=time.monotonic(); vec,audit=encode(strings,args.model,threads=args.threads); audit['seconds']=round(time.monotonic()-start,2)
    result['encoding']=audit
    ix={s:i for i,s in enumerate(strings)}
    for g in GRANULARITIES:
        p=panels[g]; vs={w:[vec[[ix[s] for s in side]] for side in p[w]['texts']] for w in works}
        # Only qualification additions are vetoed for exact overlap with dev
        # texts. Decoy candidates can be reused; they never become positives.
        seen={norm(s) for w in DEVELOPMENT for side in p[w]['texts'] for s in side} if frozen else set()
        rows=list(cases(p,vs,QUALIFICATION if frozen else DEVELOPMENT,works,g,seen))
        policy,grid=(frozen['results'][g]['selected'],None) if frozen else select(rows)
        result['results'][g]=dict(selected=policy,grid=grid,report=report(rows,policy),
                    units={w:list(map(len,p[w]['texts'])) for w in works},
                    referencePairs={w:len(p[w]['gold']) for w in works},
                    projectedPairs={w:len(p[w]['projected']) for w in works})
    print(json.dumps(result,indent=2,ensure_ascii=False))


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('stage',choices=('development','qualification'))
    parser.add_argument('source',type=Path); parser.add_argument('model',type=Path)
    parser.add_argument('--frozen',type=Path); parser.add_argument('--threads',type=int,default=2)
    args=parser.parse_args(); require(args.stage!='qualification' or args.frozen is not None,'Freeze development first')
    stage(args)


if __name__=='__main__': main()
