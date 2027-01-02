"""Pinned local-only short clause/edge windows, with independent verse splits.

The previous eight Bible panels are development only. The new nine panels
were manually checked against both public-domain witnesses and TVTMS's
printed boundary-difference note before any model scores. No text or
embedding is published; source audit contains only reference metadata.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import unicodedata
import numpy as np
import benchmark_paragraph_splits as old
from prepare_bible_boundary_panels import checked,verses,PINS,STEP_URL,PANELS as OLD_SINGLE
from prepare_boundary_bridge_panels import FRESH as OLD_CROSS,normalize_arabic,words

ROOT=Path(__file__).parent.parent/"docs/benchmarks"
AUDIT=ROOT/"clause-boundary-source-audit.json"
# The two witnesses and their surrounding context were checked, not inferred
# from same-numbered verses. One example has two adjacent crossing edges.
FRESH={
    "mat15":("Mat","MAT",15,4,8,6,[(5,6)],"The instruction about honoring parents ends Arabic 5 and starts Latin 6."),
    "luk1":("Luk","LUK",1,72,76,74,[(74,73)],"The grant to us begins Arabic 74 and ends Latin 73."),
    "luk6":("Luk","LUK",6,16,20,18,[(17,18)],"Hearing and healing are at Arabic 17's end and Latin 18's start."),
    "act2":("Act","ACT",2,9,13,11,[(10,11)],"Jews and proselytes end Arabic 10 and start Latin 11."),
    "act3":("Act","ACT",3,18,22,20,[(19,20)],"Times of refreshing end Arabic 19 and start Latin 20."),
    "act5":("Act","ACT",5,38,42,40,[(40,39)],"The council's agreement starts Arabic 40 and ends Latin 39."),
    "act13":("Act","ACT",13,37,41,39,[(39,38)],"Justification from the law of Moses is part of Arabic 39 and Latin 38."),
    "rom9":("Rom","ROM",9,10,14,12,[(11,12)],"Not from works but from the caller ends Arabic 11 and starts Latin 12."),
    "2co8":("2Co","2CO",8,12,16,14,[(14,13),(15,14)],"Equality starts Arabic 14 and ends Latin 13; the scripture citation formula starts Arabic 15 and ends Latin 14."),
}


def trim(text):
    # Strip only outer punctuation and whitespace. Do not remove internal
    # letters, punctuation, vowel marks, or modify reading/source strings.
    a,b=0,len(text)
    while a<b and (text[a].isspace() or unicodedata.category(text[a]).startswith("P")):a+=1
    while b>a and (text[b-1].isspace() or unicodedata.category(text[b-1]).startswith("P")):b-=1
    return text[a:b]


def edge_windows(text):
    w=text.split()
    if not w:raise ValueError("Empty reading")
    clauses=[trim(x) for x in re.split(r"[,;:.!?،؛؟…]+",text) if trim(x)]
    if not clauses:clauses=[trim(text)]
    head=[trim(" ".join(w[:k])) for k in (2,5)]+[" ".join(clauses[0].split()[:8])]
    tail=[trim(" ".join(w[-k:])) for k in (2,5)]+[" ".join(clauses[-1].split()[-8:])]
    # Fixed independent scales and typography-driven clause, without gold.
    # Preserve the three positions even when strings coincide.
    if not all(head+tail):raise ValueError("Empty boundary window")
    return head,tail


def make_row(ref,refs,text,lang,normalized):
    coarse=words(text);h,t=edge_windows(text)
    windows=coarse+h+t
    if lang=="ar" and normalized:windows=[normalize_arabic(w) for w in windows]
    return dict(ref=str(ref),refs=list(refs),windows=windows,coarseCount=len(coarse),headCount=len(h),tailCount=len(t))


def panel_rows(verses_by_lang,book,ch,numbers,refsets):
    rows={}
    for norm in (False,True):
        both={}
        for lang,text in verses_by_lang.items():
            both[lang]=[make_row(v,refsets[lang][v],text[book,ch,v],lang,norm) for v in numbers[lang]]
        rows["norm" if norm else "raw"]=both
    return rows


def prior_panels(data):
    panels={};metadata={}
    for name,(book,ch,start,end,a,b,_) in OLD_CROSS.items():
        numbers={l:range(start,end+1) for l in data}
        refsets={l:{v:[str(v)]+(["cross0"] if v==(a if l=="ar" else b) else []) for v in numbers[l]} for l in data}
        panels[name]=panel_rows(data,book,ch,numbers,refsets)
        metadata[name]=dict(source="Previously scored boundary-bridge development/qualification",crossEdges=[[str(a),str(b)]])
    for name,(_,book,ch,start,end,split,last) in OLD_SINGLE.items():
        numbers={"ar":range(start,end+1),"la":range(start,end+2)}
        refsets={"ar":{v:[str(v)] for v in numbers["ar"]},
                 "la":{v:[str(v if v<=split else v-1)] for v in numbers["la"]}}
        panels[name]=panel_rows(data,book,ch,numbers,refsets)
        metadata[name]=dict(source="Previously scored 1:2 verse subdivisions; not a new held-out split")
    return panels,metadata


def fresh_panels(data,step):
    note=next(r for r in step.splitlines() if r.startswith("KJV starts differently from some Bibles:"))
    if "Data created by www.STEPBible.org based on work at Tyndale House Cambridge (CC BY 4.0)" not in step:raise ValueError("Missing TVTMS grant")
    panels={};metadata={}
    for name,(abbr,book,ch,start,end,documented,crosses,reason) in FRESH.items():
        if f"{abbr}.{ch}:{documented}" not in note:
            # TVTMS abbreviates repeated book/chapter references using a dot.
            # Verify known printed forms individually rather than infer gold.
            if not (name=="act3" and "Act.2:11; 3.20" in note or
                    name=="act5" and "4.6; 5.40" in note or
                    name=="act13" and "9.29; 13.39" in note or
                    name=="luk6" and "Luk.1:74; 6.18" in note or
                    name=="rom9" and "7.10; 9.12" in note or
                    name=="2co8" and "2Co.1:7; 8.14" in note):
                raise ValueError("Missing documented variation "+name)
        numbers={l:range(start,end+1) for l in data}
        refsets={l:{v:[str(v)] for v in numbers[l]} for l in data}
        for k,(a,b) in enumerate(crosses):
            refsets["ar"][a].append("cross"+str(k));refsets["la"][b].append("cross"+str(k))
        panels[name]=panel_rows(data,book,ch,numbers,refsets)
        actual=[[str(a),str(b)] for a in numbers["ar"] for b in numbers["la"] if set(refsets["ar"][a])&set(refsets["la"][b])]
        if len(actual)!=end-start+1+len(crosses):raise ValueError("Incorrect reference census")
        metadata[name]=dict(source="TVTMS introductory verse-boundary note; inspected actual AVD/Vulgate witnesses and surrounding verses",
            passage=f"{book} {ch}:{start}–{end}",referenceEdges=actual,crossEdges=[[str(a),str(b)] for a,b in crosses],reason=reason,
            referenceLicence="CC-BY-4.0",referenceCredit="Tyndale House Cambridge and STEPBible.org",referenceUrl=STEP_URL,
            editionLicence="Public Domain",editionUrls=["https://ebible.org/details.php?id=arb-vd","https://ebible.org/details.php?id=latVUC"],sourceSha256=PINS)
    return panels,metadata


def validated_seeds(root):
    """Reuse exact identical strings from the preceding pinned model caches.

    Verify manifest/unit hashes, sequence, model, vector hash and norm against
    prior receipts, not an arbitrary cache path. No new scores are read.
    """
    sources={}
    oldaudit=json.loads((ROOT/"boundary-bridge-development.json").read_text())["audits"]
    freshaudit=json.loads((ROOT/"boundary-bridge-qualification.json").read_text())["audits"]
    for name in (*OLD_SINGLE,"bridge-dev","bridge-fresh"):
        audit=(oldaudit|freshaudit)[name]
        path=root/name
        m=(path/"encoding.json").read_bytes();u=(path/"units.json").read_bytes();v=(root/(name+"-vectors.jsonl")).read_bytes()
        if (old.digest(m),old.digest(u),old.digest(v)) != tuple(audit[k] for k in ("manifestSha256","unitsSha256","vectorSha256")):
            raise ValueError("Unverified seed "+name)
        old.PINS[name]=(audit["manifestSha256"],audit["unitsSha256"])
        old.load(name,path/"encoding.json",path/"units.json",root/(name+"-vectors.jsonl"))
        texts=[r["source"] for r in json.loads(m)["pairs"]["windows"]["rows"]]
        for t,r in zip(texts,v.splitlines()[1:]):
            row=json.loads(r)
            if t in sources and not np.array_equal(sources[t]["vector"],row["vector"]):raise ValueError("Inconsistent seed vector")
            sources[t]=row
    return sources


def make_bundle(panels,meta,seeds):
    rows={l:[dict(row,ref=name+"/"+view+"/"+row["ref"],panel=name,view=view)
             for name,variants in panels.items() for view,side in variants.items() for row in side[l]] for l in ("ar","la")}
    allstrings=list(dict.fromkeys(w for side in rows.values() for r in side for w in r["windows"]))
    strings=[s for s in allstrings if s in seeds]+[s for s in allstrings if s not in seeds]
    manifest=json.dumps({"pairs":{"windows":{"rows":[{"source":w,"target":w} for w in strings]}}},ensure_ascii=False,separators=(",",":")).encode()
    units=json.dumps(rows,ensure_ascii=False,separators=(",",":")).encode()
    n=sum(s in seeds for s in strings)
    header={"format":"crispfolio-semantic-diagnostic-v1","inputSha256":old.digest(manifest),"modelSha256":old.MODEL,
            "prompt":"query: ","count":len(strings),"sequenceSha256":old.digest(old.json_bytes(strings))}
    seedtext="\n".join([json.dumps(header,separators=(",",":"))]+[json.dumps(dict(seeds[s],index=i),separators=(",",":")) for i,s in enumerate(strings[:n])])+"\n"
    return manifest,units,seedtext,dict(manifestSha256=old.digest(manifest),unitsSha256=old.digest(units),
        uniqueWindows=len(strings),reusedVerifiedVectors=n,newVectors=len(strings)-n,panels=meta)


def load_bundle(root,stage):
    name="clause-"+stage;aud=json.loads(AUDIT.read_text())[stage]
    old.PINS[name]=(aud["manifestSha256"],aud["unitsSha256"])
    path=root/name
    a,b,receipt=old.load(name,path/"encoding.json",path/"units.json",root/(name+"-vectors.jsonl"))
    u=json.loads((path/"units.json").read_text())
    panels={k:{v:([],[]) for v in ("raw","norm")} for k in aud["panels"]}
    for lang,vs,k in (("ar",a,0),("la",b,1)):
        for r,(_,vec) in zip(u[lang],vs):
            n=r["coarseCount"];h=r["headCount"]
            if len(vec)!=n+h+r["tailCount"]:raise ValueError("Invalid group")
            panels[r["panel"]][r["view"]][k].append((frozenset(r["refs"]),vec[:n],vec[n:n+h],vec[n+h:]))
    return panels,receipt


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("root",type=Path);args=p.parse_args()
    step=checked(args.root,"step-tvtms.txt").decode("utf-8-sig")
    data={"ar":verses(args.root,"arb-vd"),"la":verses(args.root,"latVUC")};seeds=validated_seeds(args.root);audits={}
    for stage,(panels,metadata) in (("dev",prior_panels(data)),("fresh",fresh_panels(data,step))):
        manifest,units,seed,audit=make_bundle(panels,metadata,seeds);dest=args.root/("clause-"+stage);dest.mkdir(exist_ok=True)
        (dest/"encoding.json").write_bytes(manifest);(dest/"units.json").write_bytes(units)
        cache=args.root/("clause-"+stage+"-vectors.jsonl")
        if not cache.exists():cache.write_text(seed)
        audits[stage]=audit
    print(json.dumps(audits,indent=2))
