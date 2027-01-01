"""Translator-disjoint MAC human span recovery; local inference, no corpus output."""
import argparse
from collections import Counter, defaultdict
from hashlib import sha1
from itertools import product
import json
from pathlib import Path
from xml.etree import ElementTree as ET

import numpy as np

from benchmark_ces_path_consensus import (
    admit, candidate_cases, encode_spans, evaluate as prior_evaluate,
    whole_records, HUMAN_WORKS, HUMAN_QUAL_WORKS, LABSE_PINS, MODEL_PINS, MINILM_PINS,
)
from benchmark_displaced_verse_windows import shifted_plans
from benchmark_semantic_window_expansion import record, prepare, frozen_policies
from benchmark_ces_lexical_residual import require
from benchmark_alibi_semantic_residual import digest

REVISION = '64858bb9b679e0954326a959931b30860599c6a0'
# Whole books and translator teams disjoint, using the corpus's six dev samples.
MAC_DEV = ('001', '002', '003')
MAC_QUAL = ('004', '005', '006')
# Source, target, final reconciled annotation (Git blob SHA-1).
PINS = {
 '001': ('fee0dca813aa8aa579c0d8322a6b1df7eae5eabf','764a41fa991b91eccf8f79a8b1fefea584e1d0b5','b43bacfbfc2990b6c3952f6e8fa19d4521213b7c'),
 '002': ('7e158261bd42724b9ceb3d89240d08f799ccb39d','37625104f5c8593c6e39c9a9b1cc0d00a08bf618','e1cc716ef6fcf5bd9cd0fedf859abd306b16c7b0'),
 '003': ('c3ed6a8cc155fc6752871265559613560e0fe033','d1bcf3119dde2a40d93116092e9c018ff86f1d0b','d2334568e0b0446bcb40c8b5f3e7d07db581895f'),
 '004': ('7a074974f3d6bc68a52126531f524d59d1b26470','80b3bb1f2d17e849245cbdfa9410f669f1f8065f','eb0f2f33eb1d1520e4ceded44c60cbebbc0c6ef0'),
 '005': ('2c03bbbedadbcffb4c878447b9d78008a05b1a2e','adaa560367fd21ef8fa65926da5493d5a525344f','e4ef465c374144849106070af96d1c74a598b953'),
 '006': ('33da67b1c8f9fe35378e66e2457ecd0dbb77d153','ff9a8dae55ac8e1da86cfba8fc8ed7375a2481ab','73d39c77b719866188d1cdba14abbc73dcc8e0eb'),
}
# First corpus-test chapter for each of the three held-out translator teams.
# Chosen by metadata order, without reading any correspondence scores.
MAC_FURTHER=('013','017','021')
FURTHER_PINS={
 '013':('e037c7d68b3102aeff34f907225b5a561fdb87f7','89a763873ee95b3d8b8c5a7cdbbee0638655853f','41d075f0a9f59446c3bd7e729c5e4fab823662f5'),
 '017':('7820faa596dc3e519b2180e357bec8ebfc351186','7f2b16ba7e1ed3398d45649e2687b54561e7d7af','bc7ad7d729e27457c616fff8ea71c6cceed40e25'),
 '021':('63d58242a7f3346aa1f506c61328cf7962dcdfc9','5f3db1d317ec05ee37c077751df19d2d28c26b1c','9bd0f2a86fbebc06cc4ef4d473f0249a56713f05'),
}
CONSERVATIVE = (.30,.75,.85,.50,.05,4,8,8,True)
# Document coverage, joined model floors, both bridge margins, flank gap, minimum
# normalized characters in EACH member, minimum component LaBSE, E5, MiniLM,
# min improvement of full join over best constituent pair in both models,
# min full-document reciprocal same-shape lead in both models.
GRID = tuple(product((.15,.30),(.60,.70,.75),(.80,.85),(.25,.40),
                     (.02,.04), (4,8), (4,8), (.30,.45), (.65,.72),
                     (.05,.15), (-.02,.0,.02), (-.02,.0,.02)))
# Fixed fallback predeclared, not selected from the holdout.
FALLBACK = (.15,.70,.80,.25,.04,4,4,.45,.72,.15,.0,.0)
# Separate script-neutral 1:1 lane: unlike whitespace word counts, this does
# not implicitly exclude unsegmented Chinese. Same exact group gate.
SINGLE_GRID = tuple(product((.15,.30),(.65,.75,.85),(.80,.85),(.30,.50),
                           (.025,.05), (4,8), (8,16), (.0,.025,.05), (False,True)))
SINGLE_FALLBACK = (.30,.75,.85,.50,.05,4,16,.025,True)


def blob_id(b):
    return sha1(b'blob '+str(len(b)).encode()+b'\0'+b).hexdigest()


