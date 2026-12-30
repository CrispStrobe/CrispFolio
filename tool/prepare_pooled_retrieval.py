"""Fresh translator-isolated witness and explicit editorial span inputs.

Local only: CC-BY-SA Tier B text and vectors must never be committed.
The Arabic On Forgetfulness witness explicitly cites Bos's Latin edition
in paragraph milestones (edRef="#la"). Closed intervals only; do not
infer natural omissions or span equivalence from unmatched numbering.
"""
import argparse
import json
from pathlib import Path
import re

from prepare_excerpt_comparability import NS, digest, verified, reading
from prepare_causis_benchmark import SKIP

WORKS=("alcorpus-avic-vircord","alcorpus-avic-cantica",
       "alcorpus-rhaz-aph","alcorpus-jazzar-obl")
TRANSLATORS=("Arnald of Villanova","Armengaud Blaise","Giles of Santarem","Constantine the African")
STRATA,WIDTH,STRIDE,WINDOWS=16,32,24,2
BLOCK=WIDTH+STRIDE*(WINDOWS-1)


def clean(text, lang):
    if lang=="la":
        text=re.sub(r"(?<=\w)-\s*\n\s*(?=\w)", "", text)
    return text.split()


def sample(words):
    if len(words)<STRATA*BLOCK:
        raise ValueError("Too short for the frozen sampling plan")
    groups=[]
    for i in range(STRATA):
        lo,hi=len(words)*i//STRATA,len(words)*(i+1)//STRATA
        start=lo+(hi-lo-BLOCK)//2
        groups.append([" ".join(words[start+j*STRIDE:start+j*STRIDE+WIDTH])
                      for j in range(WINDOWS)])
    return groups


def remove_colophon(body):
    """The pinned Cantica Latin witness has ONE final printed colophon add.
    Exclude this paratext, retain its tail, and reject any change in census."""
    pairs=[(p,c) for p in body.iter() for c in p if c.tag==NS+"add"]
    if len(pairs)!=1 or not "Regis aboali" in "".join(pairs[0][1].itertext()):
        raise ValueError("Unexpected Cantica addition")
    p,c=pairs[0]
    idx=list(p).index(c)
    if idx:
        prev=p[idx-1];prev.tail=(prev.tail or "")+(c.tail or "")
    else:
        p.text=(p.text or "")+(c.tail or "")
    p.remove(c)


def milestone_events(node, lang):
    tag=node.tag.rsplit("}",1)[-1]
    if tag=="milestone":
        if node.get("unit")!="paragraph" or (lang=="ar" and node.get("edRef")!="#la"):
            raise ValueError("Unreviewed milestone")
        yield int(node.get("n"))
        return
    if tag in SKIP|{"bibl","gap","del"}:
        return
    if tag=="choice":
        yield reading(node)
        return
    if tag not in {"body","div","p","l","q","foreign","hi","placeName","persName","expan","ex","sic","corr"}:
        raise ValueError("Unreviewed reading tag: "+tag)
    if tag in {"p","div","l"}:yield " "
    yield node.text or ""
    for c in node:
        yield from milestone_events(c,lang)
        yield c.tail or ""
    if tag in {"p","div","l"}:yield " "


def marked(body,lang):
    ids=[];chunks={};active=None
    for event in milestone_events(body,lang):
        if type(event) is int:
            if active is not None and event<=active:
                raise ValueError("Nonunique/out-of-order cross-reference")
            active=event;ids.append(event);chunks[active]=[]
        elif active is not None:
            chunks[active].append(event)
    return ids,{k:clean("".join(v),lang) for k,v in chunks.items()}


def windows(words):
    if not words:raise ValueError("Empty cited interval")
    return [" ".join(words[i:i+WIDTH]) for i in range(0,len(words),WIDTH)]


