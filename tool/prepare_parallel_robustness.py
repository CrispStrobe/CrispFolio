#!/usr/bin/env python3
"""Local-only development / untouched-work inputs, compatible with the Dart E5 encoder."""
import argparse
import hashlib
import json
from pathlib import Path
from prepare_parallel_stress import (ROOT, HF, ARISTOTLE_REV, UGARIT, checked, keyed,
                                     select, prepare)

def digest(raw):
    return hashlib.sha256(raw).hexdigest()

def json_bytes(obj):
    return json.dumps(obj,ensure_ascii=False,separators=(",",":")).encode()


def aristotle_panel(directory, workid, count):
    w = next(w for w in json.loads((ROOT / "aristotle_works.json").read_text())["works"]
             if w["id"] == workid)
    sides, inputs = [], []
    for lang in ("grc", "eng"):
        v = w["variants"][lang]
        data = json.loads(checked(directory, f"{workid}-{lang}.json", v["bytes"], v["sha256"]))
        if len(data) != v["rows"]:
            raise ValueError("Unexpected column census")
        sides.append(keyed((r["ref"], r["text"]) for r in data))
        inputs.append(dict(url=HF+ARISTOTLE_REV+"/"+v["file"], bytes=v["bytes"],
                           sha256=v["sha256"], licence=v["licence"], credit=v["credit"],
                           edition=v["edition"]))
    return dict(id=workid+"-eng" if workid == "Poet" else workid, pair="grc-eng",
                labelKind="shared Bekker-column proxy", availablePairs=len(sides[0]), inputs=inputs,
                rows=select(*sides, count))


def ugarit_english(directory):
    raw = checked(directory, "grc-eng-goldstandards.json", 167981,
                  "20f274234b87e05aa04b43f3f7f4a3069e24d792856bfd01f0c5cc5622e2ce45")
    checked(directory, "LICENSE-CC-BY-SA.md", 20132,
            "f68d5a3f2bcfd9d310380132048d079898d0b67c7e457bfc3ee60397b6a3c8bd")
    rows = json.loads(raw)
    if len(rows) != 274 or any(not row["alignment"] for row in rows):
        raise ValueError("Wrong annotation census")
    # Keep independently paired unique texts, excluding exact duplicates on either side.
    from collections import Counter
    norm = lambda s: " ".join(s.split())
    a, b = [Counter(norm(r[k]) for r in rows) for k in ("grc", "eng")]
    eligible = [(str(i),r) for i,r in enumerate(rows)
                if a[norm(r["grc"])] == b[norm(r["eng"])] == 1]
    return dict(id="ugarit-grc-eng", pair="grc-eng", labelKind="independent paired sentences",
                availablePairs=len(eligible),
                inputs=[dict(url=UGARIT+"grc-eng/grc-eng-goldstandards.json", bytes=len(raw),
                             sha256=digest(raw), licence="CC-BY-SA-4.0 annotations; local-only text",
                             credit="Palladino, Shamsian, Yousef, Wright, d’Orange Ferreira and dos Reis"),
                        dict(url=UGARIT+"LICENSE-CC-BY-SA.md",bytes=20132,
                             sha256="f68d5a3f2bcfd9d310380132048d079898d0b67c7e457bfc3ee60397b6a3c8bd")],
                rows=select(keyed((i,r["grc"]) for i,r in eligible),
                            keyed((i,r["eng"]) for i,r in eligible),24))


def damage(text):
    return " ".join(w[:-1] if i%7==2 and len(w)>2 else w
                    for i,w in enumerate(text.split()) if i%5!=4)


def windows(text, width=24):
    words = text.split()
    if not words:
        raise ValueError("Empty window unit")
    return [" ".join(words[i:i+width]) for i in range(0,len(words),width)]


def permute(items):
    return [items[i] for i in sorted(range(len(items)),
            key=lambda i: hashlib.sha256(f"stress-v1:{i}".encode()).hexdigest())]


