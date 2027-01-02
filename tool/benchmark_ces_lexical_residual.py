"""Model-free, cross-work lexical span corroboration on human CES groups.

No text, learned terms or vectors are returned. This is a separate lexical
baseline, not a replay of E5 or an assertion about reader defaults.
"""
import argparse
from collections import Counter, defaultdict
from hashlib import sha256
from itertools import product
import json
import math
from pathlib import Path
import re
import unicodedata
import xml.etree.ElementTree as ET

import numpy as np
from scipy.optimize import linear_sum_assignment
from scipy.sparse import csr_matrix


REVISION = "12efc3bab7667da6a2757bf14d4025452a1bc31f"
TRAIN = ("JaneEyre", "VoyageAuCentreDeLaTerre")
DEV = ("Emma", "LesTravailleursDeLaMer")
FRESH = ("LaFauteDeLAbbeMouret", "LesConfessions", "TheLastOfTheMohicans")
PINS = {
    "JaneEyre_EN-FR/cut_JaneEyre_en.xml": "5414b9a2f9e2d36c5cafcf818195ae0fef4a87ba",
    "JaneEyre_EN-FR/cut_JaneEyre_fr.xml": "0d00334ccc0c47607e824e47c91138ee71b848bd",
    "JaneEyre_EN-FR/JaneEyre_sent_align_en-fr.xml": "5af437a9e13258e46c3872335d6aaf8fc8775aa9",
    "VoyageAuCentreDeLaTerre_EN-FR/cut_VoyageAuCentreDeLaTerre_en.xml": "48edc1504f7ded8ccd2c38051c2558f61524b519",
    "VoyageAuCentreDeLaTerre_EN-FR/cut_VoyageAuCentreDeLaTerre_fr.xml": "e2170952a490068b5e27dfb4b54832965c164677",
    "VoyageAuCentreDeLaTerre_EN-FR/VoyageAuCentreDeLaTerre_sent_align_en-fr.xml": "8660f0074e565ddffd76de6834282ebb30b62eed",
    "Emma_EN-FR/cut_Emma_en.xml": "9efd6f151fdb9b32ed49827ef996e9c6e1404ff6",
    "Emma_EN-FR/cut_Emma_fr.xml": "5c5efd16387f16c10221052954fcd0aea095afa5",
    "Emma_EN-FR/Emma_sent_align_en-fr.xml": "e0d62cfd0f1832f1d23ef9f296e09733805179ef",
    "LesTravailleursDeLaMer_EN-FR/cut_LesTravailleursDeLaMer_en.xml": "46238d75f19aa3ef8517819d102a073b06521d31",
    "LesTravailleursDeLaMer_EN-FR/cut_LesTravailleursDeLaMer_fr.xml": "d58c839123bec091c080258518744e34d63e80d9",
    "LesTravailleursDeLaMer_EN-FR/LesTravailleursDeLaMer_sent_align_en-fr.xml": "d42dc9f58725d670fb0a6667a212cf52e0ea809b",
    "LaFauteDeLAbbeMouret_EN-FR/cut_LaFauteDeLAbbeMouret_en.xml": "5ff176e2a364b8ed65711cc49be46f52a3c6c23d",
    "LaFauteDeLAbbeMouret_EN-FR/cut_LaFauteDeLAbbeMouret_fr.xml": "279de1f27baca2df71489053987e3a069c083d64",
    "LaFauteDeLAbbeMouret_EN-FR/LaFauteDeLAbbeMouret_sent_align_en-fr.xml": "ebbee137261f249979244a02da59b0aaea176ea8",
    "LesConfessions_EN-FR/cut_LesConfessions_en.xml": "0ae569fe3f8f31b640c8eeeef36db1b78157de3f",
    "LesConfessions_EN-FR/cut_LesConfessions_fr.xml": "69e84fbe845029852c15c5a42f19fffd7a5c42f0",
    "LesConfessions_EN-FR/LesConfessions_sent_align_en-fr.xml": "e0c427c6a3536ce190cc8cd769ae490e17303ab4",
    "TheLastOfTheMohicans_EN-FR/cut_TheLastOfTheMohicans_en.xml": "c0123bf2e312fbe6697a56020908a88572c2649c",
    "TheLastOfTheMohicans_EN-FR/cut_TheLastOfTheMohicans_fr.xml": "9ef01f8a73d65ad53debb9bfd2d98b3cf9fb9f99",
    "TheLastOfTheMohicans_EN-FR/TheLastOfTheMohicans_sent_align_en-fr.xml": "ad18af783916fdff080a998dc7e97af708b5b168"
}
LIMIT = 96
RULE = "Freeze from development only; preserve baseline, strictly reciprocal full-pool additions; zero new wrong or unreviewable edges and zero lost compatible edges in every case."