def explicit_spans(roots):
    ar,la=roots["ar"],roots["la"]
    marker=ar.find(".//"+NS+"sourceDesc/"+NS+"bibl[@{http://www.w3.org/XML/1998/namespace}id='la']")
    latin=la.find(".//"+NS+"sourceDesc/"+NS+"bibl")
    # Match the cited printed study and page range, not positional inference.
    for e in (marker,latin):
        s=" ".join("".join(e.itertext()).split()) if e is not None else ""
        if "Gerrit Bos" not in s or "Liber de oblivione" not in s or "226–232" not in s:
            raise ValueError("Cross-reference edition changed")
    ai,a=marked(ar.find(NS+"text/"+NS+"body"),"ar")
    bi,b=marked(la.find(NS+"text/"+NS+"body"),"la")
    if bi!=list(range(1,32)) or not set(ai)<=set(bi):
        raise ValueError("Unexpected Latin paragraph census")
    spans=[]
    for lo,hi in zip(ai,ai[1:]):
        refs=list(range(lo,hi))
        # The next explicit marker closes the Arabic span. Latin paragraphs
        # are grouped over the same cited interval; no claim of per-word truth.
        lw=[w for i in refs for w in b[i]]
        spans.append({"id":f"{lo}:{hi}","latinParagraphs":refs,
                      "ar":windows(a[lo]),"la":windows(lw)})
    return spans,{"arabicMarkers":ai,"latinMarkers":bi,
        "closedIntervals":[{"id":s["id"],"latinParagraphs":s["latinParagraphs"],
            "windows":{"ar":len(s["ar"]),"la":len(s["la"])}} for s in spans],
        "excluded":"Unclosed prefix/suffix and any finer correspondence are unknown.",
        "referenceType":"Explicit cross-edition paragraph milestones; closed intervals, no token gold."}


def prepare(source):
    registry=json.loads(Path(__file__).with_name("alcorpus_works.json").read_text())
    if registry["licence"]!="CC-BY-SA-4.0" or registry["tier"]!="B":
        raise ValueError("Unexpected corpus rights")
    records={r["id"]:r for r in registry["works"]}
    data,witnesses={},{}
    for work,translator in zip(WORKS,TRANSLATORS):
        data[work],witnesses[work],roots={},{},{}
        for lang in ("ar","la"):
            r=records[work+"."+lang]
            if r["licence"]!="CC-BY-SA-4.0" or r["language"]!=lang or (lang=="la" and f"translated by: {translator};" not in r["credit"]):
                raise ValueError("Unexpected witness identity/rights")
            root=verified((source/(r["id"]+".xml")).read_bytes(),r["bytes"],r["sha256"])
            roots[lang]=root
            body=root.find(NS+"text/"+NS+"body")
            if work=="alcorpus-avic-cantica" and lang=="la":remove_colophon(body)
            words=clean(reading(body),lang)
            data[work][lang]=sample(words)
            witnesses[work][lang]={"id":r["id"],"credit":r["credit"],"sha256":r["sha256"],"bytes":r["bytes"],
                "totalWords":len(words),"coveredWordPositions":STRATA*BLOCK,"encodedWindows":STRATA*WINDOWS}
        if work=="alcorpus-jazzar-obl":spans,span_audit=explicit_spans(roots)
    units={"works":data,"spans":spans}
    strings=list(dict.fromkeys([w for sides in data.values() for g in sides.values() for row in g for w in row]
                               +[w for s in spans for lang in ("ar","la") for w in s[lang]]))
    def enc(x):return json.dumps(x,ensure_ascii=False,separators=(",",":")).encode()
    m=enc({"pairs":{"windows":{"rows":[{"source":w,"target":w} for w in strings]}}});u=enc(units)
    return m,u,{"source":"Arabic and Latin Corpus v0.4.0","revision":registry["revision"],
        "licence":registry["licence"],"translatorRoster":list(TRANSLATORS),
        "witnesses":witnesses,"spans":span_audit,"strata":STRATA,"windowWords":WIDTH,
        "strideWords":STRIDE,"windowsPerStratum":WINDOWS,"manifestSha256":digest(m),
        "unitsSha256":digest(u),"uniqueWindows":len(strings),
        "editorialPolicy":"Reading text, one pinned terminal Cantica Latin add/colophon excluded."}


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("source",type=Path);p.add_argument("out",type=Path);a=p.parse_args()
    m,u,audit=prepare(a.source);a.out.mkdir(parents=True,exist_ok=True)
    (a.out/"encoding.json").write_bytes(m);(a.out/"units.json").write_bytes(u)
    print(json.dumps(audit,indent=2))


if __name__=="__main__":main()
