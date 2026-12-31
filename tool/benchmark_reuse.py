"""Latin parallel retrieval, with constructed controls separate from real excerpts."""
import argparse
import html
import json
from pathlib import Path
import re
import numpy as np
from reuse_encoder import checked, encode
from passage_reuse import PassageIndex

BIBLE = "742a5d5aa2bb6342bd89bf38b109900a7db9342ada55385e40c82fb905a33ef8"
CONF = "5c7ff39c505d3d7abb5d260761b33dad0e4fcbf3c4d7eaf49ea903a2e21f17a8"


def sources(bible, conf):
    books = json.loads(checked(bible, BIBLE))["books"]
    verses = [(v["name"],v["text"]) for w in books for c in w["chapters"]
              for v in c["verses"] if v["text"].strip()]
    raw = checked(conf, CONF).decode("latin1")
    parts = re.split(r"(?m)^\s*(1\.\d+\.\d+)\s*$",raw)
    sections = {}
    for key, text in zip(parts[1::2],parts[2::2],strict=True):
        text = text.split("</p>",1)[-1].split("</p>",1)[0]
        sections[key] = " ".join(html.unescape(re.sub("<[^>]+>", " ",text)).split())
    if len(sections)!=31 or any(not v for v in sections.values()):
        raise ValueError("Unexpected section structure")
    windows = []
    for key,t in sections.items():
        words = t.split()
        for i in range(0,len(words),16):
            windows.append((key," ".join(words[i:i+32])))
            if i+32>=len(words):
                break
    return verses, windows, sections


def probes(sections):
    for key,start,end,refs in [
        ("1.1.1","magnus es","valde",["Psalms 47:2","Psalms 95:4","Psalms 144:3","I Chronicles 16:25"]),
        ("1.1.1","magna virtus","numerus",["Psalms 146:5"]),
        ("1.1.1","superbis","resistis",["James 4:6","I Peter 5:5"]),
        ("1.1.1","aut quomodo","praedicante",["Romans 10:14"]),
        ("1.1.1","et laudabunt","requirunt eum",["Psalms 21:27"]),
        ("1.2.2","etsi descendero","ades",["Psalms 138:8"]),
        ("1.7.12","in iniquitate","aluit",["Psalms 50:7"]),
    ]:
        s = sections[key]
        i = s.index(start)
        yield "excerpt",key,s[i:s.index(end,i)+len(end)],refs
    for target, query in [
        ("1.1.1","The human heart cannot settle until it finds repose in its maker."),
        ("1.7.11","An infant too young to speak watched another baby nursing with bitter jealousy."),
        ("1.13.21","I wept over the dying queen of Carthage but shed no tears for my own spiritual death."),
        ("1.6.8","I learnt what my own infancy was like by observing other babies."),
        ("1.13.20","As a schoolboy I hated studying Greek but came to love Latin."),
    ]:
        yield "constructed","anonymous",query,[target]
    for query in ("The accountant compared the customs duties on wool and timber.",
                  "After the storm the sailors repaired the mast with a bronze clamp."):
        yield "control","anonymous",query,[]


def evaluate(verses, windows, items, vectors):
    n = len(verses)
    normal = PassageIndex(*zip(*verses),vectors[:n])
    combined = PassageIndex(*zip(*(verses+windows)),vectors[:n+len(windows)])
    augustine = PassageIndex(*zip(*windows),vectors[n:n+len(windows)])
    result = []
    for (kind,origin,q,expected), v in zip(items,vectors[n+len(windows):],strict=True):
        index = normal if kind == "excerpt" else combined
        row = dict(kind=kind, origin=origin, expected=expected)
        for method in ("lexical","semantic","hybrid"):
            hits = index.rank(q,v,5,method)
            row[method] = [h["source"] for h in hits]
            if method == "hybrid":
                row["bestCosine"] = round(hits[0]["cosine"],5)
                row["gap"] = round(hits[0]["score"]-hits[1]["score"],5)
        if kind != "excerpt":
            row["augustineShortlist"] = [h["source"] for h in augustine.rank(q,v,5)]
        result.append(row)
    return dict(verses=n, windows=len(windows), probes=result)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    for key in ("bible","conf","model"):
        parser.add_argument(key,type=Path)
    args = parser.parse_args()
    verses, windows, sections = sources(args.bible,args.conf)
    items = list(probes(sections))
    texts = [t for _,t in verses+windows] + [r[2] for r in items]
    # Keep batches separate so that the verse index can be cached independently.
    vectors = np.vstack([encode(texts[:len(verses)],args.model),encode(texts[len(verses):],args.model)])
    print(json.dumps(evaluate(verses,windows,items,vectors),sort_keys=True))