def parse_intertext(zh, en, annotation, names):
    docs=[];indices=[]
    for raw in (zh,en):
        sentences=list(ET.fromstring(raw).iter('s'))
        ids=[s.attrib['id'] for s in sentences]
        text=[''.join(s.itertext()).strip() for s in sentences]
        require(len(ids)==len(set(ids)) and all(text),'Invalid sentence IDs or empty sentence')
        docs.append(text);indices.append({k:i for i,k in enumerate(ids)})
    root=ET.fromstring(annotation)
    require(root.attrib.get('fromDoc')==names[0] and root.attrib.get('toDoc')==names[1],
            'Annotation document identity mismatch')
    groups=[]
    for link in root.findall('link'):
        require(link.attrib.get('status')=='man','Non-manually verified alignment')
        # InterText uses toDoc;fromDoc in xtargets (English;Chinese).
        tgt,src=link.attrib['xtargets'].split(';')
        g=tuple(tuple(indices[d][k] for k in keys.split()) for d,keys in enumerate((src,tgt)))
        require(any(g) and all(len(set(x))==len(x) for x in g),'Empty or repeated link')
        groups.append(g)
    require(groups,'Empty annotation')
    return docs,groups


def mac_records(root, ids, further=False):
    records={}
    for i in ids:
        split,pins=('test',FURTHER_PINS) if further else ('dev',PINS)
        base=f'{split}-anno.{i}'
        names=(base+'_zh.xml',base+'_en.xml',base+'_zh.'+i+'_en.xml')
        raw=[(root/split/'intertext'/n).read_bytes() for n in names]
        require(tuple(map(blob_id,raw))==pins[i],'Incorrect source pin: '+i)
        docs,groups=parse_intertext(*raw,names)
        records['MAC-test-'+i if further else 'MAC-'+i]=record(docs,groups,dict(zip(names,map(digest,raw))),4)
    plan,extra=shifted_plans(records)
    return records,plan,extra


def extra_features(mats,edge,removed):
    i,j,a,b=edge
    # Every constituent must independently have semantic support. Joining one
    # matched unit to an unrelated unit cannot pass just on the joined score.
    parts=[m[1,1][i:i+a,j:j+b] for m in mats]
    join=[float(m[a,b][i,j]) for m in mats]
    # Compare against every same-shape rival sharing the exact source or target
    # span, NOT just residual slots. Withheld units are never valid rivals.
    leads=[]
    for m in mats[:2]:
        shape=m[a,b];row=shape[i].copy();col=shape[:,j].copy()
        row[j]=-np.inf;col[i]=-np.inf
        for k in removed:row[max(0,k-b+1):min(len(row),k+1)]=-np.inf
        leads.append(float(shape[i,j]-max(row.max(initial=-2.),col.max(initial=-2.),-2.)))
    if (a,b)==(1,1):return dict(reciprocalLead=min(leads))
    return dict(partRaw=float(parts[0].min()),partE5=float(parts[1].min()),
                partMini=float(parts[2].min()),
                gain=min(join[k]-float(parts[k].max()) for k in (0,1)),
                reciprocalLead=min(leads))


def qualify_cases(cases,records,single=False):
    """Preserve old links; annotate complete-group exactness only for evaluation."""
    out=[]
    for c in cases:
        base=dict(c['base'])
        for f in admit(c['offers'],CONSERVATIVE):
            base.update(((s,v,t),truth) for s,v,t,truth in f['edges'])
        us={s for s,v,t in base};ut={(v,t) for s,v,t in base};offers=[]
        for f in c['offers']:
            i,j,a,b=f['span']
            if ((a,b)==(1,1))!=single or any(s in us or (v,t) in ut for s,v,t,r in f['edges']):continue
            w,d=c['w'],c['d']
            v=f['edges'][0][1]
            exact=False
            if w==v and all(r=='correct' for s,v,t,r in f['edges']):
                r=records[w];k=r['ids'][d][i]
                exact=(set(range(i,i+a))=={s for s,gid in r['ids'][d].items() if gid==k}
                   and set(range(j,j+b))=={t for t,gid in r['ids'][1-d].items() if gid==k})
            offers.append(dict(f,exactGroup=exact))
        out.append(dict(c,base=base,offers=offers))
    return out