def require(ok, msg):
    if not ok:
        raise ValueError(msg)


def fold(text):
    return "".join(c for c in unicodedata.normalize("NFKD", text.casefold())
                   if not unicodedata.combining(c))


def terms(text):
    return frozenset(w for w in re.findall(r"[^\W_]+", fold(text))
                     if len(w) >= 4 or w.isdecimal())


def norm(text):
    return " ".join(re.findall(r"[^\W_]+", fold(text)))


def read_work(path, work, pins):
    docs, hashes = [], {}
    for lang in ("en", "fr", "gold"):
        name = (f"{work}_sent_align_en-fr.xml" if lang == "gold" else f"cut_{work}_{lang}.xml")
        file = f"{work}_EN-FR/{name}"
        raw = (path / file).read_bytes()
        from hashlib import sha1
        blob = sha1(b"blob " + str(len(raw)).encode() + b"\0" + raw).hexdigest()
        require(blob == pins[file], "Changed source: " + file)
        hashes[file] = dict(gitBlob=blob, sha256=sha256(raw).hexdigest(), bytes=len(raw))
        root = ET.fromstring(raw)
        if lang == "gold":
            require(root.tag == "cesAlign" and root.get("fromDoc") == work + "_en.xml"
                    and root.get("toDoc") == work + "_fr.xml", "Wrong CES witness")
            break
        require(root.tag == "text", "Wrong tokenized text")
        docs.append({})
        for s in root.iter("s"):
            ident = s.get("id")
            require(ident and ident not in docs[-1] and len(s)
                    and all(w.tag == "w" and w.text and not len(w) for w in s),
                    "Invalid sentence")
            docs[-1][ident] = " ".join(w.text for w in s)
    indices = [{ident: i for i, ident in enumerate(d)} for d in docs]
    seen = [set(), set()]
    groups = []
    for link in root.iter("link"):
        sides = link.get("xtargets", "").split(";")
        require(len(sides) == 2, "Wrong group arity")
        group = []
        for i, side in enumerate(sides):
            ids = side.split()
            require(len(ids) == len(set(ids)) and not seen[i].intersection(ids)
                    and all(k in indices[i] for k in ids), "Overlapping or unknown CES ID")
            seen[i].update(ids)
            group.append(tuple(indices[i][k] for k in ids))
        require(any(group), "Empty group")
        groups.append(tuple(group))
    require(all(set(d) == seen[i] for i, d in enumerate(docs)), "Incomplete annotation")
    return [list(d.values()) for d in docs], groups, hashes


def clip(groups, lengths):
    seen = [set(), set()]
    gold, unknown, null = set(), [set(), set()], [set(), set()]
    closed = set()
    for a, b in groups:
        unit = (a, b)
        clipped = tuple(tuple(x for x in s if x < lengths[i]) for i, s in enumerate(unit))
        if not any(clipped):
            continue
        for i, s in enumerate(clipped):
            seen[i].update(s)
        if not all(unit):
            for i, s in enumerate(clipped):
                null[i].update(s)
        elif clipped != unit:
            for i, s in enumerate(clipped):
                unknown[i].update(s)
        else:
            closed.add(clipped)
            gold.update(product(*clipped))
    require(all(seen[i] == set(range(n)) for i, n in enumerate(lengths)), "Unreviewed units")
    return gold, unknown, null, closed


