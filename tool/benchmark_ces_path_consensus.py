"""Independent monotone span paths for additive, displaced CES recovery.

Development only on the failed LaBSE human transfer witnesses. Qualification
on reserved works, never on a policy selected from their scores. A complete
span is indivisible: every member must be unoccupied and in the allowed pool.
"""
import argparse
from collections import Counter, defaultdict
from itertools import product
import json
import math
from pathlib import Path

import numpy as np

from benchmark_alibi_semantic_residual import MODEL_PINS, digest
from benchmark_alibi_leaf_corroboration import (MINILM_PINS, cached,
    encode_e5_bucketed, encode_minilm_bucketed)
from benchmark_ces_lexical_residual import norm, require, REVISION, terms, evidence, read_work, PINS as CES_PINS
from benchmark_ces_blind_windows import WORKS as BLIND_WORKS
from benchmark_labse_historical_recovery import (LABSE_PINS, LABSE_REVISIONS,
    HUMAN_WORKS, HUMAN_QUAL_WORKS, build_human, encode_labse, feature_cases,
    evaluate as earlier_evaluate)
from benchmark_displaced_verse_windows import shifted_plans
from benchmark_semantic_window_expansion import (classify, development_receipt_digest, record,
    frozen_policies, full_pool, prepare, strings, additions)
from benchmark_window_expansion_refinement import filtered, report

SHAPES=((1,1),(1,2),(2,1))
GAP=.035
# Distinct absolute cosine floors in each individually optimized path.
PATH_FLOORS=(.56,.80)
SPLIT_PENALTY=.035
# Coverage, LaBSE/E5/MiniLM score, both counterfactual margins, flank distance,
# minimum normalized tokens on each side, boundary clearance, split enabled.
GRID=tuple(product((.15,.30),(.60,.75,.85),(.80,.85),(.30,.50),(.02,.05),
                   (4,8),(4,8),(4,8),(False,True)))
# Separate, previously known training works; no development or reserved
# human transfer labels enter the lexical association table.
LEX_WORKS=('VoyageAuCentreDeLaTerre',*BLIND_WORKS)
LEX_PINS=dict(CES_PINS)
for _w,_pins in BLIND_WORKS.items():
    LEX_PINS.update({f'{_w}_EN-FR/{name}':sha for name,sha in zip((f'cut_{_w}_en.xml',f'cut_{_w}_fr.xml',f'{_w}_sent_align_en-fr.xml'),_pins)})
REFINE_GRID=tuple((.15,raw,.80,.30,margin,8,4,4,multi,count,score,lexmargin,ratio,context)
    for raw,margin,multi,count,score,lexmargin,ratio,context in product((.60,.75,.85),(.02,.05),(False,True),(2,3,4),(.10,.18),(.005,.025,.05),(.50,.65),(False,True)))


def lexical_training(source):
    """Independent cross-work co-occurrence, without held-out text or labels.

    Strict reciprocal top three by Dice/lift and presence in two works.
    Only hashes and aggregate counts, never terms or the table, are emitted.
    """
    from scipy.sparse import csr_matrix
    rows=[];pins={}
    for work in LEX_WORKS:
        docs,groups,hashes=read_work(source,work,LEX_PINS);pins[work]=hashes
        for a,b in groups:
            if a and b:rows.append((work,terms(' '.join(docs[0][j] for j in a)),terms(' '.join(docs[1][j] for j in b))))
    n=len(rows);post=[defaultdict(set),defaultdict(set)]
    for i,(_,a,b) in enumerate(rows):
        for d,ts in enumerate((a,b)):
            for t in ts:post[d][t].add(i)
    vocab=[sorted(t for t,x in pp.items() if 2<=len(x)<=.35*n) for pp in post]
    def incidence(d):
        pairs=[(i,j) for j,t in enumerate(vocab[d]) for i in sorted(post[d][t])];i,j=zip(*pairs)
        return csr_matrix((np.ones(len(i),dtype=np.int32),(i,j)),shape=(n,len(vocab[d])))
    candidates=defaultdict(list);reverse=defaultdict(list);co=(incidence(0).T@incidence(1)).tocoo()
    for i,j,c in zip(co.row,co.col,co.data):
        if c<2:continue
        a,b=vocab[0][i],vocab[1][j];x,y=post[0][a],post[1][b]
        if len({rows[k][0] for k in x&y})<2:continue
        dice=2*c/(len(x)+len(y));lift=c*n/(len(x)*len(y))
        if dice>=.25 and lift>=2:
            weight=float(dice*min(1.,math.log(lift+1)/3));candidates[a].append((weight,b));reverse[b].append((weight,a))
    def top(m):return {key:{other for weight,other in vals if sum(w>=weight for w,_ in vals)<=3} for key,vals in m.items()}
    f,r=top(candidates),top(reverse);table={a:{b:w for w,b in vals if b in f[a] and a in r[b]} for a,vals in candidates.items()};table={a:b for a,b in table.items() if b}
    return table,dict(trainingWorks=list(LEX_WORKS),trainingGroups=n,associations=sum(map(len,table.values())),tableSha256=digest(json.dumps(table,sort_keys=True,separators=(',',':')).encode()),sourcePins=pins)



