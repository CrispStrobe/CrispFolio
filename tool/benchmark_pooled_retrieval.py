"""Frozen four-profile pooled retrieval and externally cited span test.

Previous identity qualification is development here. Fresh four translators
and the 17 closed Bos milestone intervals are held out; selection never
loads them. All text/vectors local; no reader promotion.
"""
import argparse
import base64
import gzip
import io
from dataclasses import dataclass
from itertools import product
import json
from pathlib import Path
import numpy as np

from benchmark_tatoeba_retrieval import MODEL,digest,json_bytes
from benchmark_hierarchical_identity import load as prior_load, PRIOR, pack, PINS as IDENTITY_PINS
from benchmark_length_support import DEV as CHAPTER_DEV, QUAL as CHAPTER_QUAL, load_panel, PINS as CHAPTER_PINS
from prepare_pooled_retrieval import WORKS,STRATA,WINDOWS
from semantic_hierarchical_retrieval import evidence as pair_evidence
from semantic_centered_comparability import apply as centered_apply
from semantic_excerpt_comparability import anchor_evidence,balanced_unit_scores
from semantic_pooled_retrieval import evidence,features,choices

PINS=("dc9d1f737363b4ca2658b58272e58e6a1f4068bce97a45484b176ea8997e01f2",
      "c357be78d2edbf681cc1b550f8b464cf63b79f6cd14795c79db7b0db7084b24d")
PROFILES=("full","partial","short","span")
RULE=("Select independently for full, partial, short and span profiles, only on "
      "previously examined identity and chapter-reference panels. Recompute pooled "
      "window CSLS and per-work maxima after every omitted source/target work. "
      "Select a candidate replacement or add-only rescue only if EVERY case adds "
      "zero wrong edges and loses zero prior correct edges, then maximize gained "
      "correct edges, then minimize wrong edges, then stable grid order. The "
      "explicit null competes with every potential identity. Freeze before fresh "
      "translator-isolated witnesses and editorially cross-referenced spans; "
      "require no added false links, no lost prior correct, and positive recall gain "
      "in each promoted profile. No reader promotion even on qualification.")
FIELDS=("cases","gold","baselineCorrect","baselineWrong","correct","wrong",
        "gainedCorrect","lostCorrect","newWrong","absentAccepted")


@dataclass(frozen=True)
class Case:
    name:str
    profile:str
    source:tuple
    target:tuple
    pool:object
    prior:frozenset


def fresh_load(root):
    mb=(root/"encoding.json").read_bytes();ub=(root/"units.json").read_bytes()
    if (digest(mb),digest(ub))!=PINS:raise ValueError("Wrong fresh input")
    strings=[r["source"] for r in json.loads(mb)["pairs"]["windows"]["rows"]]
    if len(set(strings))!=len(strings):raise ValueError("Duplicate manifest")
    vr=(root/"vectors.jsonl").read_bytes();rows=[json.loads(line) for line in vr.splitlines()]
    header={"format":"crispfolio-semantic-diagnostic-v1","inputSha256":PINS[0],
       "modelSha256":MODEL,"prompt":"query: ","count":len(strings),"sequenceSha256":digest(json_bytes(strings))}
    if len(rows)!=len(strings)+1 or rows[0]!=header:raise ValueError("Incomplete/wrong vector cache")
    vec={}
    for i,r in enumerate(rows[1:]):
        v=np.asarray(r["vector"],dtype=np.float64)
        if r["index"]!=i or r["truncated"] is not False or v.shape!=(384,) or not np.isfinite(v).all() or abs(np.linalg.norm(v)-1)>1e-4:
            raise ValueError("Invalid/truncated vector")
        vec[strings[i]]=v
    u=json.loads(ub)
    if tuple(u["works"])!=WORKS:raise ValueError("Wrong fresh roster")
    def side(groups):
        if len(groups)!=STRATA or any(len(g)!=WINDOWS for g in groups):raise ValueError("Wrong strata")
        return [np.stack([vec[w] for w in g]) for g in groups]
    works={w:(side(p["ar"]),side(p["la"])) for w,p in u["works"].items()}
    spans={}
    for row in u["spans"]:
        key=row["id"]
        if key in spans:raise ValueError("Duplicate interval")
        spans[key]=tuple(np.stack([vec[w] for w in row[l]]) for l in ("ar","la"))
    if len(spans)!=17:raise ValueError("Wrong interval census")
    return works,spans,{"manifestSha256":PINS[0],"unitsSha256":PINS[1],"vectorSha256":digest(vr),
              "modelSha256":MODEL,"uniqueVectors":len(strings),"truncatedVectors":0}


