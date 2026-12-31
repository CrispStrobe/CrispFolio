"""Frozen, additive full-excerpt retrieval plus reject-only raw parent veto.

Development: previous three fixed-window CES witnesses; exact old receipt
replay before fitting. Qualification: seven other CES witnesses, none used
in semantic-window policy selection (earlier lexical research used them).
The independent position-window baseline and its guard/rescue are preserved.
No rejected endpoint is recycled. Gold is for adjudication only except the
previously disclosed null-inclusive query sample. CPU only; no text/vectors
in receipts. Reference compatibility is not sure word alignment.
"""
import argparse
from collections import Counter, defaultdict
from itertools import product
import json
from pathlib import Path

import numpy as np

import benchmark_ces_blind_windows as prior
from benchmark_ces_lexical_residual import PINS as CES_PINS, read_work, require, norm, REVISION
from benchmark_alibi_semantic_residual import MODEL_PINS, DEVELOPMENT, digest, strict
from benchmark_alibi_natural_leaves import BASE, load_leaves, all_views
from benchmark_alibi_leaf_corroboration import MINILM_PINS, cached, encode_e5_bucketed, encode_minilm_bucketed, features, accept, parent_ranges, parent_order
from benchmark_alibi_leaf_rescue import rescue_features, rescue_edges
from semantic_parent_evidence import order_evidence, lis

DEV=tuple(prior.WORKS)
QUAL=('JaneEyre','VoyageAuCentreDeLaTerre','Emma','LesTravailleursDeLaMer','LaFauteDeLAbbeMouret','LesConfessions','TheLastOfTheMohicans')
ADD_GRID=tuple(product(('both','either'),(2,3,4),(.76,.80,.84),(.76,.80),(.25,.45,.65),(.025,.075),(.025,.075)))
BRACKET_GRID=tuple(product(('both','either'),(2,3),(.76,.80),(.76,.80),(.25,.45),(.025,.075),(.025,.075),('joint','any'),(4,6),(0,1)))
VETO_GRID=tuple(product(('neither','no_e5','no_mini'),(.15,.30,.45,.60),(.05,.10,.20,.30)))


def development_receipt_digest(raw):
    """Original pretty-JSON freeze identity, independent of whitespace only.

    The development grid was compacted on main to stay below the repository
    data-file limit. Reconstitute its original serializer, preserving key
    order and values. Reject duplicate keys and nonfinite JSON constants;
    other (raw-byte) input/receipt fingerprints are unchanged.
    """
    def unique(pairs):
        obj={}
        for k,v in pairs:
            if k in obj:raise ValueError('Duplicate development receipt key: '+k)
            obj[k]=v
        return obj
    def invalid(value):raise ValueError('Nonfinite development receipt value: '+value)
    obj=json.loads(raw,object_pairs_hook=unique,parse_constant=invalid)
    return digest((json.dumps(obj,indent=2,allow_nan=False)+'\n').encode())