def accepted(offers,p):
    if p is None:return []
    if len(p)==9:
        cov,raw,e5,mini,margin,gap,chars,lead,context=p
        maybe=[f for f in offers if f['coverage']>=cov and f['raw']>=raw and f['e5']>=e5
           and f['mini']>=mini and f['pathMargin']>=margin and f['flankGap']<=gap
           and f['minMemberChars']>=chars and f['reciprocalLead']>=lead
           and (not context or f['contextAgreement'])]
    else:
        cov,raw,e5,mini,margin,gap,chars,pr,pe,pm,gain,lead=p
        maybe=[f for f in offers if f['coverage']>=cov and f['raw']>=raw and f['e5']>=e5
       and f['mini']>=mini and f['pathMargin']>=margin and f['flankGap']<=gap
       and f['minMemberChars']>=chars and f['partRaw']>=pr and f['partE5']>=pe
       and f['partMini']>=pm and f['gain']>=gain and f['reciprocalLead']>=lead]
    a=Counter();b=Counter()
    for f in maybe:
        a.update({s for s,v,t,r in f['edges']});b.update({(v,t) for s,v,t,r in f['edges']})
    return [f for f in maybe if all(a[s]==b[v,t]==1 for s,v,t,r in f['edges'])]


def score(cases,p):
    keys=('correct','wrong','unknown','incomplete','exactGroups','groups')
    total=Counter();work=defaultdict(Counter);scenario=defaultdict(Counter);unique=set()
    for c in cases:
        s=Counter();w,d=c['w'],c['d']
        for f in accepted(c['offers'],p):
            s['groups']+=1;s['exactGroups']+=f['exactGroup']
            for i,v,j,truth in f['edges']:s[truth]+=1
            if f['exactGroup']:
                i,j,a,b=f['span'];unique.add((w,i,j,a,b) if d==0 else (w,j,i,b,a))
            elif all(r=='correct' for i,v,j,r in f['edges']):s['incomplete']+=1
        total.update(s);work[w].update(s);scenario[c['name']].update(s)
    counts=lambda x:{k:x[k] for k in keys}
    return dict(**counts(total),distinctExactGroups=len(unique),newWrong=total['wrong'],
                newUnknown=total['unknown'],lostCorrect=0,
                safe=not(total['wrong'] or total['unknown'] or total['incomplete']),
                perWork={w:counts(z) for w,z in work.items()},
                perScenario={w:counts(z) for w,z in scenario.items()})


def verify_union(split_cases,single_cases,sp,sip):
    """Check actual endpoint disjointness before combining frozen lane counts."""
    for a,b in zip(split_cases,single_cases,strict=True):
        require((a['w'],a['g'],a['d'],a['name'],a['base'])==
                (b['w'],b['g'],b['d'],b['name'],b['base']),'Lane baseline mismatch')
        def endpoints(c,p):
            fs=accepted(c['offers'],p)
            return ({s for f in fs for s,v,t,r in f['edges']},
                    {(v,t) for f in fs for s,v,t,r in f['edges']})
        x,y=endpoints(a,sp),endpoints(b,sip)
        require(not(x[0]&y[0] or x[1]&y[1]),'Cross-lane endpoint collision')
    one,two=score(split_cases,sp),score(single_cases,sip)
    total={k:one[k]+two[k] for k in ('correct','wrong','unknown','incomplete','exactGroups','groups','distinctExactGroups','newWrong','newUnknown','lostCorrect')}
    total.update(safe=one['safe'] and two['safe'],noCrossLaneCollisions=True)
    for k in ('perWork','perScenario'):
        require(one[k].keys()==two[k].keys(),'Lane roster mismatch')
        total[k]={w:{n:v+two[k][w][n] for n,v in vals.items()} for w,vals in one[k].items()}
    return total