def train(corpus):
    excluded = {norm(t) for w in DEV + FRESH for side in corpus[w][0] for t in side[:LIMIT]}
    rows, dropped = [], 0
    for work in TRAIN:
        docs, groups, _ = corpus[work]
        for a,b in groups:
            if not a or not b:
                continue
            if any(norm(docs[i][j]) in excluded for i, part in enumerate((a,b)) for j in part):
                dropped += 1
                continue
            rows.append((work, terms(" ".join(docs[0][j] for j in a)),
                         terms(" ".join(docs[1][j] for j in b))))
    n = len(rows)
    require(n > 0, "Empty lexical training")
    postings = [defaultdict(set), defaultdict(set)]
    for i, (_, a, b) in enumerate(rows):
        for side, ts in enumerate((a,b)):
            for t in ts:
                postings[side][t].add(i)
    vocab = [sorted(t for t,p in post.items() if 2 <= len(p) <= .35*n) for post in postings]
    def incidence(side):
        ix = [(i,j) for j,t in enumerate(vocab[side]) for i in sorted(postings[side][t])]
        if not ix:
            return csr_matrix((n,len(vocab[side])), dtype=np.int32)
        i,j = zip(*ix)
        return csr_matrix((np.ones(len(ix), dtype=np.int32),(i,j)), shape=(n,len(vocab[side])))
    counts = (incidence(0).T @ incidence(1)).tocoo()
    candidates = defaultdict(list)
    reverse = defaultdict(list)
    for i,j,c in zip(counts.row,counts.col,counts.data):
        if c < 2:
            continue
        a,b = vocab[0][i],vocab[1][j]
        x,y = postings[0][a],postings[1][b]
        if len({rows[k][0] for k in x & y}) < 2:
            continue
        dice = 2*c/(len(x)+len(y))
        lift = c*n/(len(x)*len(y))
        if dice >= .25 and lift >= 2:
            weight = float(dice*min(1., math.log(lift+1)/3))
            candidates[a].append((weight,b))
            reverse[b].append((weight,a))
    def top(p):
        return {key: {other for weight,other in vals if sum(w >= weight for w,_ in vals) <= 3}
                for key,vals in p.items()}
    f,r = top(candidates),top(reverse)
    table = {a: {b:w for w,b in vals if b in f[a] and a in r[b]} for a,vals in candidates.items()}
    table = {a: b for a,b in table.items() if b}
    audit = dict(trainingGroups=n, excludedExactGroups=dropped, associations=sum(map(len, table.values())),
                 tableSha256=sha256(json.dumps(table,sort_keys=True,separators=(",",":")).encode()).hexdigest())
    return table, audit


def evidence(a, b, table, surface=False):
    """One-to-one term evidence; repeated words and aliases cannot inflate it."""
    if not a or not b:
        return 0., 0, frozenset(), frozenset()
    x,y = sorted(a),sorted(b)
    ix = {t:j for j,t in enumerate(y)}
    scores = np.zeros((len(x),len(y)))
    for i,t in enumerate(x):
        if t in ix:
            scores[i,ix[t]] = 1.
        if not surface:
            for u,w in table.get(t,{}).items():
                if u in ix:
                    scores[i,ix[u]] = max(scores[i,ix[u]],w)
    rows,cols = linear_sum_assignment(scores, maximize=True)
    links = [(i,j) for i,j in zip(rows,cols) if scores[i,j]>0]
    return (sum(scores[i,j] for i,j in links)/math.sqrt(len(x)*len(y)),len(links),
            frozenset(x[i] for i,j in links),frozenset(y[j] for i,j in links))


def strict_margin(values, at):
    value = float(values[at])
    return value - max((float(v) for i,v in enumerate(values) if i!=at), default=0.)


def score(a,b,table,surface=False):
    scores = np.zeros((len(a),len(b)))
    counts = np.zeros(scores.shape, dtype=int)
    for i,x in enumerate(a):
        for j,y in enumerate(b):
            scores[i,j],counts[i,j],_,_ = evidence(x,y,table,surface)
    return scores,counts


def reciprocal(scores,counts,floor,margin,minimum):
    if not scores.size:
        return set()
    result = set()
    for i,j in enumerate(scores.argmax(axis=1)):
        j = int(j)
        if (counts[i,j]>=minimum and scores[i,j]>=floor and
            strict_margin(scores[i],j)>0 and strict_margin(scores[:,j],i)>0 and
            min(strict_margin(scores[i],j),strict_margin(scores[:,j],i))>=margin):
            result.add((i,j))
    return result


