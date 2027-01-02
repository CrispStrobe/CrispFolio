"""Local-only boundary embeddings and fresh, independently checked 2:2 verse shifts.

The TVTMS introduction identifies these merges as boundary differences.
Inspect the actual pinned AVD/Vulgate witnesses to resolve direction and
adjacent reference memberships; no embedding outputs inform the labels.
"""
import argparse
import json
from pathlib import Path
import re
import unicodedata
import xml.etree.ElementTree as ET

import benchmark_paragraph_splits as old
from prepare_bible_boundary_panels import checked, verses, PINS, STEP_URL
from prepare_alcorpus_paragraph_splits import NS, reading, digest

AUDIT=Path(__file__).parent.parent/"docs/benchmarks/boundary-bridge-source-audit.json"
# (printed book, chapter, first, last, source verse of cross, target verse).
# Fixed before any embedding scores, with manually inspected context.
FRESH={
    "mat20":("MAT",20,2,7,4,5,"Departure of the workers is at Arabic 4's end and Latin 5's beginning."),
    "act24":("ACT",24,16,21,18,19,"Asian Jews are identified at Arabic 18's end and Latin 19's beginning."),
    "rom3":("ROM",3,22,28,25,26,"Divine forbearance is at Arabic 25's end and Latin 26's beginning."),
    "rom7":("ROM",7,7,12,9,10,"The speaker's death ends Arabic 9 and starts Latin 10."),
    "2co10":("2CO",10,2,7,5,4,"Destruction of arguments starts Arabic 5 and ends Latin 4."),
}
OLD_BIBLE=("bible-job16","bible-num20","bible-amos6")


def normalize_arabic(text):
    """Strip Arabic vocalization only; preserve hamza, madda and other letters.

    Comparison additionally maps Quranic alif wasla to plain alif, which
    is pervasive in the AVD edition. Never use as display text.
    """
    s=unicodedata.normalize("NFC",text)
    s=re.sub("[\u0610-\u061a\u064b-\u0652\u0670\u06d6-\u06dc\u06df-\u06e4\u06e7-\u06e8\u06ea-\u06ed]","",s)
    return s.replace("\u0671","\u0627")


def words(text,width=8):
    w=text.split()
    if not w:raise ValueError("Empty window")
    return [" ".join(w[i:i+width]) for i in range(0,len(w),width)]


def plant_boundaries(sources):
    audit=json.loads((AUDIT.parent/"alcorpus-bracket-source-audit.json").read_text())["plants-ii"]
    rows={}
    for lang in ("ar","la"):
        raw=(sources/("alcorpus-nico-plan."+lang+".xml")).read_bytes()
        if digest(raw)!=audit["witnesses"][lang]["sha256"]:raise ValueError("Changed plant witness")
        root=ET.fromstring(raw);out=[]
        for d in root.iter(NS+"div"):
            ref=d.get("n","")
            if d.get("type")!="chapter" or not ref.startswith("II."):continue
            ps=[p for p in d.iter(NS+"p") if reading(p).strip()]
            def text(p):
                s=reading(p)
                if lang=="la":s=re.sub(r"(?<=\w)-\s*\n\s*(?=\w)","",s)
                return s.split()
            # No editorial paragraph numbers in the model inputs or scorer.
            out.append(dict(ref=ref,refs=[ref],windows=[" ".join(text(ps[0])[:32])," ".join(text(ps[-1])[-32:])]))
        if [r["ref"] for r in out]!=[f"II.{i}" for i in range(1,11)]:raise ValueError("Changed chapter order")
        rows[lang]=out
    return rows,audit["witnesses"]


def normalized(rows):
    return {lang:[dict(r,windows=[normalize_arabic(w) if lang=="ar" else w for w in r["windows"]]) for r in side] for lang,side in rows.items()}


def build_dev(root,sources):
    plants,credit=plant_boundaries(sources)
    panels={"plants-edge":plants}
    metadata={"plants-edge":dict(source="ALCorpus, chapter first/last paragraph; maximum 32 boundary words",witnesses=credit)}
    prior=json.loads((AUDIT.parent/"bible-bracket-source-audit.json").read_text())
    for name in OLD_BIBLE:
        raw=(root/name/"units.json").read_bytes()
        if digest(raw)!=prior[name]["unitsSha256"]:raise ValueError("Unverified earlier verse panel")
        panels[name+"-norm"]=normalized(json.loads(raw))
        metadata[name+"-norm"]=dict(source="Previously scored verse panel; normalized Arabic variant only",priorUnitsSha256=digest(raw))
    return panels,metadata