def build(records,plan,extra,args,gp,rp,ap):
    old,_,audit,ctx=prepare(records,plan,extra,args,gp,rp,return_context=True)
    _,vec,enc=encode_spans(records,ctx,args)
    cases=candidate_cases(records,old,ctx,vec,ap,extra_features=extra_features)
    # No protected source sentences or annotated payload in output.
    selected=qualify_cases(cases,records,args.single)
    if args.joint_single_frozen:selected=(selected,qualify_cases(cases,records,True))
    return selected,dict(old=audit,spans=enc),prior_evaluate(cases,CONSERVATIVE)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('stage',choices=('development','qualification','further-qualification','ces-dev-replay','ces-qualification'))
    for k in ('mac','ces','alibi','e5','minilm','labse','cache','guard','rescue','refined','conservative'):p.add_argument(k,type=Path)
    p.add_argument('--threads',type=int,default=4);p.add_argument('--frozen',type=Path);p.add_argument('--single',action='store_true');p.add_argument('--joint-single-frozen',type=Path);args=p.parse_args()
    policies,fallback=(SINGLE_GRID,SINGLE_FALLBACK) if args.single else (GRID,FALLBACK)
    gp,rp,gs,rs=frozen_policies(args);ref=args.refined.read_bytes();fr=json.loads(ref);cr=args.conservative.read_bytes();cf=json.loads(cr)
    require(fr['guardSha256']==gs and fr['rescueSha256']==rs and digest(ref)=='c7e5dffb34dbc8c2a4bc37035be117e184c2914f6e9de01f8be20ff99fea09a9','Wrong prior baseline')
    require(tuple(cf['selected'])==CONSERVATIVE and digest(cr)=='a5a9942b45f95b4130bb949dbdae32f196255c85002d479e3638088b0c548881','Wrong conservative receipt')
    identity=dict(macRevision=REVISION,macDev=list(MAC_DEV),macQualification=list(MAC_QUAL),macBlobPins={k:list(v) for k,v in PINS.items()},guardSha256=gs,rescueSha256=rs,refinedSha256=digest(ref),conservativeSha256=digest(cr),e5Pins=MODEL_PINS,minilmPins=MINILM_PINS,labsePins=LABSE_PINS,gridSize=len(policies),fallback=list(fallback))
    if args.single:identity["lane"]="character-aware-exact-single"
    qual=args.stage.endswith('qualification') or args.stage=='ces-dev-replay'
    frozen=None
    if qual:
        require(args.frozen is not None,'Freeze development before replay')
        raw=args.frozen.read_bytes();f=json.loads(raw)
        require(f['stage']=='development' and all(f[k]==v for k,v in identity.items()),'Wrong frozen MAC split')
        policy=f['selected'];frozen=digest(raw);require(policy is None or (tuple(policy) in policies and f['grid']['selectedRow'][0]==policy and f['grid']['selectedRow'][1]>0 and not any(f['grid']['selectedRow'][3:])), 'Invalid selected policy or unsafe development row')
    joint=None
    if args.joint_single_frozen:
        require(qual and not args.single,'Joint verification requires frozen split and single lanes')
        raw=args.joint_single_frozen.read_bytes();sf=json.loads(raw);si=dict(identity,gridSize=len(SINGLE_GRID),fallback=list(SINGLE_FALLBACK),lane='character-aware-exact-single')
        require(sf['stage']=='development' and all(sf[k]==v for k,v in si.items()) and tuple(sf['selected']) in SINGLE_GRID and sf['grid']['selectedRow'][0]==sf['selected'] and sf['grid']['selectedRow'][1]>0 and not any(sf['grid']['selectedRow'][3:]),'Wrong single freeze')
        joint=(sf['selected'],digest(raw))
    if args.stage.startswith('ces'):
        records,plan,extra,_=whole_records(args.ces,HUMAN_WORKS if args.stage=='ces-dev-replay' else HUMAN_QUAL_WORKS)
    elif args.stage=='further-qualification':
        records,plan,extra=mac_records(args.mac,MAC_FURTHER,True)
    else:
        records,plan,extra=mac_records(args.mac,MAC_QUAL if qual else MAC_DEV)
    cases,enc,prior=build(records,plan,extra,args,gp,rp,fr['additionPolicy'])
    joint_report={}
    if joint is not None:
        cases,singles=cases
        joint_report=dict(singleFrozenSha256=joint[1],singlePolicy=joint[0],jointReport=verify_union(cases,singles,policy,joint[0]),jointFallbackReport=verify_union(cases,singles,FALLBACK,SINGLE_FALLBACK))
    if args.stage=='further-qualification':joint_report.update(furtherWorks=list(MAC_FURTHER),furtherBlobPins=FURTHER_PINS)
    rows=None
    if not qual:
        rows=[];best=None;policy=None
        for q in policies:
            t=score(cases,q);row=[list(q),t['distinctExactGroups'],t['correct'],t['wrong'],t['unknown'],t['incomplete']]
            rows.append(row)
            if t['safe'] and t['distinctExactGroups']:
                key=(t['distinctExactGroups'],t['correct'],q[4],q[-1],q[-2],q[0],q[1],q[2],q[3],-q[5],q[6],*q[7:]) if args.single else (t['distinctExactGroups'],t['correct'],q[4],q[-1],q[-2],q[7],q[8],q[9],q[0],q[1],q[2],q[3],-q[5],q[6])
                if best is None or key>best:best=key;policy=q
        # Aggregate grid SHA and counts rather than oversized score dumps.
        grid=dict(rows=len(rows),sha256=digest(json.dumps(rows,separators=(',',':')).encode()),safePositive=sum(r[1]>0 and not any(r[3:]) for r in rows),selectedRow=next((r for r in rows if r[0]==list(policy)),None) if policy else None)
    else:grid=None
    print(json.dumps(dict(stage=args.stage,**identity,sourcePins={w:r['pins'] for w,r in records.items()},coverage={w:r['counts'] for w,r in records.items()},frozenSha256=frozen,selected=policy,grid=grid,encodings=enc,prior=prior,report=score(cases,policy),fallbackReport=score(cases,fallback),**joint_report,readerPromotion=False),separators=(',',':')))


if __name__=='__main__':main()
