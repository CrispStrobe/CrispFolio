"""Frozen open-set rejection and natural CES group benchmark (local evidence).

No work labels or CES links are given to the embedding model. Work membership
only defines candidate pools, context windows, and independent adjudication.
The reader is unchanged; this is not calibrated word/sentence accuracy in GRC.
"""
import argparse
from bisect import bisect_left
from collections import Counter
import hashlib
from itertools import product
import json
from pathlib import Path

import numpy as np

from prepare_natural_boundary_gold import DECOY
from semantic_span_gold_eval import require

MODEL_SHA = '0a34067a40f25d3149b36885faa62bee0e5284d0f9edc102acfc00e115d953e8'
LANGS = ('en', 'fr')
# Nearest neighbour and reciprocal baseline are reported separately. The
# focused negative controls are Jane/Emma (domestic/social fiction) and
# Voyage/Vingt Mille (Verne scientific adventure); Hugo/Vingt (sea fiction).
FOCUSED_DECOY = {
    'Emma': 'JaneEyre', 'LesTravailleursDeLaMer': DECOY,
    'VoyageAuCentreDeLaTerre': DECOY, 'AlicesAdventuresInWonderland': 'VoyageAuCentreDeLaTerre',
}


def load(directory):
    blob = (directory / 'inputs.json').read_bytes()
    data = json.loads(blob)
    gold = json.loads((directory / 'gold.json').read_bytes())
    require(hashlib.sha256(blob).hexdigest() == gold['inputs_sha256'], 'Gold/input mismatch')
    strings = list(dict.fromkeys(row[side] for panel in data['pairs'].values()
                                 for row in panel['rows'] for side in ('source', 'target')))
    raw = (directory / 'vectors.jsonl').read_bytes()
    header, *rows = [json.loads(line) for line in raw.splitlines()]
    seq = json.dumps(strings, ensure_ascii=False, separators=(',', ':')).encode()
    require(header == dict(format='crispfolio-semantic-diagnostic-v1', inputSha256=gold['inputs_sha256'],
                           modelSha256=MODEL_SHA, prompt='passage: ', count=len(strings),
                           sequenceSha256=hashlib.sha256(seq).hexdigest()), 'Vector provenance mismatch')
    require(len(rows) == len(strings), 'Incomplete vector cache')
    for i, row in enumerate(rows):
        require(row['index'] == i and row['truncated'] is False, 'Invalid/truncated vector')
    vectors = np.array([r['vector'] for r in rows], dtype=np.float64)
    require(vectors.ndim == 2 and vectors.shape[1] == 384 and np.isfinite(vectors).all(), 'Invalid vectors')
    norms = np.linalg.norm(vectors, axis=1)
    require(np.all(norms > 0), 'Zero vector')
    indices = {s: i for i, s in enumerate(strings)}
    panels = {key: (vectors / norms[:, None])[[indices[r['source']] for r in panel['rows']]]
              for key, panel in data['pairs'].items()}
    return panels, gold['works'], hashlib.sha256(raw).hexdigest()


def truth(groups, src):
    mapping = {}
    for g in groups:
        for i in g['units'][src]:
            mapping[i] = (g['status'], frozenset(g['units'][1-src]))
    return mapping


def parent_support(scores):
    """Fraction of source units in a monotone within-candidate reciprocal chain.

    Competing editions are scored independently, without known work IDs.
    Repetitions/ties do not supply parent support. A chain may cross gaps.
    """
    forward = scores.argmax(axis=1)
    reverse = scores.argmax(axis=0)
    tails = []
    for i, j in enumerate(forward):
        if reverse[j] != i or np.count_nonzero(scores[i] == scores[i, j]) != 1 or np.count_nonzero(scores[:, j] == scores[i, j]) != 1:
            continue
        at = bisect_left(tails, j)
        if at == len(tails):
            tails.append(j)
        else:
            tails[at] = j
    return len(tails)/len(scores)


