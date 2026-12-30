"""Independent, local-only Arabic/Latin verse-boundary qualification panels.

Public-domain editions; explicit STEPBible CC BY 4.0 versification rows
independently establish genuine one-to-two verse membership, not span gold.
No biblical text is committed. AVD uses the same chapter counts as the
English/Hebrew column in the three selected passages.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
from zipfile import ZipFile
import benchmark_paragraph_splits as old

REVISION="5de0a47f35f0fc13dfe1430d104e5db8a4285f9c"
STEP_URL="https://github.com/STEPBible/STEPBible-Data/tree/"+REVISION+"/Versification"
PINS={"step-tvtms.txt":"c42cdfec1ae82d3e0c7e2f6a89d73bbed28ede4cf3fe18d5582626881e8d5c78",
      "arb-vd_vpl.zip":"2572abfd1c9c226e2a4aba34e226ca8ef0420ed2bda43e494f2e97b0329dd304",
      "latVUC_vpl.zip":"e1fcace2c1a39bd37dfb2d4d413ca0ebda086f9a1aa6f71f2eb58fcede7faeaf"}
# Fixed passages surround independently described natural subdivisions and
# Isaiah 45 is withheld: the available Clementine Vulgate has 25 verses,
# not the 26 required by that conditional TVTMS subdivision.
# use unchanged local verses before/after. No scores used for selection.
PANELS={"bible-job16":("Job","JOB",16,1,9,4,22),
        "bible-num20":("Num","NUM",20,22,29,28,29),
        "bible-amos6":("Amo","AMO",6,6,14,10,14)}
AUDIT=Path(__file__).parent.parent/"docs/benchmarks/bible-bracket-source-audit.json"


def checked(root,name):
    data=(root/name).read_bytes()
    if hashlib.sha256(data).hexdigest()!=PINS[name]:raise ValueError("Unverified external source "+name)
    return data


def verses(root,edition):
    checked(root,edition+"_vpl.zip")
    with ZipFile(root/(edition+"_vpl.zip")) as z:
        about=z.read(edition+"_about.htm").decode("utf-8-sig")
        if "Public Domain" not in about:raise ValueError("Missing edition licence")
        rows={}
        for line in z.read(edition+"_vpl.txt").decode("utf-8-sig").splitlines():
            m=re.fullmatch(r"(\S+) (\d+):(\d+) (.+)",line)
            if not m:continue
            book,ch,v,text=m.groups();key=(book,int(ch),int(v))
            if key in rows:raise ValueError("Duplicate verse")
            rows[key]=text
        return rows


def build(root):
    step=checked(root,"step-tvtms.txt").decode("utf-8-sig")
    if "Data created by www.STEPBible.org based on work at Tyndale House Cambridge (CC BY 4.0)" not in step:raise ValueError("Missing reference grant")
    fields=[r.split("\t") for r in step.splitlines()]
    ar,la=verses(root,"arb-vd"),verses(root,"latVUC")
    panels={}
    for name,(abbr,book,ch,start,end,split,last) in PANELS.items():
        ref=f"{abbr}.{ch}:"
        test=["TEST: If...",ref+str(last)+"=Last",ref+str(last)+"=Last",ref+str(last+1)+"=Last"]
        subdiv=["SubdividedVerse",ref+str(split),ref+str(split),ref+str(split)+f"-{split+1}"]
        if not any(r[:4]==test for r in fields) or not any(r[:4]==subdiv for r in fields):raise ValueError("Mapping or chapter census changed")
        if max(v for b,c,v in ar if b==book and c==ch)!=last or max(v for b,c,v in la if b==book and c==ch)!=last+1:raise ValueError("Edition tradition mismatch")
        rows={"ar":[],"la":[]}
        def add(lang,v,gold,text):
            # Verses are short, so use fixed eight-word windows for this
            # out-of-domain stress test rather than 32-word chapter windows.
            words=text.split()
            rows[lang].append(dict(ref=str(v),refs=[str(gold)],windows=[" ".join(words[i:i+8]) for i in range(0,len(words),8)]))
        for v in range(start,end+1):
            add("ar",v,v,ar[book,ch,v])
            for w in ([v] if v<split else [v,v+1] if v==split else [v+1]):
                add("la",w,v,la[book,ch,w])
        strings=list(dict.fromkeys(w for side in rows.values() for row in side for w in row["windows"]))
        manifest=json.dumps({"pairs":{"windows":{"rows":[{"source":w,"target":w} for w in strings]}}},ensure_ascii=False,separators=(",",":")).encode()
        units=json.dumps(rows,ensure_ascii=False,separators=(",",":")).encode()
        edges=[[a["ref"],b["ref"]] for a in rows["ar"] for b in rows["la"] if a["refs"]==b["refs"]]
        audit=dict(source="STEPBible TVTMS; eBible.org Van Dyck and Clementine Vulgate",referenceLicence="CC-BY-4.0",
                   referenceCredit="Tyndale House Cambridge and STEPBible.org",referenceUrl=STEP_URL,editionLicence="Public Domain",
                   editions={"ar":"https://ebible.org/details.php?id=arb-vd","la":"https://ebible.org/details.php?id=latVUC"},
                   sourceSha256=PINS,passage=f"{book} {ch}:{start}–{end}",naturalSplit=[str(split),[str(split),str(split+1)]],
                   manifestSha256=old.digest(manifest),unitsSha256=old.digest(units),referenceEdges=edges,uniqueWindows=len(strings),
                   referenceType="Published conditional versification mapping and verified chapter-final counts; not annotated translation spans",
                   windowWidthWords=8)
        panels[name]=(manifest,units,audit)
    return panels


def load_panel(root,name):
    audit=json.loads(AUDIT.read_text())[name]
    old.PINS[name]=(audit["manifestSha256"],audit["unitsSha256"])
    path=root/name
    a,b,verified=old.load(name,path/"encoding.json",path/"units.json",root/(name+"-vectors.jsonl"))
    data=json.loads((path/"units.json").read_text())
    def side(lang,vs):return [(frozenset(r["refs"]),v) for r,(_,v) in zip(data[lang],vs)]
    return side("ar",a),side("la",b),verified


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("sources",type=Path);p.add_argument("root",type=Path);args=p.parse_args()
    audits={}
    for name,(manifest,units,audit) in build(args.sources).items():
        out=args.root/name;out.mkdir(parents=True,exist_ok=True)
        (out/"encoding.json").write_bytes(manifest);(out/"units.json").write_bytes(units)
        audits[name]=audit
    print(json.dumps(audits,indent=2))