def scenarios(a,b):
    if len(a)!=len(b) or len(a)<6:
        raise ValueError("Invalid panel")
    n=len(a)
    omit=lambda xs,keep:[x for i,x in enumerate(xs) if keep(i)]
    # An index references the local unit, not an edition address. Damaged rows
    # keep their label only in the evaluator's separate manifest.
    corrupted=lambda xs:[(r,damage(t) if i%3==1 else t) for i,(r,t) in enumerate(xs)]
    da,db=corrupted(a),corrupted(b)
    swap=list(b)
    for i in range(1,n-1,4):
        swap[i],swap[i+1]=swap[i+1],swap[i]
    return {
        "intact":(a,b),
        "source-omissions":(omit(a,lambda i:i%4!=0),b),
        "target-omissions":(a,omit(b,lambda i:i%4!=2)),
        "contiguous-omission":(a,omit(b,lambda i:i<n//3 or i>=2*n//3)),
        "adjacent-swaps":(a,swap),
        "global-permutation":(a,permute(b)),
        "target-corruption":(a,db),
        "both-corrupted":(da,db),
        "mixed":(omit(a,lambda i:i%4!=0),permute(omit(db,lambda i:i%4!=2))),
        "disjoint":(a[:n//2],b[n//2:]),
    }


def pack(panels, directory, split, limit=None):
    directory.mkdir(parents=True,exist_ok=True)
    strings={}
    ids=[]
    for p in panels:
        def side(k):
            return [(r["ref"],r[k]) for r in p["rows"]]
        cases={}
        for name,(a,b) in scenarios(side("source"),side("target")).items():
            def units(items):
                out=[]
                for ref,text in items:
                    all_windows=windows(text)
                    if limit is not None and len(all_windows)>limit:
                        all_windows=[all_windows[i*(len(all_windows)-1)//(limit-1)] for i in range(limit)]
                    indexes=[strings.setdefault(w,len(strings)) for w in all_windows]
                    out.append(dict(ref=ref, windows=indexes, words=len(text.split())))
                return out
            cases[name]=[units(a),units(b)]
        ids.append(dict(**{k:v for k,v in p.items() if k!="rows"},
                        selectedRefs=[r["ref"] for r in p["rows"]],cases=cases))
    encoding=json_bytes(dict(pairs={"windows":{"rows":[dict(source=w,target=w) for w in strings]}}))
    (directory/"encoding.json").write_bytes(encoding)
    manifest=dict(schema="parallel-robustness-v1",split=split,windowWidth=24,
                  encodingSha256=digest(encoding),maxWindowsPerUnit=limit,panels=ids)
    (directory/"manifest.json").write_bytes(json_bytes(manifest))
    print(split,len(strings),digest(encoding))


def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("input",type=Path)
    parser.add_argument("output",type=Path)
    parser.add_argument("--limit",type=int)
    parser.add_argument("--confirm-only",action="store_true")
    parser.add_argument("--full-controls-only",action="store_true")
    args=parser.parse_args()
    if args.limit is not None and args.limit<2:raise ValueError("Need at least two sampled windows")
    if args.confirm_only:
        if args.limit!=3:raise ValueError("Confirmation uses the frozen three-window protocol")
        pack([aristotle_panel(args.input,w,8) for w in ("Lin","SE")],
             args.output/"confirmation","confirmation",args.limit)
        return
    prior=prepare(args.input)["panels"]
    poet=aristotle_panel(args.input,"Poet",8)
    if args.full_controls_only:
        for panel in [prior[1],poet]:
            pack([panel],args.output/("full-"+panel["id"]),"full-"+panel["id"])
        return
    english=ugarit_english(args.input)
    # Same Greek Poetics passages are a controlled development comparison.
    # Ugarit sentence pairs are a short-unit control, not a held-out work:
    # Greek source may overlap the previously viewed Ugarit Latin collection.
    dev=prior+[poet,english]
    qual=[aristotle_panel(args.input,w,8) for w in ("Int","MA")]
    pack(dev,args.output/"development","development",args.limit)
    pack(qual,args.output/"qualification","qualification",args.limit)
    pack([p for p in dev if p["id"]=="Mem"],args.output/"base-memory","base-memory",args.limit)
    pack([prior[0]],args.output/"full-poet","full-poet")


if __name__=="__main__":
    main()
