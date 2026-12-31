"""Fresh natural boundary and independently numbered chapter panels.

All witnesses are pinned and CC BY-SA; local-only text/embeddings. The two
natural panels use new portions of previously examined works, not new authors.
Zahel and al-Battani use independently corresponding heading topics/ordinals
in entirely new works; headings never enter the encoded reading text.
"""
import argparse
from collections import Counter
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET

import benchmark_paragraph_splits as old
from prepare_alcorpus_paragraph_splits import NS, REVISION, reading, digest, ROMAN

PANELS={
    "plants-ii":dict(work="alcorpus-nico-plan",natural=True),
    "alcabitius-boundary":dict(work="alcorpus-alcab-intro",natural=True),
    "zahel-elections":dict(work="alcorpus-zahel-elect",natural=False),
    "albat-stars":dict(work="alcorpus-albat-stellarum",natural=False),
}
AUDIT=Path(__file__).parent.parent/"docs/benchmarks/alcorpus-bracket-source-audit.json"


def windows(text,lang):
    if lang=="la":text=re.sub(r"(?<=\w)-\s*\n\s*(?=\w)","",text)
    words=text.split()
    if not words:raise ValueError("Empty reading")
    return [" ".join(words[i:i+32]) for i in range(0,len(words),32)]


def leaf_divs(root):
    return [d for d in root.iter(NS+"div") if not any(x.tag==NS+"div" for x in d)]


def heads(d):return [" ".join(reading(x).split()) for x in d.findall(NS+"head")]


def extract(root,name,lang):
    rows=[]
    def add(ref,refs,text):
        # First 128 reading words per chapter on the two new authors, to cap
        # CPU before any of their vectors are scored. Natural panels retain
        # their separately specified chapter extent.
        ws=windows(text,lang)
        if name in ("zahel-elections","albat-stars"):ws=ws[:4]
        rows.append(dict(ref=ref,refs=refs,windows=ws))
    if name=="plants-ii":
        for d in leaf_divs(root):
            ref=d.get("n","")
            if d.get("type")=="chapter" and ref.startswith("II."):
                add(ref,[p.get("n") for p in d.iter(NS+"p") if p.get("n")],reading(d))
        if [r["ref"] for r in rows]!=[f"II.{i}" for i in range(1,11)]:raise ValueError("Changed Plants census")
    elif name=="alcabitius-boundary":
        for d in leaf_divs(root):
            typ=d.get("type");ref=ROMAN.get(d.get("n"),d.get("n"))
            if typ not in ("chapter","prologue"):continue
            base="1" if typ=="prologue" else ref
            # Preserve the actual prologue boundary. Limit to the first
            # twenty paragraphs of I, and first eight of II–V on both sides.
            # These are explicitly chapter excerpts, not entire witnesses.
            ps=[p for p in d.iter(NS+"p") if p.get("n") and p.get("n").isdigit()
                and 1<=int(p.get("n"))<=(20 if base=="1" else 8)]
            add("prologue" if typ=="prologue" else ref,
                [base+":"+p.get("n") for p in ps]," ".join(reading(p) for p in ps))
        expected=["1","2","3","4","5"] if lang=="ar" else ["prologue","1","2","3","4","5"]
        if [r["ref"] for r in rows]!=expected:raise ValueError("Changed Alcabitius census")
    elif name=="zahel-elections":
        ids=[1,2,4,5,6,7,8,9,10,11,12]
        ar=["علم طبائع","البرج الثاني","البرج الرابع","البرج الخامس","البرج السادس","البرج السابع","البرج الثامن","البرج التاسع","البرج العاشر","البرج الحادي عشر","البرج الثاني عشر"]
        la=["Ascendens","Signum secundum","Signum quartum","Signum quintum","Signum sextum","Signum septimum","Signum octavum","Signum nonum","Signum decimum","Signum undecimum","Signum duodecimum"]
        ds=leaf_divs(root)
        if len(ds)!=len(ids):raise ValueError("Changed Zahel census")
        for d,ref,prefix in zip(ds,ids,ar if lang=="ar" else la):
            if not heads(d)[0].startswith(prefix):raise ValueError("Unverified Zahel heading")
            add(str(ref),[str(ref)],reading(d))
    elif name=="albat-stars":
        ar=["الاوّل","الثاني","الثالث","الرابع","الخامس","السادس","السابع","الثامن","التاسع"]
        roman=["I","II","III","IV","V","VI","VII","VIII","IX"]
        ds=[d for d in leaf_divs(root) if d.get("type")=="chapter"][:9]
        if len(ds)!=9:raise ValueError("Changed Albat chapter census")
        for i,d in enumerate(ds):
            h=heads(d)
            if lang=="ar":
                if h[0]!="الباب "+ar[i]:raise ValueError("Unverified Arabic ordinal")
            elif not re.search(r"Capitulum\s+"+roman[i]+r"\.?\s*$",h[-1],re.I):
                raise ValueError("Unverified Latin ordinal")
            # Chapter openings 1–9, without translator's distinct preface.
            add(str(i+1),[str(i+1)],reading(d))
    else:raise ValueError("Unknown panel")
    return rows