def add_candidates(base, scores, counts, floor, margin, minimum):
    """Global reciprocal additions, never rerank only the residual pool."""
    used_a={i for i,j in base}; used_b={j for i,j in base}
    return base | {(i,j) for i,j in reciprocal(scores,counts,floor,margin,minimum)
                   if i not in used_a and j not in used_b}


def blocks(base, scores, counts, a, b, table, floor, margin, minimum):
    """Conservative adjacent split additions with leftover lexical evidence.

    A proposed member must prefer its anchor's opposite unit in the entire
    pool. Its independent matches may not reuse any term matched by the
    anchor. Only single-edge anchors may be extended; conflicting claims
    are rejected as whole proposals. No positional correspondence assumed.
    """
    used = [{i for i,j in base},{j for i,j in base}]
    degree = [Counter(i for i,j in base),Counter(j for i,j in base)]
    claims=[]
    for i,j in sorted(base):
        if degree[0][i]!=1 or degree[1][j]!=1:
            continue
        _,_,left,right = evidence(a[i],b[j],table)
        for side, idx, other, matrix in ((0,i,j,scores),(1,j,i,scores.T)):
            for k in (idx-1,idx+1):
                if not 0<=k<len(matrix) or k in used[side]:
                    continue
                gap=strict_margin(matrix[k],other)
                if matrix[k,other]<floor or gap<=0 or gap<margin:
                    continue
                if side==0:
                    val,n,_,_=evidence(a[k],b[j]-right,table)
                    edge=(k,j)
                else:
                    val,n,_,_=evidence(a[i]-left,b[k],table)
                    edge=(i,k)
                if n>=minimum and val>=floor:
                    claims.append(((i,j),(side,k),edge))
    anchors=Counter(x[0] for x in claims)
    new_units=Counter(x[1] for x in claims)
    return base | {edge for anchor,unit,edge in claims if anchors[anchor]==new_units[unit]==1}


def cases(corpus, split, table):
    """Bidirectional intact, cross-work and mixed pools with identical scoring."""
    out=[]
    roster=split
    units={w: [list(map(terms,d[:LIMIT])) for d in corpus[w][0]] for w in roster}
    cache={}
    for w,v in product(roster,repeat=2):
        a,b=units[w][0],units[v][1]
        cache[w,v]=(*score(a,b,table),*score(a,b,{},True))
    reversed_table=defaultdict(dict)
    for a,items in table.items():
        for b,weight in items.items():
            reversed_table[b][a]=weight
    for direction in (0,1):
        for w in roster:
            a,b=units[w][direction],units[w][1-direction]
            groups=corpus[w][1]
            if direction:
                groups=[(y,x) for x,y in groups]
            gold,unknown,null,closed=clip(groups,(len(a),len(b)))
            def features(v):
                return cache[w,v] if not direction else tuple(x.T for x in cache[v,w])
            for v in roster:
                target=units[v][1-direction]
                s,c,x,y=features(v)
                out.append(dict(id=f"{direction}:{w}->{v}",a=a,b=target,scores=s,counts=c,
                                base=reciprocal(x,y,.10,.01,2),table=table if not direction else reversed_table,
                                gold=gold if w==v else set(), unknown=unknown if w==v else (set(),set()),
                                null=null if w==v else (set(),set()), closed=closed if w==v else set()))
            # Put all other documents in the full pool. No grouping labels
            # enter scores, and split expansion does not cross pool boundaries.
            order=[w]+[v for v in roster if v!=w]
            target=sum([units[v][1-direction] for v in order],[])
            s,c,x,y=[np.concatenate(xs,axis=1) for xs in zip(*(features(v) for v in order))]
            out.append(dict(id=f"{direction}:{w}->mixed",a=a,b=target,scores=s,counts=c,
                            base=reciprocal(x,y,.10,.01,2),table=table if not direction else reversed_table,
                            gold=gold,unknown=unknown,null=null,closed=closed,mixed=True,targetLength=len(b)))
    return out