def candidates(panels, work, direction, roster, labels, scenario):
    """Label-free top candidates, including context support across sentences.

    Source context is at most two neighbouring sentences each side. A support
    must point to the same target work, lie within five target units, and
    preserve order; exact work identity is NOT used in the gate.
    """
    src, dst = LANGS[direction], LANGS[1-direction]
    x = panels[f'{work}:{src}']
    pool = [(w, j) for w in roster for j in range(len(panels[f'{w}:{dst}']))]
    require(len(pool) >= 2, 'Insufficient negatives')
    y = np.concatenate([panels[f'{w}:{dst}'] for w in roster])
    scores = x @ y.T
    parent = {}
    offset = 0
    for w in roster:
        length = len(panels[f'{w}:{dst}'])
        parent[w] = parent_support(scores[:, offset:offset+length])
        offset += length
    rank = np.argsort(-scores, axis=1, kind='stable')[:, :2]
    # Reciprocity inside query document; no planted correspondence labels.
    rev = scores.argmax(axis=0)
    out = []
    for i, (best, runner) in enumerate(rank):
        w, j = pool[best]
        alternatives = [scores[i, k] for k, (other, _) in enumerate(pool) if other != w]
        contrast = float(scores[i, best] - max(alternatives)) if alternatives else None
        support = 0
        for ni in range(max(0, i-2), min(len(x), i+3)):
            if ni == i:
                continue
            nw, nj = pool[rank[ni, 0]]
            if nw == w and 0 < (nj-j if ni > i else j-nj) <= 5:
                support += 1
        status, targets = labels[i]
        if scenario != 'present':
            outcome = 'parent_absent'
        elif w != work:
            outcome = 'cross_work'
        elif status in ('unknown', 'partial'):
            outcome = 'unknown'
        elif status == 'absent':
            outcome = 'natural_absent'
        elif j in targets:
            outcome = 'compatible'
        else:
            outcome = 'wrong_boundary'
        out.append(dict(work=work, direction=direction, scenario=scenario, source=i,
                        target_work=w, target=j, outcome=outcome, score=float(scores[i, best]),
                        margin=float(scores[i, best]-scores[i, runner]),
                        contrast=contrast, reciprocal=bool(rev[best] == i), support=support, parent=parent[w]))
    return out


def observations(panels, gold, split, window_size=None):
    query = [w for w, g in gold.items() if g['split'] == split]
    # Dev never sees fresh held-out texts. Held-out query works/translators are
    # unseen, but the decoy candidate pool intentionally includes seen works.
    allowed = ('development',) if split == 'development' else ('development','qualification') if split == 'qualification' else ('development','qualification','confirmation')
    universe = [w for w, g in gold.items() if g['split'] in allowed] + [DECOY]
    result = []
    for work in query:
        for direction in (0, 1):
            roster = [w for w in universe if f'{w}:{LANGS[1-direction]}' in panels]
            labels = truth(gold[work]['groups'], direction)
            src_key=f'{work}:{LANGS[direction]}'
            step=window_size or len(panels[src_key])
            for lo in range(0,len(panels[src_key]),step):
                window=dict(panels)
                window[src_key]=panels[src_key][lo:lo+step]
                local={i:labels[lo+i] for i in range(len(window[src_key]))}
                result += candidates(window, work, direction, roster, local, 'present')
                result += candidates(window, work, direction, [w for w in roster if w != work], local, 'missing_work')
                decoy = FOCUSED_DECOY.get(work)
                if decoy in roster:
                    result += candidates(window, work, direction, [decoy], local, 'focused_decoy')
    return result


def accepts(row, policy):
    raw, margin, contrast, support, reciprocal, parent = policy
    return (row['score'] >= raw and row['margin'] >= margin and
            (row['contrast'] is None or row['contrast'] >= contrast) and
            row['support'] >= support and row['parent'] >= parent and (not reciprocal or row['reciprocal']))


def count(rows, pred):
    return dict(sorted(Counter(f"{r['scenario']}:{r['outcome']}" for r in rows if pred(r)).items()))