def audit_overlap(source,failed):
    """Audit the previous labels against absolute original CES coordinates.

    This is not a retrospective policy selection or qualification. Unknown
    labels remain unknown. No source/target text or gold payload is emitted.
    """
    info={};overlap={};by=Counter()
    for w in HUMAN_WORKS:
        docs,groups,_=read_work(source,w,CES_PINS);length=list(map(len,docs));ids=[{},{}]
        for k,g in enumerate(groups):
            for d in (0,1):ids[d].update((i,k) for i in g[d])
        start=[[(n-128)*k//5 for n in length] for k in (1,3)];overlap[w]=dict(units=length,starts=start,overlap=[max(0,128-(b-a)) for a,b in zip(*start)]);info[w]=(length,ids)
    for w,g,d,name,s,v,t,truth in failed['report']['changedEdges']:
        if truth!='wrong':continue
        work,sp=w.split(':position-');other,tp=v.split(':position-');ks=int(sp.split('-')[0]);kt=int(tp.split('-')[0]);length,ids=info[work]
        i=(length[d]-128)*ks//5+s;j=(info[other][0][1-d]-128)*kt//5+t
        compatible=work==other and ids[d][i]==ids[1-d][j]
        by[name,'compatible' if compatible else 'incompatible']+=1
    return dict(excerptOverlap=overlap,wrongLabels=failed['report']['totals']['newWrong'],originalCompatible=sum(n for (k,c),n in by.items() if c=='compatible'),originalIncompatible=sum(n for (k,c),n in by.items() if c=='incompatible'),unknownUnchanged=failed['report']['totals']['newUnknown'],byScenario={k:{c:by[k,c] for c in ('compatible','incompatible')} for k in sorted({k for k,c in by})})


def whole_records(source,works):
    # Complete original cuts; record identities are distinct literary works,
    # never independently clipped slices that could overlap. No gold-based
    # choice of decoy. All reference groups, including genuine nulls, remain.
    records={};pins={}
    for w in works:
        docs,groups,hashes=read_work(source,w,CES_PINS);records[w]=record(docs,groups,hashes,4);pins[w]=hashes
    plan,extra=shifted_plans(records)
    require(all(v!=w for w,g,d,n,L in extra for v,h,k in L),'Cross-absent roster contains source work')
    return records,plan,extra,pins


def intervals(doc,width):
    return [' '.join(doc[i:i+width]) for i in range(len(doc)-width+1)]


def dimensions(rewards):
    return rewards[1,1].shape


def dp(rewards,local=True,blocked=None,trace=False):
    """Affine-free gap recurrence; vectorized horizontal prefix maximum.

    A local path may start/end anywhere; the counterfactual bridge is global
    between independent surrounding anchors. Exact blocking forbids the one
    transition, not its endpoints or competitors. No label access.
    """
    n,m=dimensions(rewards);r=rewards
    if blocked is not None:
        i,j,a,b=blocked;r=dict(r);r[a,b]=r[a,b].copy();r[a,b][i,j]=-np.inf
    z=np.full((n+1,m+1),-np.inf);z[0]=0. if local else -GAP*np.arange(m+1);axis=GAP*np.arange(m+1)
    for i in range(1,n+1):
        row=z[i-1]-GAP
        if local:row=np.maximum(row,0.)
        for a,b in SHAPES:
            if i>=a and m>=b:
                row[b:]=np.maximum(row[b:],z[i-a,:m+1-b]+r[a,b][i-a])
        z[i]=np.maximum.accumulate(row+axis)-axis
    if local:i,j=map(int,np.unravel_index(int(z.argmax()),z.shape))
    else:i,j=n,m
    best=float(z[i,j]);path=[]
    if not trace:return best
    while i or j:
        score=z[i,j]
        if local and score<=1e-10:break
        # Gaps first on exact ties: no match can be forced by an arbitrary tie.
        if i and abs(z[i-1,j]-GAP-score)<1e-9:i-=1;continue
        if j and abs(z[i,j-1]-GAP-score)<1e-9:j-=1;continue
        found=False
        for a,b in SHAPES:
            if i>=a and j>=b and abs(z[i-a,j-b]+r[a,b][i-a,j-b]-score)<1e-9:
                i-=a;j-=b;path.append((i,j,a,b));found=True;break
        require(found,'Path traceback did not reproduce dynamic program')
    return best,list(reversed(path))


def bridge_margin(rewards,edge,left,right):
    i,j,a,b=edge;lo,lj=left[0]+left[2],left[1]+left[3];hi,hj=right[:2]
    require(lo<=i and lj<=j and i+a<=hi and j+b<=hj,'Candidate outside bridge')
    sub={(x,y):r[lo:hi-x+1,lj:hj-y+1] if hi-lo>=x and hj-lj>=y else np.empty((max(0,hi-lo-x+1),max(0,hj-lj-y+1))) for (x,y),r in rewards.items()}
    return max(0.,dp(sub,False)-dp(sub,False,(i-lo,j-lj,a,b)))


def encode_spans(records,context,args):
    # The original raw LaBSE batching order is reproduced first. Additional
    # joined spans have a separate exact cache identity; raw scores unchanged.
    _,old_raw=strings(context[1]);lab,la=encode_labse(old_raw,args.labse,args.cache,args.threads)
    raw_e,raw_m=context[2],context[3]
    joined=list(dict.fromkeys(t for r in records.values() for doc in r['docs'] for t in intervals(doc,2)))
    from tokenizers import Tokenizer
    tok=Tokenizer.from_file(str(args.e5/'tokenizer.json'));tok.no_truncation();tok.no_padding()
    extra_e=[t for t in joined if t not in raw_e and len(tok.encode('passage: '+t).ids)<=512]
    extra_m=[t for t in joined if t not in raw_m];extra_l=[t for t in joined if t not in lab]
    ve,ea=cached(extra_e,args.e5,MODEL_PINS,encode_e5_bucketed,args.cache,args.threads);vm,ma=cached(extra_m,args.minilm,MINILM_PINS,encode_minilm_bucketed,args.cache,args.threads);vl,lsa=encode_labse(extra_l,args.labse,args.cache,args.threads)
    e5={**raw_e,**ve};mini={**raw_m,**vm};all_lab={**lab,**vl};e5.update({t:np.zeros(384) for t in joined if t not in e5})
    return lab,(all_lab,e5,mini),dict(rawLaBSE=la,joinedLaBSE=lsa,joinedE5=ea,joinedMiniLM=ma,joinedUnique=len(joined),overlengthE5=sum(not np.any(e5[t]) for t in joined))


def sequence_matrices(x,y,encoders):
    mats=[]
    for enc in encoders:
        a={w:np.asarray([enc[t] for t in intervals(x,w)]) for w in (1,2)};b={w:np.asarray([enc[t] for t in intervals(y,w)]) for w in (1,2)}
        mats.append({(u,v):np.where((np.linalg.norm(a[u],axis=1)>.5)[:,None]&(np.linalg.norm(b[v],axis=1)>.5)[None,:],a[u]@b[v].T,-2.) for u,v in (*SHAPES,(2,2))})
    return mats


def path_pair(mats,removed=(),extra_features=None):
    """Mask every match span containing a withdrawn target unit, before DP."""
    rewards=[]
    for mat,floor in zip(mats,PATH_FLOORS):
        r={shape:mat[shape]-floor-(sum(shape)-2)*SPLIT_PENALTY for shape in SHAPES}
        for (a,b),v in r.items():
            for k in removed:
                v[:,max(0,k-b+1):min(v.shape[1],k+1)]=-np.inf
        rewards.append(r)
    runs=[dp(r,trace=True) for r in rewards];common=sorted(set(runs[0][1])&set(runs[1][1]));n,m=dimensions(mats[0])
    cov=min(sum(a for _,_,a,b in common),sum(b for _,_,a,b in common))/min(n,m)
    features=[]
    for k,e in enumerate(common):
        if k==0 or k==len(common)-1:continue
        i,j,a,b=e;left,right=common[k-1],common[k+1]
        # Flanks must lie strictly outside candidate on both axes.
        gap=max(i-left[0]-left[2],j-left[1]-left[3],right[0]-i-a,right[1]-j-b)
        if gap>8:continue
        margin=min(bridge_margin(r,e,left,right) for r in rewards)
        adjacent=(a,b)==(1,1) and left==(i-1,j-1,1,1) and right==(i+1,j+1,1,1)
        context_ok=adjacent and (2,2) in mats[0] and min(mats[0][2,2][i-1,j-1],mats[0][2,2][i,j])>=.75 and min(mats[1][2,2][i-1,j-1],mats[1][2,2][i,j])>=.84
        feature=dict(contextAgreement=bool(context_ok),span=e,raw=float(mats[0][a,b][i,j]),e5=float(mats[1][a,b][i,j]),mini=float(mats[2][a,b][i,j]),pathMargin=margin,flankGap=gap,interior=min(i,j,n-i-a,m-j-b))
        if extra_features is not None:feature.update(extra_features(mats,e,removed))
        features.append(feature)
    return cov,features


def candidate_cases(records,old,context,encoders,ap,lex=None,extra_features=None):
    cs,_,_,_,seen=context;cases=[];cache={};matrix_cache={};lex_cache={}
    for c,prev in zip(cs,filtered(old,None,ap),strict=True):
        w,g,d,name=(c[k] for k in ('w','gid','d','name'));labels=c['labels'];full=full_pool(records,w,g,d,name,labels)
        base=dict(prev['base']);base.update((f['edge'],f['truth']) for f in additions(prev['adds'],ap));used_a={s for s,v,t in base};used_b={(v,t) for s,v,t in base}
        x=records[w]['docs'][d];source=set(c['source']);pool=defaultdict(set);original=defaultdict(set)
        for table,L in ((pool,full),(original,labels)):
            for v,h,k in L:table[v].add(records[v]['panels'][1-d][h][k])
        fs=[]
        if name!='far':
            parents=[]
            for v,allowed in pool.items():
                y=records[v]['docs'][1-d];removed=tuple(sorted(set(range(len(y)))-allowed));key=(w,d,v);pkey=(*key,removed)
                if key not in matrix_cache:matrix_cache[key]=sequence_matrices(x,y,encoders)
                if pkey not in cache:cache[pkey]=path_pair(matrix_cache[key],removed,extra_features)
                cov,offers=cache[pkey];parents.append((cov,v,offers))
            parents.sort(key=lambda t:(-t[0],t[1]));cov,v,offers=parents[0]
            # Even a single available document needs an absolute coverage gate.
            # In mixed rosters require a strict .05 point path agreement lead.
            if len(parents)==1 or cov-parents[1][0]>=.05:
                y=records[v]['docs'][1-d];all_x=list(map(norm,x));all_y=list(map(norm,y));xc,yc=Counter(all_x),Counter(all_y)
                for f in offers:
                    i,j,a,b=f['span'];si=tuple(range(i,i+a));tj=tuple(range(j,j+b))
                    if not set(si)<=source or not set(tj)<=pool[v] or set(tj)&original[v] or set(si)&used_a or any((v,t) in used_b for t in tj):continue
                    if any(xc[all_x[s]]>1 or all_x[s] in seen for s in si) or any(yc[all_y[t]]>1 or all_y[t] in seen for t in tj):continue
                    edges=[(s,v,t,classify(records,w,d,s,v,t)) for s in si for t in tj]
                    nwords=sum(len(all_x[s].split()) for s in si);mwords=sum(len(all_y[t].split()) for t in tj)
                    enriched=dict(f,edges=edges,coverage=cov,minTokens=min(nwords,mwords),lengthRatio=min(nwords,mwords)/max(1,nwords,mwords))
                    if extra_features is not None:enriched["minMemberChars"]=min([len(all_x[s].replace(" ","")) for s in si]+[len(all_y[t].replace(" ","")) for t in tj])
                    if lex is not None:
                        # Candidate and every same-shape rival in both full
                        # excerpts compete; never compute a residual-only rank.
                        key=(w,d,v,a,b)
                        if key not in lex_cache:
                            xx=[terms(t) for t in intervals(x,a)];yy=[terms(t) for t in intervals(y,b)];lex_cache[key]=(xx,yy,{})
                        xx,yy,lc=lex_cache[key]
                        def val(u,k):
                            if (u,k) not in lc:lc[u,k]=evidence(xx[u],yy[k],lex)[:2] if d==0 else evidence(yy[k],xx[u],lex)[:2]
                            return lc[u,k]
                        score,count=val(i,j);rivals=[val(u,j)[0] for u in range(len(xx)) if u!=i]+[val(i,k)[0] for k in range(len(yy)) if k!=j and set(range(k,k+b))<=pool[v]]
                        enriched.update(lexScore=float(score),lexCount=count,lexMargin=float(score-max(rivals,default=0.)))
                    fs.append(enriched)
        cases.append(dict(w=w,g=g,d=d,name=name,fullGold=prev['fullGold'],poolGold=prev['poolGold'],expandedGold=prev['expandedGold'],base=base,offers=fs))
    return cases


def admit(offers,p):
    if p is None:return []
    cov,raw,e5,mini,margin,gap,tokens,interior,multi,*extra=p
    chosen=[f for f in offers if f['coverage']>=cov and f['raw']>=raw and f['e5']>=e5 and f['mini']>=mini and f['pathMargin']>=margin and f['flankGap']<=gap and f['minTokens']>=tokens and f['interior']>=interior and (multi or f['span'][2:]==(1,1))]
    if extra:
        count,score,lexmargin,ratio,context=extra
        chosen=[f for f in chosen if f['lexCount']>=count and f['lexScore']>=score and f['lexMargin']>=lexmargin and f['lengthRatio']>=ratio and (not context or f['contextAgreement'])]
    a=Counter();b=Counter()
    for f in chosen:
        a.update({s for s,v,t,r in f['edges']});b.update({(v,t) for s,v,t,r in f['edges']})
    return [f for f in chosen if all(a[s]==b[v,t]==1 for s,v,t,r in f['edges'])]


def evaluate(cases,p,detail=False):
    keys=('fullGold','poolGold','expandedGold','baselineCorrect','baselineWrong','baselineUnknown','addCorrect','addWrong','addUnknown','addSpans','addMultiSpans');total=Counter();works=defaultdict(Counter);scenarios=defaultdict(Counter);unique=set();changes=[];spans=set()
    for c in cases:
        w,g,d,n=(c[k] for k in ('w','g','d','name'));z=Counter({k:c[k] for k in keys[:3]});z.update('baseline'+t.title() for t in c['base'].values())
        for f in admit(c['offers'],p):
            z['addSpans']+=1;z['addMultiSpans']+=int(f['span'][2:]!=(1,1));span=[]
            for s,v,t,truth in f['edges']:
                z['add'+truth.title()]+=1
                if truth=='correct':unique.add((w,s,t) if d==0 else (w,t,s))
                span.append((s,v,t,truth))
                if detail:changes.append((w,g,d,n,s,v,t,truth))
            if detail:spans.add((w,g,d,n,*f['span'],tuple(span)))
        total.update(z);works[w].update(z);scenarios[n].update(z)
    counts=lambda x:{k:x[k] for k in keys};t=counts(total);t.update(uniqueCorrect=len(unique),newWrong=t['addWrong'],newUnknown=t['addUnknown'],lostCorrect=0,safe=not(t['addWrong'] or t['addUnknown']))
    return dict(totals=t,perWork={w:counts(z) for w,z in works.items()},perScenario={n:counts(z) for n,z in scenarios.items()},changedEdges=sorted(changes),changedSpans=sorted(spans)) if detail else t


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument('stage',choices=('development','refinement','qualification','whole-development','whole-qualification'))
    for k in ('source','alibi','e5','minilm','labse','cache','guard','rescue','parent','refined','historical','human'):p.add_argument(k,type=Path)
    p.add_argument('--threads',type=int,default=4);p.add_argument('--frozen',type=Path);p.add_argument('--first',type=Path);p.add_argument('--overlap-lexical',type=Path);p.add_argument('--compare-historical',action='store_true');p.add_argument('--conservative',type=Path);a=p.parse_args();gp,rp,gs,rs=frozen_policies(a)
    parent=a.parent.read_bytes();ref=a.refined.read_bytes();hist=a.historical.read_bytes();human=a.human.read_bytes();ph=json.loads(parent);pr=json.loads(ref);h=json.loads(hist);f=json.loads(human);ap=pr['additionPolicy'];parent_id=development_receipt_digest(parent)
    require(pr['parentSha256']==parent_id and ph['selected']['addition']==ap and f['stage']=='human-transfer' and f['frozenSha256']==digest(hist) and f['selected']==h['selected'] and f['parentSha256']==parent_id and f['refinedSha256']==digest(ref) and f['guardSha256']==gs and f['rescueSha256']==rs and f['e5Pins']==MODEL_PINS and f['minilmPins']==MINILM_PINS and f['labsePins']==LABSE_PINS and not f['report']['totals']['safe'],'Wrong previous human freeze')
    identity=dict(parentSha256=parent_id,refinedSha256=digest(ref),historicalSha256=digest(hist),humanFailureSha256=digest(human),guardSha256=gs,rescueSha256=rs,labsePins=LABSE_PINS,e5Pins=MODEL_PINS,minilmPins=MINILM_PINS)
    freeze=None;grid=None;lex=None;lex_audit=None;first=None;whole=a.stage.startswith('whole-');qual=a.stage.endswith('qualification')
    if a.stage!='development':
        require(a.first is not None,'First failed path search receipt required');first_raw=a.first.read_bytes();first=json.loads(first_raw);require(first['stage']=='development' and first['selected'] is None and all(first[k]==v for k,v in identity.items()),'Wrong first path search');identity['firstPathSha256']=digest(first_raw)
        lex,lex_audit=lexical_training(a.source);identity['lexicalTraining']=lex_audit
    if whole:
        require(a.overlap_lexical is not None,'Preserve failed overlapping lexical search');raw=a.overlap_lexical.read_bytes();lr=json.loads(raw);require(lr['stage']=='refinement' and lr['selected'] is None and all(lr[k]==v for k,v in identity.items()),'Wrong overlap lexical receipt')
        identity.update(overlapLexicalSha256=digest(raw),protocol='complete-cuts-different-work-decoys-v1',overlapAudit=audit_overlap(a.source,f),pathProtocol=dict(floors=list(PATH_FLOORS),gap=GAP,splitPenalty=SPLIT_PENALTY,shapes=[list(x) for x in SHAPES],mixedCoverageLead=.05),trainingWorks=list(LEX_WORKS),developmentWorks=list(HUMAN_WORKS),qualificationWorks=list(HUMAN_QUAL_WORKS))
    if qual:
        require(a.frozen is not None,'Freeze before qualification');raw=a.frozen.read_bytes();fr=json.loads(raw);require(fr['stage']==('whole-development' if whole else 'refinement') and all(fr[k]==v for k,v in identity.items()),'Wrong new freeze');policy=fr['selected'];require(policy is not None and tuple(policy) in (GRID+REFINE_GRID if whole else REFINE_GRID),'No safe selected policy');freeze=digest(raw)
    conservative=None;conservative_sha=None
    if a.conservative is not None:
        require(whole and qual and not a.compare_historical,'Conservative lane only on corrected qualification');cr=a.conservative.read_bytes();cf=json.loads(cr);require(cf['stage']=='conservative-predeclared' and cf['parentSha256']==freeze and cf['selected']==[.30,.75,.85,.50,.05,4,8,8,True] and cf['developmentRow'] in fr['grid'] and cf['developmentRow'][0]==cf['selected'] and cf['developmentRow'][1]>0 and cf['developmentRow'][3]==cf['developmentRow'][4]==0,'Wrong conservative pre-freeze');conservative=cf['selected'];conservative_sha=digest(cr)
    records,plan,extra,pins=(whole_records if whole else build_human)(a.source,HUMAN_QUAL_WORKS if qual else HUMAN_WORKS);old,_,audit,ctx=prepare(records,plan,extra,a,gp,rp,return_context=True);prev=report(old,None,ap,True)
    if a.compare_historical:
        require(whole,'Historical comparison only on corrected complete cuts')
        _,texts=strings(ctx[1]);lab,la=encode_labse(texts,a.labse,a.cache,a.threads);comparison=earlier_evaluate(feature_cases(records,old,ctx,lab,ap),h['selected'],True)
        print(json.dumps(dict(stage=a.stage,**identity,comparisonOnly=True,sourceRevision=REVISION,sourcePins=pins,coverage={w:r['counts'] for w,r in records.items()},selected=h['selected'],historicalFrozenSha256=digest(hist),pathFrozenSha256=freeze,encodings=dict(old=audit,labse=la),priorTotals=prev['totals'],report=comparison,readerPromotion=False),separators=(',',':')));return
    lab,vec,enc=encode_spans(records,ctx,a)
    if not whole and not qual:require(json.loads(json.dumps(earlier_evaluate(feature_cases(records,old,ctx,lab,ap),h['selected'],True)))==f['report'],'Failed previous human report did not reproduce')
    cases=candidate_cases(records,old,ctx,vec,ap,lex)
    if a.stage=='refinement':
        replay=[(policy,*[t[k] for k in ('uniqueCorrect','addCorrect','addWrong','addUnknown','addMultiSpans')]) for policy,t in ((q,evaluate(cases,q)) for q in GRID)]
        require(json.loads(json.dumps(replay))==first['grid'],'First path grid did not reproduce')
    if not qual:
        rows=[(policy,evaluate(cases,policy)) for policy in (GRID+REFINE_GRID if whole else GRID if a.stage=='development' else REFINE_GRID)];eligible=[(q,t) for q,t in rows if t['safe'] and t['uniqueCorrect']];policy=max(eligible,key=lambda v:(v[1]['uniqueCorrect'],v[1]['addCorrect'],v[0][0],v[0][1],v[0][2],v[0][3],v[0][4],-v[0][5],v[0][6],v[0][7],not v[0][8],*v[0][9:]))[0] if eligible else None;grid=[(p,*[t[k] for k in ('uniqueCorrect','addCorrect','addWrong','addUnknown','addMultiSpans')]) for p,t in rows]
    extra_report={} if conservative is None else dict(conservativeFrozenSha256=conservative_sha,conservativePolicy=conservative,conservativeReport=evaluate(cases,conservative,True))
    print(json.dumps(dict(stage=a.stage,**identity,**extra_report,sourceRevision=REVISION,sourcePins=pins,sourceLicense='TransRead CES annotations/database CC BY-SA 4.0',labseRevisions=LABSE_REVISIONS,coverage={w:r['counts'] for w,r in records.items()},reference='Human CES complete original cuts; true null groups; different-work absent control; synthetic displacement' if whole else 'Human CES complete groups; independently clipped overlapping excerpts; partial groups unknown; synthetic displacement',pathFloors=PATH_FLOORS,pathGap=GAP,splitPenalty=SPLIT_PENALTY,selected=policy,frozenSha256=freeze,gridColumns=['policy','uniqueCorrect','addCorrect','addWrong','addUnknown','addMultiSpans'],grid=grid,encodings=dict(old=audit,spans=enc),priorTotals=prev['totals'],report=evaluate(cases,policy,True),readerPromotion=False),separators=(',',':')))


if __name__=='__main__':main()
