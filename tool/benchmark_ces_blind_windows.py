"""Frozen semantic corroboration on CES sentence windows without oracle parents.

Only document lengths and independent fixed sentence windows define retrieval
parents. Gold groups are used after proposal scoring for exact compatibility;
null-inclusive sample stratification is disclosed. No raw text or embeddings
are written to the result. Three previously unused semantic witnesses, two
refined from Farkas alignments, are held out from policy selection.
"""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path

import numpy as np

from benchmark_ces_lexical_residual import read_work, require, norm, REVISION
from benchmark_alibi_semantic_residual import MODEL_PINS, DEVELOPMENT, digest, strict, proposal_features
from benchmark_alibi_natural_leaves import BASE, load_leaves, all_views
from benchmark_alibi_leaf_corroboration import MINILM_PINS, ORIGINAL, cached, encode_e5_bucketed, encode_minilm_bucketed, features, accept
from benchmark_alibi_leaf_rescue import rescue_features, rescue_edges

WIDTH=16
PERIOD=16
WORKS={
 'AlicesAdventuresInWonderland':('39bc4c607c1f2d0f42b95441f39595dcd3d851b8','1771c87b1eedf0355cdc4fe9f6eac3e73de86eae','54e998174e4418a6693c8d28bbef3229c04e8744'),
 'DuCoteDeChezSwann':('1a52326730fac8779269194ce8b86ff04ba9b555','3a2f23d925c038ac347212ff13fe8269d481e417','8bdbc9adc5005d85e3325a3e3bba4356273b83a6'),
 'VingtMilleLieuesSousLesMers':('f8f1202a26144cf2395d9af5ecfe199b263063c0','99e5e88f3c6b0197b678bbcf7e8275c95ed803d6','139c9fc63e4827b6b5b7bfac0f40b1c731e6978a'),
}


