"""Edition-checked Arabic–Latin paragraph/chapter panels, local text only.

Common unique editorial IDs are reference proxies, not reviewed translations.
Unmatched or duplicate IDs remain unknown and are excluded before sampling.
"""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET

from prepare_causis_benchmark import NS, SKIP, REVISION

WORKS = {
    "development": ("alcorpus-alcab-intro",
                    "7c5d99b61b0d3a67e7585c141e5e721b97cf6e0c220fe6468ed99c373138234f",
                    "a8cd4ebe94022a2b695683d70cf7dd630e13dfb82f4850622b8f897725e91e9a"),
    "qualification": ("alcorpus-nico-plan",
                      "8bb1d88b66c6c15eb38544ef89859a203c81f9361b4b5185149c6c9d3e0adfe0",
                      "5bd12191d9106af8c31021b4b89b34fa63d6fe82504c95886aecfc7a156f8ad0"),
    "chapter-confirmation": ("alcorpus-albu-abbr",
                      "c1717306501e38bd2ea52505116f1d81db60f4644eda09605bb20eeb5cb2989d",
                      "0fed47b405bd7e36b24b247183a7b4ecb5bff414fd47cdbd3951c6be877d3c42"),
    "meteorology-confirmation": ("alcorpus-aris-meteora",
                      "19f3d3d0f4b516fc2ae299ec236535eb4cc52a46ae42547cb5b67260313dfcb6",
                      "bed29c863591acbdbd18738c5c6b1a18eedf6f340a88a7865c378f6e0427fec6"),
}
ROMAN = {s: str(i+1) for i,s in enumerate(("I","II","III","IV","V"))}
N = 48


def digest(b):
    return hashlib.sha256(b).hexdigest()


def reading(node):
    text = node.text or ""
    for child in node:
        if child.tag.rsplit("}",1)[-1] not in SKIP:
            text += reading(child)
        text += child.tail or ""
    return text


def extract(path, expected, work, lang):
    raw = path.read_bytes()
    if digest(raw) != expected:
        raise ValueError(f"Unverified witness {path.name}")
    tree = ET.fromstring(raw)
    if not any(n.get("target") == "https://creativecommons.org/licenses/by-sa/4.0/"
               for n in tree.iter(NS+"licence")):
        raise ValueError("Missing edition licence")
    rows = []
    if work in ("alcorpus-albu-abbr","alcorpus-aris-meteora"):
        if work=="alcorpus-aris-meteora":
            chapter_rows=[(f"{t.get('n')}:{c.get('n')}",c)
                          for t in tree.iter(NS+"div") if t.get("type")=="tractatus" and t.get("n")
                          for c in t.iter(NS+"div") if c.get("type")=="chapter" and c.get("n")]
        else:
            chapter_rows=[(c.get("n"),c) for c in tree.iter(NS+"div")
                          if c.get("type")=="chapter" and c.get("n")]
        for ref,c in chapter_rows:
            text=reading(c)
            if lang=="la": text=re.sub(r"(?<=\w)-\s*\n\s*(?=\w)", "", text)
            words=text.split()
            rows.append((ref,[" ".join(words[i:i+32]) for i in range(0,len(words),32)]))
        count=Counter(ref for ref,_ in rows)
        return {ref:w for ref,w in rows if count[ref]==1 and w}, dict(count)
    for chapter in tree.iter(NS+"div"):
        if chapter.get("type") != "chapter":
            continue
        ch = chapter.get("n")
        if work == "alcorpus-alcab-intro":
            ch = ROMAN.get(ch,ch)
        for p in chapter.iter(NS+"p"):
            pn = p.get("n")
            if not ch or not pn:
                continue
            # Nicolaus paragraph numbering is global across chapters.
            ref = f"{ch}:{pn}" if work == "alcorpus-alcab-intro" else pn
            text = reading(p)
            if lang == "la":
                text = re.sub(r"(?<=\w)-\s*\n\s*(?=\w)", "", text)
            words = text.split()
            rows.append((ref, [" ".join(words[i:i+32]) for i in range(0,len(words),32)]))
    count=Counter(ref for ref,_ in rows)
    return {ref:w for ref,w in rows if count[ref]==1 and w}, dict(count)


def prepare(root, split):
    work, ar, la = WORKS[split]
    a, ac = extract(root/f"{work}.ar.xml", ar, work, "ar")
    b, bc = extract(root/f"{work}.la.xml", la, work, "la")
    # Prefer the first fixed number of common IDs in Arabic reading order. Insist that
    # their Latin order agrees; never infer negatives from absent numbering.
    n={"chapter-confirmation":7,"meteorology-confirmation":12}.get(split,N)
    refs = [ref for ref in a if ref in b][:n]
    if len(refs)!=n or refs != [ref for ref in b if ref in set(refs)]:
        raise ValueError("Unexpected common-reference order or count")
    rows = {"ar":[{"ref":r,"windows":a[r]} for r in refs],
            "la":[{"ref":r,"windows":b[r]} for r in refs]}
    strings = list(dict.fromkeys(w for units in rows.values() for u in units for w in u["windows"]))
    manifest = {"pairs":{"windows":{"rows":[{"source":w,"target":w} for w in strings]}}}
    encoding = json.dumps(manifest,ensure_ascii=False,separators=(",",":")).encode()
    units = json.dumps(rows,ensure_ascii=False,separators=(",",":")).encode()
    # Exact edition credit comes from the same pinned witness registry,
    # not from a guessed translator or an inferred reference ID.
    registry=json.loads((Path(__file__).with_name("alcorpus_works.json")).read_text())
    credits={r["language"]:r["credit"] for r in registry["works"] if r["id"].rsplit(".",1)[0]==work}
    if set(credits)!={"ar","la"}: raise ValueError("Missing edition credits")
    audit = {"work":work,"split":split,"source":"Arabic and Latin Corpus v0.4.0",
             "doi":"10.5281/zenodo.21065898","mirrorRevision":REVISION,"licence":"CC-BY-SA-4.0",
             "witnessSha256":{"ar":ar,"la":la},"manifestSha256":digest(encoding),
             "unitsSha256":digest(units),"referenceIds":refs,
             "commonUniqueIds":len(a.keys()&b.keys()),
             "unknownOrNonuniqueIds":{"ar":len(set(ac)-set(a.keys()&b.keys())),
                                      "la":len(set(bc)-set(a.keys()&b.keys()))},
             "uniqueWindows":len(strings),"windowWidthWords":32,"editionCredits":credits,
             "referenceType":"Common unique editorial "+("chapter" if "confirmation" in split else "paragraph")+" identifiers, not human span gold; unmatched IDs unknown."}
    return encoding,units,audit


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("source_dir",type=Path)
    p.add_argument("split",choices=WORKS)
    p.add_argument("output",type=Path)
    a=p.parse_args()
    encoding,units,audit=prepare(a.source_dir,a.split)
    a.output.mkdir(parents=True,exist_ok=True)
    (a.output/"encoding.json").write_bytes(encoding)
    (a.output/"units.json").write_bytes(units)
    print(json.dumps(audit,indent=2))


if __name__=="__main__":
    main()
