"""Predeclared reject-only audit on the CES independent-window baseline.

No candidate replacements, no changes to the previously admitted additions,
and no labels in the veto. This is a replay, not independent qualification.
"""
from collections import Counter, defaultdict
import json
import numpy as np

from benchmark_alibi_semantic_residual import strict
from benchmark_alibi_leaf_corroboration import parent_ranges
from semantic_parent_evidence import order_evidence

POLICY = dict(coverage=.10, orderTail=.05, miniFloor=.25, miniDeficit=.10,
              minimumValidOtherUnits=4)


def ordered_without_endpoint(matrix, i, j, valid_x, valid_y):
    # Compute reciprocal anchors without using the tested endpoint or any
    # invalid vector. Keep original positions and the entire parent size.
    scores = np.where(valid_x[:, None] & valid_y[None, :], matrix, -2.)
    edges = {(a,b) for a,b in strict(scores,-1.,0.)
             if a != i and b != j and valid_x[a] and valid_y[b]}
    coverage, _, tail, _ = order_evidence(edges, *matrix.shape)
    return coverage >= POLICY['coverage'] and tail <= POLICY['orderTail']


def veto(raw, context, mini, valid, labels, baseline):
    """Return a subset to reject; parent IDs only partition opaque labels."""
    xr,yr,xc,yc,xm,ym = valid
    out = set()
    for lo,hi in parent_ranges(labels):
        for i,j in sorted(baseline):
            if not lo <= j < hi:
                continue
            # Missing/overlength evidence and too-short parents are abstentions.
            if not (xr[i] and yr[j] and xc[i] and yc[j] and xm[i] and ym[j]):
                continue
            if (np.count_nonzero(xr & xc & xm)-1 < POLICY['minimumValidOtherUnits']
                or np.count_nonzero((yr & yc & ym)[lo:hi])-1 < POLICY['minimumValidOtherUnits']):
                continue
            local = j-lo
            if any(ordered_without_endpoint(mat[:,lo:hi],i,local,x,y[lo:hi])
                   for mat,x,y in ((raw,xr,yr),(context,xc,yc),(mini,xm,ym))):
                continue
            score = float(mini[i,j])
            deficit = max(float(mini[i,ym].max()-score),
                          float(mini[xm,j].max()-score))
            if score < POLICY['miniFloor'] or deficit > POLICY['miniDeficit']+1e-12:
                out.add((i,j))
    return out


def verify_replay(actual, expected):
    actual=json.loads(json.dumps(actual))
    # Match exact scenario changes and every baseline count, not just totals.
    for key in ('revision','sourcePins','coverage','windowWidth','samplePeriod',
                'guardSha256','rescueSha256','guardPolicy','rescuePolicy',
                'originalPolicy','report','readerPromotion'):
        if key not in actual or key not in expected or actual[key] != expected[key]:
            raise ValueError(f'Prior receipt replay mismatch: {key}')
    for model in ('e5','minilm'):
        for key in ('inputSha256','vectorSha256'):
            a=actual['encodings'][model]; b=expected['encodings'][model]
            if key not in a or key not in b or a[key]!=b[key]:
                raise ValueError(f'Prior receipt replay mismatch: {model}/{key}')


def audit(records,cases,views,e5,mini):
    from benchmark_ces_blind_windows import verdict
    per=defaultdict(Counter);scenarios=defaultdict(Counter);total=Counter();edges=[]
    for c in cases:
        w,g,d,name=c['w'],c['gid'],c['d'],c['name']
        src=views[w][g][d]
        tx=[[views[v][h][1-d][k][j] for v,h,j in c['labels']] for k in (0,1)]
        arrays=[np.asarray([model[s] for s in seq])
                for model,seq in ((e5,src[0]),(e5,tx[0]),(e5,src[1]),(e5,tx[1]),
                                  (mini,src[0]),(mini,tx[0]))]
        valid=[np.linalg.norm(a,axis=1)>.5 for a in arrays]
        raw,context,other=(arrays[k]@arrays[k+1].T for k in (0,2,4))
        removed=veto(raw,context,other,valid,c['labels'],c['base'])
        z=Counter()
        for i,j in c['base']:
            ok=verdict(records,c,i,j); s=c['source'][i];v,t=c['target'][j]
            source_null=s in records[w]['null'][d]
            target_null=t in records[v]['null'][1-d]
            z['baselineCorrect' if ok else 'baselineWrong']+=1
            if (i,j) in removed:
                z['lostCorrect' if ok else 'removedWrong']+=1
                z['removedSourceNull']+=int(source_null)
                z['removedTargetNull']+=int(target_null)
                edges.append((w,g,d,name,s,v,t,ok,source_null,target_null))
        total.update(z);per[w].update(z);scenarios[name].update(z)
    keys=('baselineCorrect','baselineWrong','lostCorrect','removedWrong',
          'removedSourceNull','removedTargetNull')
    def summarize(z):
        return dict(**{k:z[k] for k in keys},
                    retainedCorrect=z['baselineCorrect']-z['lostCorrect'],
                    retainedWrong=z['baselineWrong']-z['removedWrong'],
                    safe=z['lostCorrect']==0,
                    useful=z['lostCorrect']==0 and z['removedWrong']>0)
    return dict(policy=POLICY,totals=summarize(total),
                perWork={w:summarize(z) for w,z in per.items()},
                perScenario={w:summarize(z) for w,z in scenarios.items()},
                removedEdges=sorted(edges),replayNotIndependent=True,
                residualAdditionsUnchanged=True)