def load(source,w):
    p={f'{w}_EN-FR/{name}':sha for name,sha in zip((f'cut_{w}_en.xml',f'cut_{w}_fr.xml',f'{w}_sent_align_en-fr.xml'),WORKS[w])}
    docs,groups,pins=read_work(source,w,p)
    ids=[{},{}];null=[set(),set()];opposite=[{},{}]
    for k,g in enumerate(groups):
        for d in (0,1):
            for i in g[d]:
                ids[d][i]=k;opposite[d][i]=len(g[1-d]);
                if not g[1-d]:null[d].add(i)
    panels=[{i//WIDTH:list(range(i,min(i+WIDTH,len(doc)))) for i in range(0,len(doc),WIDTH)} for doc in docs]
    selected=[sorted({0,max(p)}|{g for g in p if g%PERIOD==0}|{i//WIDTH for i in null[d]}) for d,p in enumerate(panels)]
    counts=dict(groups=len(groups),units=list(map(len,docs)),multiGroups=sum(all(g) and sum(map(len,g))>2 for g in groups),nullGroups=sum(not all(g) for g in groups),nullUnits=list(map(len,null)),sampledPanels=list(map(len,selected)),sampledUnits=[sum(len(panels[d][g]) for g in selected[d]) for d in (0,1)])
    return dict(docs=docs,ids=ids,null=null,opposite=opposite,panels=panels,selected=selected,counts=counts,pins=pins)


def projected(g,src_n,tgt_n,width=WIDTH):
    """Independent target index, no alignment labels. Clamp to valid panel."""
    midpoint=(g*width+min((g+1)*width,src_n)-1)/2
    return min((tgt_n-1)//width,int(midpoint*tgt_n/src_n)//width)


def plans(records):
    for w,r in records.items():
        rivals=[v for v in records if v!=w]
        for d in (0,1):
            for g in r['selected'][d]:
                n=len(r['docs'][d]);m=len(r['docs'][1-d]);p=r['panels'][1-d];center=projected(g,n,m)
                window=[h for h in range(center-1,center+2) if h in p]
                far=(center+len(p)//2)%len(p)
                v=rivals[g%len(rivals)];other=records[v];h=projected(g,n,len(other['docs'][1-d]))
                def part(work,panel,omit=False):
                    seq=records[work]['panels'][1-d][panel];locals=list(range(len(seq)))
                    if omit:locals.remove(len(seq)//2)
                    return [(work,panel,j) for j in locals]
                near=sum((part(w,h) for h in window),[])
                yield w,g,d,'projected',part(w,center)
                yield w,g,d,'neighbors',near
                yield w,g,d,'mixed',near+part(v,h)
                yield w,g,d,'far',part(w,far)
                yield w,g,d,'withheld',sum((part(w,h,h==center) for h in window),[])


def views_for(records,plan,e5):
    from tokenizers import Tokenizer
    t=Tokenizer.from_file(str(e5/'tokenizer.json'));t.no_truncation();t.no_padding()
    needed={(w,g,d) for w,g,d,_,_ in plan}|{(v,h,1-d) for _,_,d,_,labels in plan for v,h,_ in labels}
    views=defaultdict(dict);short=0;overlong=set()
    for w,g,d in sorted(needed):
        r=records[w];seq=[r['docs'][d][i] for i in r['panels'][d][g]];ctx=[]
        for i in range(len(seq)):
            if len(t.encode('passage: '+seq[i]).ids)>512:
                overlong.add(seq[i]);ctx.append(seq[i]);continue
            n=2
            while True:
                c=' '.join(seq[max(0,i-n):i+n+1]);size=len(t.encode('passage: '+c).ids)
                if size<=512:break
                require(n>0,'overlength individual E5 input');n-=1
            short+=int(n<2);ctx.append(c)
        views[w].setdefault(g,[None,None])[d]=[seq,ctx]
    return views,short,overlong


def cases(records,plan,views,e5,seen):
    for w,g,d,name,labels in plan:
        require(labels,'Empty projected target')
        r=records[w];src=r['panels'][d][g];sv=views[w][g][d]
        target=[(v,records[v]['panels'][1-d][h][j]) for v,h,j in labels]
        tx=[[views[v][h][1-d][k][j] for v,h,j in labels] for k in (0,1)]
        x=[np.asarray([e5[s] for s in a]) for a in sv];y=[np.asarray([e5[s] for s in a]) for a in tx];raw=x[0]@y[0].T;ctx=x[1]@y[1].T
        base=strict(raw,*BASE);from benchmark_alibi_leaf_corroboration import parent_ranges
        feat=proposal_features(.65*raw+.35*ctx,parent_ranges(labels),base)
        a,b=list(map(norm,sv[0])),list(map(norm,tx[0]));ca,cb=Counter(a),Counter(b)
        veto=({i for i,s in enumerate(a) if ca[s]>1 or s in seen},{j for j,s in enumerate(b) if cb[s]>1 or s in seen})
        yield dict(w=w,gid=g,d=d,name=name,labels=labels,base=base,feat=feat,veto=veto,source=src,target=target)


def verdict(records,c,i,j):
    w,d=c['w'],c['d'];v,k=c['target'][j];r=records[w];s=c['source'][i]
    return v==w and r['ids'][d][s]==r['ids'][1-d][k]


def evaluate(records,cs,gp,rp):
    totals=Counter();per=defaultdict(Counter);scenarios=defaultdict(Counter);edges=[];distinct=set()
    for c in cs:
        w,g,d,name=c['w'],c['gid'],c['d'],c['name'];r=records[w];z=Counter(fullGold=sum(r['opposite'][d][i] for i in c['source']))
        z['poolGold']=sum(verdict(records,c,i,j) for i in range(len(c['source'])) for j in range(len(c['target'])))
        def add(i,j,lane):
            s=c['source'][i];v,t=c['target'][j];ok=verdict(records,c,i,j);z[lane+('Correct' if ok else 'Wrong')]+=1;z[lane+'NaturalNull']+=int(s in r['null'][d]);
            if lane not in ('base','offered'):
                edges.append((w,g,d,name,s,v,t,lane,ok));
                if ok:distinct.add((w,s,t) if d==0 else (w,t,s))
        for i,j in c['base']:add(i,j,'base')
        for f in c['guard']:
            i,j=f['edge'];add(i,j,'offered')
            if accept(f,gp):add(i,j,'guard')
        for i,j in rescue_edges(c['rescue'],rp):add(i,j,'rescue')
        totals.update(z);per[w].update(z);scenarios[name].update(z)
    keys=('fullGold','poolGold',*(lane+k for lane in ('base','offered','guard','rescue') for k in ('Correct','Wrong','NaturalNull')))
    t={k:totals[k] for k in keys};t.update(newCorrect=t['guardCorrect']+t['rescueCorrect'],newWrong=t['guardWrong']+t['rescueWrong'],newUnknown=0,lostCorrect=0,uniqueCorrect=len(distinct),safe=not (t['guardWrong'] or t['rescueWrong']))
    return dict(totals=t,perWork={w:{k:v[k] for k in keys} for w,v in per.items()},perScenario={w:{k:v[k] for k in keys} for w,v in scenarios.items()},changedEdges=sorted(edges))


def main():
    p=argparse.ArgumentParser(description=__doc__)
    for k in ('source','alibi','e5','minilm','cache','guard','rescue'):p.add_argument(k,type=Path)
    p.add_argument('--threads',type=int,default=4)
    p.add_argument('--baseline-veto-audit',type=Path,metavar='PRIOR_RECEIPT',help='separate reject-only replay; require exact prior report before auditing')
    a=p.parse_args()
    raw=a.guard.read_bytes();rr=a.rescue.read_bytes();guard=json.loads(raw);res=json.loads(rr)
    require(guard['stage']=='development' and res['stage']=='development' and res['guardSha256']==digest(raw) and guard['e5Pins']==MODEL_PINS and guard['minilmPins']==MINILM_PINS,'Wrong frozen receipts')
    gp=guard['selected']['neural'];rp=res['selected'];require(gp is not None and rp is not None,'No frozen policy')
    records={w:load(a.source,w) for w in WORKS};plan=list(plans(records));views,short,overlong=views_for(records,plan,a.e5)
    sides=[s for g in views.values() for chunk in g.values() for s in chunk if s is not None];strings=list(dict.fromkeys(t for s in sides for layer in s for t in layer));raw_strings=list(dict.fromkeys(t for s in sides for t in s[0]))
    e5,ea=cached([s for s in strings if s not in overlong],a.e5,MODEL_PINS,encode_e5_bucketed,a.cache,a.threads);e5.update({s:np.zeros(384) for s in overlong});mini,ma=cached(raw_strings,a.minilm,MINILM_PINS,encode_minilm_bucketed,a.cache,a.threads)
    dev=all_views({w:load_leaves(a.alibi,w) for w in DEVELOPMENT});seen={norm(t) for g in dev.values() for chunk in g.values() for side in chunk for t in side[0]}
    cs=list(cases(records,plan,views,e5,seen))
    for c in cs:c['guard']=features(c,views,e5,mini,set());c['rescue']=rescue_features(c,views,e5,mini,gp)
    result=dict(revision=REVISION,sourcePins={w:r['pins'] for w,r in records.items()},coverage={w:r['counts'] for w,r in records.items()},windowWidth=WIDTH,samplePeriod=PERIOD,guardSha256=digest(raw),rescueSha256=digest(rr),guardPolicy=gp,rescuePolicy=rp,originalPolicy=ORIGINAL,encodings=dict(e5=ea,minilm=ma,contextViewsShortened=short,overlengthE5Unique=len(overlong),overlengthRule='zero vectors in both E5 views; retain indices and explicit gold denominator; no truncation'),report=evaluate(records,cs,gp,rp),readerPromotion=False)
    if a.baseline_veto_audit:
        from benchmark_ces_baseline_veto import audit, verify_replay
        prior=a.baseline_veto_audit.read_bytes()
        verify_replay(result,json.loads(prior))
        result=dict(priorReceiptSha256=digest(prior),revision=REVISION,sourcePins=result['sourcePins'],guardSha256=result['guardSha256'],rescueSha256=result['rescueSha256'],encodings=result['encodings'],audit=audit(records,cs,views,e5,mini),readerPromotion=False)
    print(json.dumps(result,indent=2))


if __name__=='__main__':main()