def select_gate(rows):
    # Reject only: any loss of a development compatible edge (including a
    # possible multi-unit edge) is unsafe. No threshold uses held-out data.
    grid = product((0., .76, .79, .82, .85, .88, .91), (0., .005, .01, .02, .04),
                   (0., .005, .01, .02), (0, 1, 2), (False, True), (0., .06, .10, .15, .20, .25, .30, .40))
    best = None
    for p in grid:
        if any(r['outcome'] == 'compatible' and not accepts(r, p) for r in rows):
            continue
        reduced = sum(r['outcome'] not in ('compatible', 'unknown') and not accepts(r, p) for r in rows)
        # Prefer fewer discarded unknowns, then fixed grid order on ties.
        unknown = sum(r['outcome'] == 'unknown' and not accepts(r, p) for r in rows)
        rank = (reduced, -unknown)
        if best is None or rank > best[0]:
            best = rank, p
    return best[1]


def gate_report(rows, policy):
    return dict(nearest=count(rows, lambda r: True), reciprocal=count(rows, lambda r: r['reciprocal']),
                gated=count(rows, lambda r: accepts(r, policy)),
                lost_compatible=sum(r['outcome'] == 'compatible' and not accepts(r, policy) for r in rows),
                new_wrong=0)


def select_parent_fallback(rows):
    """Follow-up ablation after first qualification. Fit dev only, then freeze.

    Parent-only rejects whole-decoy works; reliable reciprocal sentence
    evidence may rescue isolated valid matches outside coherent neighbours.
    """
    def rank(pred):
        if any(r['outcome'] == 'compatible' and not pred(r) for r in rows):
            return -1
        return sum(r['outcome'] not in ('compatible','unknown') and not pred(r) for r in rows)
    parent = max((0.,.06,.10,.15,.20,.25,.30,.40), key=lambda t: rank(lambda r: r['parent'] >= t))
    def score(m):
        return rank(lambda r: fallback_accepts(r, parent, m))
    options = (0.,.005,.01,.02,.03,.04)
    margin = max(options, key=score)
    return parent, margin if score(margin) >= 0 else None


def fallback_accepts(row, parent, margin):
    return row['parent'] >= parent and (margin is None or row['support'] >= 1 or
                                         row['reciprocal'] and row['margin'] >= margin)


def fallback_report(rows, policy):
    parent, margin = policy
    return dict(parent_only=count(rows, lambda r: r['parent'] >= parent),
                parent_lost=sum(r['outcome']=='compatible' and r['parent']<parent for r in rows),
                fallback=count(rows, lambda r: fallback_accepts(r,parent,margin)),
                fallback_lost=sum(r['outcome']=='compatible' and not fallback_accepts(r,parent,margin) for r in rows))


def span_scores(x, y, limit):
    def spans(a):
        result = {}
        for n in range(1, min(len(a), limit)+1):
            b = sum(a[i:len(a)-n+i+1] for i in range(n))
            result[n] = b / np.maximum(np.linalg.norm(b, axis=1)[:, None], 1e-12)
        return result
    a, b = spans(x), spans(y)
    return {(n, m): av @ bv.T for n, av in a.items() for m, bv in b.items()}


def align(scores, n, m, threshold, penalty, limit):
    """Ordered non-overlapping spans, zero reward for omissions; gaps win ties.

    Centroids of independently encoded sentences are an approximation, not
    full-span model encodings. No CES group size or positional anchor is used.
    """
    dp = np.zeros((n+1, m+1))
    back = {}
    for i in range(n+1):
        for j in range(m+1):
            if i+j == 0:
                continue
            choices = [(dp[i-1, j], i-1, j, False)] if i else []
            if j:
                choices.append((dp[i, j-1], i, j-1, False))
            best = max(choices, key=lambda a: a[0])
            for a in range(1, min(i, limit)+1):
                for b in range(1, min(j, limit)+1):
                    # No reward purely for extending the group; balance
                    # positive evidence against an explicit split/merge cost.
                    value = (float(scores[a,b][i-a, j-b])-threshold)*(a+b)/2 - penalty*(a+b-2)
                    candidate = dp[i-a,j-b]+value
                    if value > 0 and candidate > best[0]+1e-12:
                        best = (candidate, i-a, j-b, True)
            dp[i,j] = best[0]
            back[i,j] = best[1:]
    out = []
    i,j = n,m
    while i or j:
        pi,pj,match = back[i,j]
        if match:
            out.append((tuple(range(pi,i)), tuple(range(pj,j))))
        i,j = pi,pj
    return out[::-1]