def evaluate(case,p):
    base=case["base"]
    floor,margin,minimum,split=p
    new=add_candidates(base,case["scores"],case["counts"],floor,margin,minimum)
    # Do not extend across concatenated candidate-document boundaries.
    if split and not case.get("mixed"):
        new=blocks(new,case["scores"],case["counts"],case["a"],case["b"],case["table"],floor,margin,minimum)
    new=base | (new-case.get("blocked",set()))
    gold,unknown=case["gold"],case["unknown"]
    # In a mixed pool a cross-work link is wrong even from an unknown source.
    def uncertain(edge):
        i,j=edge
        return i in unknown[0] or j in unknown[1]
    if case.get("mixed"):
        # Unknown source only matters within its original target work.
        # All cross-work links are false; same for unknown target.
        original=case["targetLength"]
        def uncertain(edge):
            i,j=edge
            return j<original and (i in unknown[0] or j in unknown[1])
    def wrong(edges):
        return {e for e in edges-gold if not uncertain(e)}
    added=new-base
    lost=(base&gold)-new
    wrong_new=wrong(new)-wrong(base)
    unknown_new={e for e in added if uncertain(e)}
    def exact_multi(edges):
        # A closed group is recovered exactly only when no outside edge
        # touches either constituent. Cartesian compatibility is not sure word gold.
        return sum(len(a)+len(b)>2 and set(product(a,b))<=edges and
                   not any((i in a or j in b) and (i,j) not in set(product(a,b)) for i,j in edges)
                   for a,b in case["closed"])
    return dict(case=case["id"],gold=len(gold),baselineCorrect=len(base&gold),baselineWrong=len(wrong(base)),
                correct=len(new&gold),wrong=len(wrong(new)),addedCorrect=sorted(added&gold),
                newWrong=sorted(wrong_new),lostCorrect=sorted(lost),newUnknown=sorted(unknown_new),
                baselineExactMulti=exact_multi(base),exactMulti=exact_multi(new),
                naturalNullUnits=sum(map(len,case["null"])))


def report(cases,p):
    r=[evaluate(c,p) for c in cases]
    totals={k:sum(c[k] for c in r) for k in ("gold","baselineCorrect","baselineWrong","correct","wrong","baselineExactMulti","exactMulti")}
    totals.update({k:sum(len(c[k]) for c in r) for k in ("addedCorrect","newWrong","lostCorrect","newUnknown")})
    totals["safe"]=not any(totals[k] for k in ("newWrong","lostCorrect","newUnknown"))
    return dict(totals=totals,cases=r)


def grid():
    return product((.07,.10,.13,.16,.20,.25),(.005,.015,.025,.04),(2,3,4),(False,True))


def select(dev):
    best=None
    for p in grid():
        r=report(dev,p)["totals"]
        if r["safe"] and r["addedCorrect"]>0:
            key=(r["addedCorrect"],r["exactMulti"],p[0],p[1],p[2],not p[3])
            if best is None or key>best[0]:
                best=(key,p)
    return best[1] if best else (2.,1.,999,False)


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("sources",type=Path)
    parser.add_argument("mode",choices=("development","qualification"))
    parser.add_argument("--development",type=Path)
    args=parser.parse_args()
    corpus={w:read_work(args.sources,w,PINS) for w in TRAIN+DEV+FRESH}
    table,audit=train(corpus)
    hashes={w:corpus[w][2] for w in corpus}
    if args.mode=="development":
        rows=cases(corpus,DEV,table)
        p=select(rows)
        parent=None
    else:
        raw=args.development.read_bytes()
        d=json.loads(raw)
        require(d["mode"]=="development" and d["rule"]==RULE and d["training"]==audit
                and d["sources"]==hashes,"Invalid frozen development receipt")
        p=tuple(d["policy"]);parent=sha256(raw).hexdigest()
        require(d["schema"]=="ces-lexical-residual-v1" and d["totals"]["safe"] and
                (p in grid() or p==(2.,1.,999,False)), "Unsafe or invalid frozen choice")
        rows=cases(corpus,FRESH,table)
    result=report(rows,p)
    print(json.dumps(dict(schema="ces-lexical-residual-v1",revision=REVISION,mode=args.mode,
                          rule=RULE,sources=hashes,training=audit,policy=p,developmentSha256=parent,
                          **result,qualified=args.mode=="qualification" and result["totals"]["safe"]
                          and result["totals"]["addedCorrect"]>0,readerPromotion=False),indent=2))


if __name__=="__main__":
    main()