def build_fresh(root):
    step=checked(root,"step-tvtms.txt").decode("utf-8-sig")
    if "Data created by www.STEPBible.org based on work at Tyndale House Cambridge (CC BY 4.0)" not in step:raise ValueError("Missing TVTMS grant")
    note=next(s for s in step.splitlines() if s.startswith("When aligning texts, the following verses are merged"))
    for ref in ("Mat.20:4-5","Act.24:18-19","Rom.3:25-26","Rom.7:9-10","2Co.10:4-5"):
        if ref not in note:raise ValueError("Missing documented boundary merge")
    ar,la=verses(root,"arb-vd"),verses(root,"latVUC")
    panels={};metadata={}
    for name,(book,ch,start,end,cross_ar,cross_la,reason) in FRESH.items():
        rows={}
        for lang,text in (("ar",ar),("la",la)):
            rows[lang]=[dict(ref=str(v),refs=[str(v)]+(["cross"] if (lang=="ar" and v==cross_ar) or (lang=="la" and v==cross_la) else []),
                             windows=words(text[book,ch,v])) for v in range(start,end+1)]
        edges=[[a["ref"],b["ref"]] for a in rows["ar"] for b in rows["la"] if set(a["refs"])&set(b["refs"])]
        assert len(edges)==end-start+2
        panels[name]=rows;panels[name+"-norm"]=normalized(rows)
        metadata[name]=dict(source="STEPBible TVTMS merged-verse note; pinned eBible AVD and Clementine Vulgate; manually verified actual cross direction and context",
            referenceCredit="Tyndale House Cambridge and STEPBible.org",referenceLicence="CC-BY-4.0",referenceUrl=STEP_URL,editionLicence="Public Domain",
            editionUrls=["https://ebible.org/details.php?id=arb-vd","https://ebible.org/details.php?id=latVUC"],sourceSha256=PINS,
            passage=f"{book} {ch}:{start}–{end}",referenceEdges=edges,crossEdge=[str(cross_ar),str(cross_la)],reason=reason,windowWidthWords=8)
        metadata[name+"-norm"]=dict(variantOf=name,normalization="Arabic vocalization stripped; alif wasla folded; letters and source display untouched")
    return panels,metadata


def encode_bundle(panels,metadata):
    # One manifest per stage deduplicates unchanged Latin windows and any
    # identical normalized/raw string. Only the local scorer sees refs.
    rows={l:[dict(r,ref=name+"/"+r["ref"],panel=name) for name,side in panels.items() for r in side[l]] for l in ("ar","la")}
    strings=list(dict.fromkeys(w for side in rows.values() for r in side for w in r["windows"]))
    manifest=json.dumps({"pairs":{"windows":{"rows":[{"source":w,"target":w} for w in strings]}}},ensure_ascii=False,separators=(",",":")).encode()
    units=json.dumps(rows,ensure_ascii=False,separators=(",",":")).encode()
    return manifest,units,dict(manifestSha256=digest(manifest),unitsSha256=digest(units),uniqueWindows=len(strings),panels=metadata)


def load_bundle(root,stage):
    name="bridge-"+stage
    audit=json.loads(AUDIT.read_text())[stage]
    old.PINS[name]=(audit["manifestSha256"],audit["unitsSha256"])
    path=root/name
    a,b,verified=old.load(name,path/"encoding.json",path/"units.json",root/(name+"-vectors.jsonl"))
    data=json.loads((path/"units.json").read_text())
    panels={n:([],[]) for n in audit["panels"]}
    for l,vs,k in (("ar",a,0),("la",b,1)):
        for r,(_,v) in zip(data[l],vs):panels[r["panel"]][k].append((frozenset(r["refs"]),v))
    return panels,verified


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("root",type=Path);p.add_argument("tei",type=Path);args=p.parse_args()
    audits={}
    for stage,(panels,metadata) in (("dev",build_dev(args.root,args.tei)),("fresh",build_fresh(args.root))):
        manifest,units,audit=encode_bundle(panels,metadata)
        out=args.root/("bridge-"+stage);out.mkdir(parents=True,exist_ok=True)
        (out/"encoding.json").write_bytes(manifest);(out/"units.json").write_bytes(units)
        audits[stage]=audit
    print(json.dumps(audits,indent=2))