def evaluate_groups(groups, predictions):
    covered = {tuple(tuple(s) for s in g['units']) for g in groups if g['status'] == 'covered'}
    uncertain = [set(), set()]
    absent = [set(), set()]
    for g in groups:
        for side, ids in enumerate(g['units']):
            if g['status'] in ('unknown', 'partial'):
                uncertain[side].update(ids)
            if g['status'] == 'absent':
                absent[side].update(ids)
    def edges(gs):
        return {(i,j) for a,b in gs for i in a for j in b}
    expected = edges(covered)
    evaluable = {p for p in predictions if all(not uncertain[s].intersection(p[s]) for s in (0,1))}
    actual = {(i,j) for i,j in edges(predictions) if i not in uncertain[0] and j not in uncertain[1]}
    return dict(exact=len(evaluable & covered), expected=len(covered), predicted=len(evaluable),
                exact_multi=sum(len(a)!=1 or len(b)!=1 for a,b in evaluable & covered),
                expected_multi=sum(len(a)!=1 or len(b)!=1 for a,b in covered),
                uncertain=len(predictions)-len(evaluable), correct_edges=actual & expected,
                wrong_edges=actual-expected,
                absent_units=len({i for i,j in actual if i in absent[0]})+len({j for i,j in actual if j in absent[1]}))


def group_rank(runs):
    exact = sum(r['exact'] for r in runs)
    denom = sum(r['expected']+r['predicted'] for r in runs)
    return 2*exact/denom if denom else 0


def extend_baseline(sim, base, floor, margin):
    """Conservative 1:2/2:1 additions, never drop or replace an old edge.

    Each extra unit is currently unclaimed and must independently prefer
    the old opposite unit over every alternative in the work. Competing
    claims to the same free unit, and distinct proposals for one anchor,
    abstain rather than manufacture a Cartesian many-to-many group.
    """
    occupied = [set(i for a,b in base for i in a), set(j for a,b in base for j in b)]
    claims = []
    for index,(a,b) in enumerate(base):
        if len(a)!=1 or len(b)!=1:
            continue
        for side, (ids, other, matrix) in enumerate(((a,b,sim),(b,a,sim.T))):
            for i in (ids[0]-1,ids[0]+1):
                if i < 0 or i >= len(matrix) or i in occupied[side]:
                    continue
                scores=matrix[i]
                j=other[0]
                runner=max(np.delete(scores,j), default=-1.)
                if scores[j]>=floor and scores[j]>runner and scores[j]-runner>=margin:
                    claims.append((index,side,i))
    anchors=Counter(c[0] for c in claims)
    units=Counter(c[1:] for c in claims)
    additions={index:(side,i) for index,side,i in claims if anchors[index]==1 and units[side,i]==1}
    out=[]
    for index,(a,b) in enumerate(base):
        if index in additions:
            side,i=additions[index]
            if side==0:
                a=tuple(sorted((*a,i)))
            else:
                b=tuple(sorted((*b,i)))
        out.append((a,b))
    return out