def prepare(root,name):
    work=PANELS[name]["work"]
    registry=json.loads(Path(__file__).with_name("alcorpus_works.json").read_text())
    if registry["revision"]!=REVISION:raise ValueError("Changed registry")
    rows={};witnesses={}
    for lang in ("ar","la"):
        r=next(r for r in registry["works"] if r["id"]==work+"."+lang)
        raw=(root/(r["id"]+".xml")).read_bytes()
        if digest(raw)!=r["sha256"]:raise ValueError("Unverified witness")
        tree=ET.fromstring(raw)
        if not any(n.get("target")=="https://creativecommons.org/licenses/by-sa/4.0/" for n in tree.iter(NS+"licence")):raise ValueError("Missing edition licence")
        rows[lang]=extract(tree,name,lang)
        witnesses[lang]={k:r[k] for k in ("sha256","credit","path","licence")}
    counts={l:Counter(ref for row in rows[l] for ref in row["refs"]) for l in rows}
    common={r for r in counts["ar"] if counts["ar"][r]==counts["la"][r]==1}
    unknown={l:sorted(set(c)-common) for l,c in counts.items()}
    for side in rows.values():
        for row in side:
            row["refs"]=[r for r in row["refs"] if r in common]
        if any(not row["refs"] for row in side):raise ValueError("Unknown-only unit")
    edges=[(a["ref"],b["ref"]) for a in rows["ar"] for b in rows["la"] if set(a["refs"])&set(b["refs"])]
    strings=list(dict.fromkeys(w for side in rows.values() for row in side for w in row["windows"]))
    manifest=json.dumps({"pairs":{"windows":{"rows":[{"source":w,"target":w} for w in strings]}}},ensure_ascii=False,separators=(",",":")).encode()
    units=json.dumps(rows,ensure_ascii=False,separators=(",",":")).encode()
    audit=dict(work=work,mirrorRevision=REVISION,source="ALCorpus v0.4.0",licence="CC-BY-SA-4.0",
               natural=PANELS[name]["natural"],witnesses=witnesses,manifestSha256=digest(manifest),unitsSha256=digest(units),
               uniqueWindows=len(strings),unknownReferenceIds=unknown,referenceEdges=edges,referenceType="Common unique editorial membership; unknown identifiers not scored as omissions" if PANELS[name]["natural"] else "Corresponding printed heading ordinals/topics, independently checked without embedding scores",
               excerpt=name!="plants-ii",excerptRule="First 128 reading words per chapter" if name in ("zahel-elections","albat-stars") else "First 20 numbered paragraphs in I, first 8 in II–V" if name=="alcabitius-boundary" else "Full Book II",unitCounts={l:len(s) for l,s in rows.items()})
    return manifest,units,audit


def load_panel(root,name):
    audit=json.loads(AUDIT.read_text())[name]
    old.PINS[name]=(audit["manifestSha256"],audit["unitsSha256"])
    path=root/name
    a,b,verified=old.load(name,path/"encoding.json",path/"units.json",root/(name+"-vectors.jsonl"))
    data=json.loads((path/"units.json").read_text())
    # Replace synthetic single IDs with the actual known editorial memberships,
    # after checking the exact hashed input in old.load.
    def side(lang,vs):return [(frozenset(r["refs"]),v) for r,(_,v) in zip(data[lang],vs)]
    return side("ar",a),side("la",b),verified


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("sources",type=Path);p.add_argument("root",type=Path);args=p.parse_args()
    audits={}
    for name in PANELS:
        manifest,units,audit=prepare(args.sources,name)
        dest=args.root/name;dest.mkdir(parents=True,exist_ok=True)
        (dest/"encoding.json").write_bytes(manifest);(dest/"units.json").write_bytes(units)
        audits[name]=audit
    print(json.dumps(audits,indent=2))