def downsample(works):
    """Align the development census with fresh 16 parents, two windows each."""
    return {w:tuple([p[len(p)*i//STRATA][:WINDOWS] for i in range(STRATA)] for p in sides)
            for w,sides in works.items()}


def identity_prior(a,b):
    prior=set()
    for i,x in enumerate(a):
        av,ag=pack(x)
        for j,y in enumerate(b):
            bv,bg=pack(y)
            ev=pair_evidence(av,bv,ag,bg,max_cells=4096)
            if centered_apply(ev.centered,PRIOR)["passed"]:prior.add((i,j))
    return prior


def make_case(name,profile,source,target,aa,bb,prior):
    # All labels are reserved for later metrics; the model sees just vectors.
    return Case(name,profile,tuple(source),tuple(target),
                evidence(aa,bb,max_cells=4096),
                frozenset((source[i],target[j]) for i,j in prior))


def identity_cases(work,prefix):
    names=list(work);sides=list(work.values())
    scenarios={
        "full":("full",[a for a,b in sides],[b for a,b in sides]),
        "source-first-half":("partial",[a[:STRATA//2] for a,b in sides],[b for a,b in sides]),
        "target-last-half":("partial",[a for a,b in sides],[b[-STRATA//2:] for a,b in sides]),
        "short-source":("short",[a[:3] for a,b in sides],[b for a,b in sides]),
        "short-target":("short",[a for a,b in sides],[b[-3:] for a,b in sides]),
    }
    out=[]
    for name,(profile,a,b) in scenarios.items():
        prior=identity_prior(a,b)
        ix=list(range(len(names)))
        rosters=[("complete",ix,ix)]+[(f"omit-{side}-{i}",
                  [j for j in ix if side!="source" or j!=i],
                  [j for j in ix if side!="target" or j!=i])
                  for side in ("source","target") for i in ix]
        for tag,ai,bi in rosters:
            out.append(make_case(f"{prefix}/{name}/{tag}",profile,
                [names[i] for i in ai],[names[i] for i in bi],[a[i] for i in ai],
                [b[i] for i in bi],{(x,y) for x,i in enumerate(ai) for y,j in enumerate(bi) if (i,j) in prior}))
    return out


def _span_windows(v):
    # Uniformly retain at most six original windows per longer chapter.
    # No length-specific selection by model scores.
    n=len(v);ix=list(range(n)) if n<=6 else [i*(n-1)//5 for i in range(6)]
    return [v[i:i+1] for i in ix]


def span_cases(spans,prefix):
    names=list(spans)
    a=[_span_windows(x) for x,y in spans.values()];b=[_span_windows(y) for x,y in spans.values()]
    ix=list(range(len(names)))
    rosters=[("complete",ix,ix),("source-omissions",[i for i in ix if i%3],ix),
        ("target-omissions",ix,[i for i in ix if i%3]),
        ("disjoint",ix[:len(ix)//2],ix[len(ix)//2:])]
    out=[]
    for tag,ai,bi in rosters:
        aa=[a[i] for i in ai];bb=[b[i] for i in bi]
        av,ag=pack([np.vstack(x) for x in aa]);bv,bg=pack([np.vstack(y) for y in bb])
        base=anchor_evidence(balanced_unit_scores(av@bv.T,ag,bg))
        prior={(i,j) for i,j,_,_ in base.anchors}
        out.append(make_case(f"{prefix}/{tag}","span",[names[i] for i in ai],
                    [names[i] for i in bi],aa,bb,prior))
    return out


def dev_inputs(old_dev,old_qual,historical):
    cases=[];audits={}
    for name,root in (("development",old_dev),("qualification",old_qual)):
        work,audits["identity/"+name]=prior_load(name,root)
        cases+=identity_cases(downsample(work),"previous-"+name)
    for name in (*CHAPTER_DEV,CHAPTER_QUAL):
        aa,bb,audits["span/"+name]=load_panel(name,historical/("causis" if name=="causis-replay" else name))
        ar={next(iter(r)):v for r,v in aa if len(r)==1}
        la={next(iter(r)):v for r,v in bb if len(r)==1}
        refs=[r for r in ar if r in la]
        if len(refs)>12:refs=[refs[i*(len(refs)-1)//11] for i in range(12)]
        if len(refs)<4:raise ValueError("Too few cited spans")
        cases+=span_cases({r:(ar[r],la[r]) for r in refs},name)
    return cases,audits


def policies(profile):
    # Finite, predeclared grid. Extent and distinct minimum are separately
    # calibrated for shorter/asymmetric pools; span candidates may be one
    # real short window. Null scores are NOT probabilities.
    extents=("balanced",) if profile=="full" else ("balanced","shorter")
    group_min=(2,3) if profile=="full" else ((1,2) if profile in ("short","span") else (2,3))
    return [dict(scale=s,rawFloor=f,scaleFloor=z,margin=m,extent=e,kind=k,
                 minimumGroups=g,nullScore=n,workMargin=w,combine=c)
        for s,f,z,m,e,k,g,n,w,c in product(("fine","coarse","both"),(.60,.70,.78),
           (-.025,0.,.025),(0.,.01),extents,("vote","affinity","mixed"),
           group_min,(0.,.05,.15),(.0,.025),("rescue","replace"))]


def feature_key(p):
    return tuple(p[k] for k in ("scale","rawFloor","scaleFloor","margin","extent","kind"))


def compute(pool,key):
    s,f,z,m,e,k=key
    return features(pool,scale=s,raw_floor=f,scale_floor=z,margin=m,extent=e,kind=k)


def candidate(case,state,p):
    scores,votes=state
    out={(case.source[i],case.target[j]) for i,j in choices(scores,votes,
            minimum_groups=p["minimumGroups"],null_score=p["nullScore"],work_margin=p["workMargin"])}
    return out


def result(case,state,p):
    out=candidate(case,state,p)
    return out|case.prior if p["combine"]=="rescue" else out


def metrics(case,edges):
    gold={(x,x) for x in set(case.source)&set(case.target)}
    old=set(case.prior)
    return dict(cases=1,gold=len(gold),baselineCorrect=len(old&gold),baselineWrong=len(old-gold),
        correct=len(edges&gold),wrong=len(edges-gold),gainedCorrect=len((edges-old)&gold),
        lostCorrect=len((old-edges)&gold),newWrong=len((edges-old)-gold),
        absentAccepted=sum(a not in case.target or b not in case.source for a,b in edges))


def evaluate(cases,p,cache=None,details=False):
    totals=dict.fromkeys(FIELDS,0);rows={}
    for c in cases:
        key=feature_key(p) if p else None
        if p:
            state=cache[(c.name,key)] if cache is not None else compute(c.pool,key)
            out=result(c,state,p)
        else:out=set(c.prior)
        m=metrics(c,out)
        for k in FIELDS:totals[k]+=m[k]
        if details:
            rows[c.name]={"source":list(c.source),"target":list(c.target),
               "baselinePairs":[list(e) for e in sorted(c.prior)],
               "pairs":[list(e) for e in sorted(out)],**m}
    return totals,rows


def grid_pair(cases,p,cache):
    # Adjacent policies share the same candidate decisions. Compute their
    # replacement/rescue metrics together without repeating work ranking.
    key=feature_key(p)
    rescue=dict.fromkeys(FIELDS,0);replace=dict.fromkeys(FIELDS,0)
    for c in cases:
        out=candidate(c,cache[(c.name,key)],p)
        for total,edges in ((rescue,out|c.prior),(replace,out)):
            m=metrics(c,edges)
            for k in FIELDS:total[k]+=m[k]
    return rescue,replace


def safe(s):
    # Nonnegative casewise counts: zero aggregate means zero in every case.
    return s["lostCorrect"]==s["newWrong"]==0


def select(rows):
    good=[(i,r) for i,r in enumerate(rows) if safe(r)]
    return max(good,key=lambda r:(r[1]["gainedCorrect"],-r[1]["wrong"]),default=(None,None)),len(good)


def encode_grid(rows):
    raw=json_bytes(rows)
    out=io.BytesIO()
    with gzip.GzipFile(fileobj=out,mode="wb",filename="",mtime=0) as f:
        f.write(raw)
    return {"gridEncoding":"gzip+base64-json","gridRows":len(rows),
        "gridSha256":digest(raw),"grid":base64.b64encode(out.getvalue()).decode("ascii")}


def decode_grid(r):
    if r["gridEncoding"]!="gzip+base64-json":raise ValueError("Wrong grid encoding")
    with gzip.GzipFile(fileobj=io.BytesIO(base64.b64decode(r["grid"],validate=True))) as f:
        raw=f.read(2_000_001)
    if len(raw)>2_000_000 or digest(raw)!=r["gridSha256"]:
        raise ValueError("Wrong grid digest/size")
    grid=json.loads(raw)
    if len(grid)!=r["gridRows"]:raise ValueError("Wrong grid census")
    return grid


def compact(d):
    # Convert an already computed local development result to the same
    # compact, reproducible format as the final runner.
    for r in d["profiles"].values():
        if isinstance(r["grid"],list):r.update(encode_grid(r["grid"]))
    return d


def frozen(raw):
    d=json.loads(raw)
    if (d["mode"]!="development" or d["rule"]!=RULE or d["modelSha256"]!=MODEL
        or d["readerPromotion"] is not False or d["fields"]!=list(FIELDS)
        or set(d["profiles"])!=set(PROFILES)):
        raise ValueError("Wrong development receipt")
    expected={"identity/"+k:v for k,v in IDENTITY_PINS.items()}
    expected.update({"span/"+k:CHAPTER_PINS[k] for k in (*CHAPTER_DEV,CHAPTER_QUAL)})
    if set(d["audits"])!=set(expected):raise ValueError("Wrong development audits")
    for k,(m,u) in expected.items():
        a=d["audits"][k]
        if (a["manifestSha256"],a["unitsSha256"])!=(m,u) or a["modelSha256"]!=MODEL or a["truncatedVectors"]!=0:
            raise ValueError("Wrong development input provenance")
    out={}
    for name in PROFILES:
        r=d["profiles"][name];ps=policies(name);g=decode_grid(r)
        if len(g)!=len(ps) or any(len(x)!=len(FIELDS) or any(type(v) is not int or v<0 for v in x) for x in g):
            raise ValueError("Invalid grid")
        rows=[dict(zip(FIELDS,x)) for x in g]
        b=r["baseline"]
        for x in rows:
            if (any(x[k]!=b[k] for k in ("cases","gold","baselineCorrect","baselineWrong"))
                or x["correct"]!=x["baselineCorrect"]+x["gainedCorrect"]-x["lostCorrect"]
                or x["correct"]>x["gold"] or x["wrong"]>x["baselineWrong"]+x["newWrong"]
                or x["newWrong"]>x["wrong"]):
                raise ValueError("Impossible grid census")
        (i,s),n=select(rows);p=ps[i] if i is not None else None
        if r["selected"]!=p or r["summary"]!=(s if p else b) or r["safePolicies"]!=n:
            raise ValueError("Invalid frozen selection")
        out[name]=(p,bool(s and safe(s) and s["gainedCorrect"]>0))
    return out


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("mode",choices=("development","qualification"))
    p.add_argument("--old-dev",type=Path);p.add_argument("--old-qual",type=Path)
    p.add_argument("--historical",type=Path);p.add_argument("--fresh",type=Path)
    p.add_argument("--development-receipt",type=Path);args=p.parse_args()
    if args.mode=="development":
        if not (args.old_dev and args.old_qual and args.historical) or args.fresh or args.development_receipt:
            raise ValueError("Wrong development inputs")
        cases,audits=dev_inputs(args.old_dev,args.old_qual,args.historical)
        extra={}
    else:
        if not args.fresh or not args.development_receipt or args.old_dev or args.old_qual or args.historical:
            raise ValueError("Wrong qualification inputs")
        raw=args.development_receipt.read_bytes();selected=frozen(raw)
        extra={"developmentReceiptSha256":digest(raw)}
        work,spans,audit=fresh_load(args.fresh);audits={"fresh":audit}
        cases=identity_cases(work,"fresh")+span_cases(spans,"Bos-milestones")
    report={}
    for name in PROFILES:
        cc=[c for c in cases if c.profile==name];base=evaluate(cc,None)[0]
        if args.mode=="development":
            ps=policies(name);keys=set(feature_key(p) for p in ps)
            cache={(c.name,key):compute(c.pool,key) for key in keys for c in cc}
            grid=[]
            for i in range(0,len(ps),2):
                if ps[i]["combine"]!="rescue" or ps[i+1]!={**ps[i],"combine":"replace"}:
                    raise ValueError("Unexpected policy order")
                grid.extend(grid_pair(cc,ps[i],cache))
            (i,s),n=select(grid);policy=ps[i] if i is not None else None
            devqual=bool(s and safe(s) and s["gainedCorrect"]>0)
            ext={**encode_grid([[v[f] for f in FIELDS] for v in grid]),"safePolicies":n}
        else:policy,devqual=selected[name];ext={}
        s,rows=evaluate(cc,policy,details=True)
        report[name]={"baseline":base,"selected":policy,"summary":s,"cases":rows,
            "developmentQualified":devqual,"qualificationGate":bool(devqual and safe(s) and s["gainedCorrect"]>0),**ext}
    print(json.dumps({"mode":args.mode,"rule":RULE,"modelSha256":MODEL,
        "audits":audits,"fields":list(FIELDS),"profiles":report,"readerPromotion":False,**extra},indent=1,sort_keys=True))


if __name__=="__main__":main()