def boundary_report(panels, gold):
    scores = {w: span_scores(panels[f'{w}:en'], panels[f'{w}:fr'], 4) for w in gold}
    def run(split, p):
        threshold, penalty, limit = p
        return {w: evaluate_groups(g['groups'], align(scores[w], len(panels[f'{w}:en']),
                                                       len(panels[f'{w}:fr']), threshold, penalty, limit))
                for w,g in gold.items() if g['split'] == split}
    # Calibrate the 1:1 baseline and span method on the same development
    # split. Threshold selection maximizes exact group F1, not edge counts.
    thresholds = (.74,.78,.82,.86,.90,.92)
    baseline = max(((t,0.,1) for t in thresholds), key=lambda p: group_rank(run('development', p).values()))
    span = max(product(thresholds, (.015,.035,.055,.075), (3,4)),
               key=lambda p: group_rank(run('development', p).values()))
    def baseline_predictions(w):
        return align(scores[w], len(panels[f'{w}:en']),len(panels[f'{w}:fr']),*baseline)
    dev_base = run('development',baseline)
    def extension(split,p):
        return {w:evaluate_groups(g['groups'],extend_baseline(scores[w][1,1],baseline_predictions(w),*p))
                for w,g in gold.items() if g['split']==split}
    def extension_rank(p):
        runs=extension('development',p)
        if any(r['wrong_edges']-dev_base[w]['wrong_edges'] or dev_base[w]['correct_edges']-r['correct_edges'] for w,r in runs.items()):
            return (-1,-1)
        return (sum(r['exact_multi'] for r in runs.values()),sum(len(r['correct_edges']) for r in runs.values()))
    safe=max(product((.76,.80,.84,.88,.90,.92,.95,1.01),(0.,.005,.01,.02,.04,.06)),key=extension_rank)
    out = dict(baseline_policy=baseline, span_policy=span, conservative_extension_policy=safe)
    for split in ('development','qualification','confirmation'):
        if not any(g['split']==split for g in gold.values()):
            continue
        old, new = run(split,baseline), run(split,span)
        extended = extension(split,safe)
        rows = {}
        for w in old:
            a,b = old[w],new[w]
            rows[w] = dict(new_wrong=len(b['wrong_edges']-a['wrong_edges']),
                           lost_compatible=len(a['correct_edges']-b['correct_edges']),
                           extension_new_wrong=len(extended[w]['wrong_edges']-a['wrong_edges']),
                           extension_lost_compatible=len(a['correct_edges']-extended[w]['correct_edges']))
            for label,r in (('baseline',a),('span',b),('extension',extended[w])):
                rows[w][label] = {k: len(v) if isinstance(v,set) else v for k,v in r.items()}
        out[split] = rows
    return out


def main(directory, confirmation=None):
    panels,gold,vector_sha = load(directory)
    if confirmation is not None:
        fresh, fresh_gold, fresh_sha = load(confirmation)
        require(not set(fresh).intersection(panels) and not set(fresh_gold).intersection(gold), 'Overlapping confirmation corpus')
        panels.update(fresh)
        gold.update(fresh_gold)
    else:
        fresh_sha = None
    dev = observations(panels,gold,'development')
    policy = select_gate(dev)
    qualification = observations(panels,gold,'qualification')
    fallback = select_parent_fallback(dev)
    result = dict(vector_sha256=vector_sha, confirmation_vector_sha256=fresh_sha, gate_policy=policy, fallback_policy=fallback,
                  fallback_development=fallback_report(dev,fallback), fallback_qualification=fallback_report(qualification,fallback),
                  development=gate_report(dev,policy), qualification=gate_report(qualification,policy),
                  per_work={w:gate_report([r for r in qualification if r['work']==w],policy)
                            for w,g in gold.items() if g['split']=='qualification'},
                  boundaries=boundary_report(panels,gold))
    if confirmation is not None:
        fresh = observations(panels,gold,'confirmation')
        result['confirmation'] = gate_report(fresh,policy)
        result['fallback_confirmation'] = fallback_report(fresh,fallback)
    # Stress test frozen long-parent policies in non-overlapping 16-unit
    # query windows, without shrinking the competing target documents.
    result['short_parent_16'] = {split:fallback_report(observations(panels,gold,split,16),fallback)
                                 for split in ('qualification','confirmation')
                                 if any(g['split']==split for g in gold.values())}
    print(json.dumps(result, indent=2))


if __name__ == '__main__':
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument('directory',type=Path)
    parser.add_argument('--confirmation',type=Path)
    args=parser.parse_args()
    main(args.directory,args.confirmation)