def record(docs,groups,pins,period=prior.PERIOD,unknown=(frozenset(),frozenset())):
    ids=[{},{}];null=[set(),set()];opposite=[{},{}]
    for k,g in enumerate(groups):
        for d in (0,1):
            for i in g[d]:
                require(i not in ids[d],'Overlapping reference');ids[d][i]=k;opposite[d][i]=0 if i in unknown[d] else len(g[1-d])
                if not g[1-d] and i not in unknown[d]:null[d].add(i)
    require(all(set(ids[d])==set(range(len(docs[d]))) for d in (0,1)),'Incomplete coverage')
    p=[{i//prior.WIDTH:list(range(i,min(i+prior.WIDTH,len(doc)))) for i in range(0,len(doc),prior.WIDTH)} for doc in docs]
    selected=[sorted({0,max(pp)}|{g for g in pp if g%period==0}|{i//prior.WIDTH for i in null[d]}) for d,pp in enumerate(p)]
    return dict(docs=docs,ids=ids,null=null,unknown=list(unknown),opposite=opposite,panels=p,selected=selected,pins=pins,
                counts=dict(groups=len(groups),units=list(map(len,docs)),multiGroups=sum(all(g) and sum(map(len,g))>2 for g in groups),nullGroups=sum(not all(g) and not any(i in unknown[d] for d in (0,1) for i in g[d]) for g in groups),nullUnits=list(map(len,null)),unknownUnits=list(map(len,unknown)),sampledPanels=list(map(len,selected)),sampledUnits=[sum(len(p[d][g]) for g in selected[d]) for d in (0,1)]))


def ces_records(source,stage):
    if stage=='development':return {w:prior.load(source,w) for w in DEV}
    return {w:record(*read_work(source,w,CES_PINS)) for w in QUAL}


def fixed_plans(records):
    # The five original scenarios retain exactly the same order and contents.
    # Extra cross-absent control uses the already computed cross-work panel.
    plan=list(prior.plans(records));extra=[]
    for w,g,d,name,labels in plan:
        if name=='mixed':extra.append((w,g,d,'cross_absent',[x for x in labels if x[0]!=w]))
    return plan,extra


def full_pool(records,w,g,d,name,labels):
    if name=='far':return list(labels) # explicit within-work absent control
    parents=list(dict.fromkeys(v for v,_,_ in labels));out=[]
    removed=None
    if name=='withheld':
        r=records[w];center=prior.projected(g,len(r['docs'][d]),len(r['docs'][1-d]));seq=r['panels'][1-d][center]
        removed=(w,center,len(seq)//2)
        require(removed not in labels,'Withheld unit leaked into old pool')
    for v in parents:
        for h,seq in records[v]['panels'][1-d].items():
            out.extend((v,h,j) for j in range(len(seq)) if (v,h,j)!=removed)
    require(set(labels)<=set(out),'Original pool lost')
    return out


def strings(views):
    sides=[s for g in views.values() for chunk in g.values() for s in chunk if s is not None]
    return list(dict.fromkeys(t for s in sides for layer in s for t in layer)),list(dict.fromkeys(t for s in sides for t in s[0]))


def vectors(views,overlong,e5p,minip,cache,threads,e5=None,mini=None):
    s,r=strings(views);e5={} if e5 is None else e5;mini={} if mini is None else mini
    todo=[t for t in s if t not in overlong and t not in e5];raw=[t for t in r if t not in mini]
    ea=ma=None
    if todo:
        e,ea=cached(todo,e5p,MODEL_PINS,encode_e5_bucketed,cache,threads);e5.update(e)
    if raw:
        m,ma=cached(raw,minip,MINILM_PINS,encode_minilm_bucketed,cache,threads);mini.update(m)
    e5.update({s:np.zeros(384) for s in overlong})
    return e5,mini,dict(e5=ea,minilm=ma,overlengthE5Unique=len(overlong))


def matrices(w,g,d,labels,views,e5,mini):
    src=views[w][g][d];tx=[[views[v][h][1-d][k][j] for v,h,j in labels] for k in (0,1)]
    x=[np.asarray([e5[s] for s in a]) for a in src];y=[np.asarray([e5[s] for s in a]) for a in tx]
    raw=x[0]@y[0].T;ctx=x[1]@y[1].T
    a=np.asarray([mini[s] for s in src[0]]);b=np.asarray([mini[s] for s in tx[0]])
    valid=(np.linalg.norm(a,axis=1)>.5)[:,None]&(np.linalg.norm(b,axis=1)>.5)[None,:]
    ms=np.where(valid,a@b.T,-2.)
    return raw,ctx,ms,valid,src[0],tx[0]


def order_flags(raw,ctx,ms,valid,labels):
    out={}
    for lo,hi in parent_ranges(labels):
        a=raw[:,lo:hi];b=ctx[:,lo:hi];m=ms[:,lo:hi];mask=valid[:,lo:hi]
        ea=strict(a,-1,0);ma={(i,j) for i,j in strict(m,-1,0) if mask[i,j]}
        p=order_evidence(ma,*m.shape);ordered=p[0]>=.10 and p[2]<=.05
        shared=lis([j for i,j in sorted(ea&ma)])
        e=parent_order(a)[0] or parent_order(b)[0]
        for j in range(lo,hi):out[j]=(e,ordered,shared)
    return out


def deficit(mat,i,j):
    return max(0.,float(mat[i].max()-mat[i,j]),float(mat[:,j].max()-mat[i,j]))


def classify(records,w,d,s,v,t):
    if v!=w:return 'wrong'
    r=records[w];unknown=r.get('unknown',(set(),set()))
    if s in unknown[d] or t in unknown[1-d]:return 'unknown'
    return 'correct' if r['ids'][d][s]==r['ids'][1-d][t] else 'wrong'


def case_features(c,records,views,e5,mini,seen,gp,rp):
    w,g,d,name=c['w'],c['gid'],c['d'],c['name'];labels=c['labels'];full=full_pool(records,w,g,d,name,labels)
    # Old guard/rescue links are never vetoed. Raw baseline occupancy stays
    # reserved even if later rejected; no recycling endpoints or rematching.
    guard={f['edge'] for f in c['guard'] if accept(f,gp)};rescue=rescue_edges(c['rescue'],rp);base=c['base']|guard|rescue
    def edge(i,j,L):
        v,h,k=L[j];s=c['source'][i];t=records[v]['panels'][1-d][h][k]
        return (s,v,t)
    def truth(e):return classify(records,w,d,*e)
    base_edges={edge(i,j,labels) for i,j in base};used_a={i for i,j in base};used_b={labels[j] for i,j in base}
    raw,ctx,ms,valid,_,_=matrices(w,g,d,labels,views,e5,mini);parent=order_flags(raw,ctx,ms,valid,labels)
    veto=[]
    for i,j in sorted(c['base']):
        if not valid[i,j]:continue
        e=edge(i,j,labels);veto.append(dict(edge=e,truth=truth(e),mini=float(ms[i,j]),md=deficit(ms,i,j),e5Order=parent[j][0],miniOrder=parent[j][1]))
    raw,ctx,ms,valid,sx,sy=matrices(w,g,d,full,views,e5,mini);comb=.65*raw+.35*ctx;parent=order_flags(raw,ctx,ms,valid,full)
    # Independent full-pool reciprocal proposals; all variants use unchanged
    # denominator and global row/column competitors, not just winning parent.
    raw_offers=strict(raw,*BASE);ctx_offers=strict(comb,.76,.01);mini_offers=strict(ms,.25,.015)
    offers=raw_offers|ctx_offers|mini_offers
    # Joint full-roster reciprocal anchors, not accepted residuals or gold.
    # Require flanking anchors in the SAME parent, not across window borders.
    jointly=raw_offers&mini_offers;anchor_by_parent=defaultdict(list)
    for i,j in jointly:
        if valid[i,j]:anchor_by_parent[full[j][:2]].append((i,j))
    a,b=list(map(norm,sx)),list(map(norm,sy));ac,bc=Counter(a),Counter(b);old=set(labels);adds=[]
    for i,j in sorted(offers):
        if i in used_a or full[j] in used_b or not valid[i,j] or ac[a[i]]>1 or bc[b[j]]>1 or a[i] in seen or b[j] in seen:continue
        e=edge(i,j,full);p=parent[j]
        left=[(i-u,j-v) for u,v in anchor_by_parent[full[j][:2]] if u<i and v<j]
        right=[(u-i,v-j) for u,v in anchor_by_parent[full[j][:2]] if u>i and v>j]
        # Two strictly flanking anchors; maximum axis distance and discrete
        # offset discrepancy per pair. Candidate itself is never an anchor.
        bracket=[(max(*a,*b),max(abs(a[0]-a[1]),abs(b[0]-b[1]))) for a in left for b in right]
        adds.append(dict(edge=e,truth=truth(e),outside=full[j] not in old,raw=float(raw[i,j]),combined=float(comb[i,j]),mini=float(ms[i,j]),
                         ed=max(deficit(raw,i,j),deficit(comb,i,j)),md=deficit(ms,i,j),e5Order=p[0],miniOrder=p[1],shared=p[2],joint=(i,j) in jointly,bracket=bracket))
    gold=sum(records[w]['opposite'][d][s] for s in c['source']);pool=sum(truth(edge(i,j,labels))=='correct' for i in range(len(c['source'])) for j in range(len(labels)));expanded=sum(truth(edge(i,j,full))=='correct' for i in range(len(c['source'])) for j in range(len(full)))
    return dict(w=w,g=g,d=d,name=name,fullGold=gold,poolGold=pool,expandedGold=expanded,base={e:truth(e) for e in base_edges},veto=veto,adds=adds)


def should_veto(f,p):
    if p is None:return False
    mode,floor,margin=p
    weak=(not f['e5Order'] and not f['miniOrder']) if mode=='neither' else not f['e5Order'] if mode=='no_e5' else not f['miniOrder']
    return weak and (f['mini']<floor or f['md']>margin)


def additions(fs,p):
    if p is None:return []
    mode,shared,raw,combined,mini,ed,md,*extra=p
    offers=[f for f in fs if (f['e5Order'] and f['miniOrder'] if mode=='both' else f['e5Order'] or f['miniOrder']) and f['shared']>=shared and f['raw']>=raw and f['combined']>=combined and f['mini']>=mini and f['ed']<=ed+1e-12 and f['md']<=md+1e-12]
    if extra:
        agreement,span,drift=extra;offers=[f for f in offers if (agreement!='joint' or f['joint']) and any(s<=span and d<=drift for s,d in f['bracket'])]
    a=Counter(f['edge'][0] for f in offers);b=Counter(f['edge'][1:] for f in offers)
    return [f for f in offers if a[f['edge'][0]]==b[f['edge'][1:]]==1]


def totals(cases,vp,ap,detail=False):
    total=Counter();per=defaultdict(Counter);scenarios=defaultdict(Counter);unique=set();out_unique=set();changes=[];rejected=set()
    for c in cases:
        w,g,d,name=(c[k] for k in ('w','g','d','name'));z=Counter({k:c[k] for k in ('fullGold','poolGold','expandedGold')})
        for e,t in c['base'].items():z['baseline'+t.title()]+=1
        def changed(f,lane):
            e=f['edge'];t=f['truth'];z[lane+t.title()]+=1;s,v,k=e
            if t=='correct' and lane=='add':
                key=(w,s,k) if d==0 else (w,k,s);unique.add(key)
                if f['outside']:out_unique.add(key)
            if lane=='veto' and t=='wrong':rejected.add((w,d,*e))
            if lane=='add' and f['outside']:z['outside'+t.title()]+=1
            if detail:changes.append((w,g,d,name,*e,lane,t,f.get('outside',False)))
        for f in c['veto']:
            if should_veto(f,vp):changed(f,'veto')
        for f in additions(c['adds'],ap):changed(f,'add')
        total.update(z);per[w].update(z);scenarios[name].update(z)
    keys=('fullGold','poolGold','expandedGold',*(p+k for p in ('baseline','veto','add','outside') for k in ('Correct','Wrong','Unknown')))
    t={k:total[k] for k in keys};t.update(uniqueCorrect=len(unique),uniqueOutsideCorrect=len(out_unique),uniqueRejectedWrong=len(rejected),newWrong=t['addWrong'],newUnknown=t['addUnknown'],lostCorrect=t['vetoCorrect'],removedWrong=t['vetoWrong'],safe=not (t['addWrong'] or t['addUnknown'] or t['vetoCorrect'] or t['vetoUnknown']))
    if detail:return dict(totals=t,perWork={w:{k:v[k] for k in keys} for w,v in per.items()},perScenario={w:{k:v[k] for k in keys} for w,v in scenarios.items()},changedEdges=sorted(changes))
    return t


def select(cs,first=False):
    # Independent policy search: additions never reuse vetoed endpoints.
    vr=[dict(policy=p,totals=totals(cs,p,None)) for p in VETO_GRID];ar=[dict(policy=p,totals=totals(cs,None,p)) for p in (ADD_GRID if first else BRACKET_GRID)]
    vv=[r for r in vr if r['totals']['safe'] and r['totals']['removedWrong']];aa=[r for r in ar if r['totals']['safe'] and r['totals']['uniqueCorrect']]
    vk=lambda r:(r['totals']['uniqueRejectedWrong'],r['totals']['removedWrong'],r['policy'][0]=='neither',-r['policy'][1],r['policy'][2])
    ak=lambda r:(r['totals']['uniqueCorrect'],r['totals']['addCorrect'],r['totals']['uniqueOutsideCorrect'],r['policy'][0]=='both',r['policy'][1],r['policy'][2],r['policy'][3],r['policy'][4],-r['policy'][5],-r['policy'][6])
    def best(rows,key):return max(rows,key=key)['policy'] if rows else None
    # Separately predeclared stricter lane, frozen from the same development
    # grid before either external transfer. Do not select thresholds after a
    # qualification failure; preserve and report both outcomes.
    cv=[r for r in vv if r['policy'][0]=='neither' and r['policy'][1]<=.30 and r['policy'][2]>=.20]
    ca=[r for r in aa if r['policy'][0]=='both' and r['policy'][1]>=(4 if first else 3) and r['policy'][2]>=.80 and r['policy'][3]>=.80 and r['policy'][4]>=.45 and max(r['policy'][5:7])<=.025 and (first or r['policy'][7:] == ('joint',4,0))]
    keys=('uniqueCorrect','uniqueOutsideCorrect','uniqueRejectedWrong','addCorrect','addWrong','addUnknown','vetoCorrect','vetoWrong','vetoUnknown','safe')
    grid={k:[dict(policy=r['policy'],totals={x:r['totals'][x] for x in keys}) for r in rows] for k,rows in [('veto',vr),('addition',ar)]}
    return best(vv,vk),best(aa,ak),{'veto':best(cv,vk),'addition':best(ca,ak)},grid


def prepare(records,plan,extra,args,gp,rp,return_context=False):
    # Old vector inputs and quantized batching order exactly preserved.
    views,short,over=prior.views_for(records,plan,args.e5);e5,mini,a=vectors(views,over,args.e5,args.minilm,args.cache,args.threads);a['contextViewsShortened']=short
    dev=all_views({w:load_leaves(args.alibi,w) for w in DEVELOPMENT});seen={norm(t) for g in dev.values() for chunk in g.values() for side in chunk for t in side[0]}
    cs=list(prior.cases(records,plan+extra,views,e5,seen))
    for c in cs:c['guard']=features(c,views,e5,mini,set());c['rescue']=rescue_features(c,views,e5,mini,gp)
    original=prior.evaluate(records,cs[:len(plan)],gp,rp) if not any(r.get('unknown',[set(),set()])[0] or r.get('unknown',[set(),set()])[1] for r in records.values()) else None
    expanded=[(w,g,d,n,full_pool(records,w,g,d,n,L)) for w,g,d,n,L in plan+extra]
    view2,short2,over2=prior.views_for(records,expanded,args.e5);e5,mini,b=vectors(view2,over2,args.e5,args.minilm,args.cache,args.threads,e5,mini);b['contextViewsShortened']=short2
    result=([case_features(c,records,view2,e5,mini,seen,gp,rp) for c in cs],original,dict(original=a,supplement=b))
    return (*result,(cs,view2,e5,mini,seen)) if return_context else result


def frozen_policies(args):
    g=args.guard.read_bytes();r=args.rescue.read_bytes();gg=json.loads(g);rr=json.loads(r)
    require(gg['stage']=='development' and rr['stage']=='development' and rr['guardSha256']==digest(g) and gg['e5Pins']==MODEL_PINS and gg['minilmPins']==MINILM_PINS,'Bad prior freeze')
    return gg['selected']['neural'],rr['selected'],digest(g),digest(r)


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('stage',choices=('development','qualification'))
    for k in ('source','alibi','e5','minilm','cache','guard','rescue'):p.add_argument(k,type=Path)
    p.add_argument('--threads',type=int,default=4);p.add_argument('--first-grid',action='store_true');p.add_argument('--frozen',type=Path);p.add_argument('--original',type=Path);a=p.parse_args()
    gp,rp,gs,rs=frozen_policies(a);records=ces_records(a.source,a.stage);plan,extra=fixed_plans(records);cs,old,audit=prepare(records,plan,extra,a,gp,rp)
    fsha=None;grid=None
    if a.stage=='development':
        require(a.original is not None,'Exact earlier receipt required');raw=a.original.read_bytes();require(json.loads(json.dumps(old))==json.loads(raw)['report'],'Prior receipt did not reproduce');v,add,conservative,grid=select(cs,a.first_grid);originalSha=digest(raw)
    else:
        require(a.frozen is not None,'Freeze development first');raw=a.frozen.read_bytes();f=json.loads(raw);require(f['stage']=='development' and f['guardSha256']==gs and f['rescueSha256']==rs and f['sourceRevision']==REVISION and f['e5Pins']==MODEL_PINS and f['minilmPins']==MINILM_PINS,'Wrong development freeze');v,add=f['selected']['veto'],f['selected']['addition'];conservative=f['conservative'];fsha=development_receipt_digest(raw);originalSha=None
    print(json.dumps(dict(stage=a.stage,sourceRevision=REVISION,sourcePins={w:r['pins'] for w,r in records.items()},coverage={w:r['counts'] for w,r in records.items()},guardSha256=gs,rescueSha256=rs,originalReceiptSha256=originalSha,frozenSha256=fsha,e5Pins=MODEL_PINS,minilmPins=MINILM_PINS,
                     selected=dict(veto=v,addition=add),conservative=conservative,grid=grid,developmentGrid=('first' if a.first_grid else 'flanking') if a.stage=='development' else f['developmentGrid'],encodings=audit,priorReport=old['totals'] if old else None,report=totals(cs,v,add,True),conservativeReport=totals(cs,conservative['veto'],conservative['addition'],True),readerPromotion=False),indent=2))


if __name__=='__main__':main()
