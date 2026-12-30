"""Local-only fresh excerpt qualification inputs; never publish reading text.

Suetonius supplies unique common chapter addresses. Arabic–Latin witnesses
supply whole-work identity controls only, since their units have no common
numbering; distinct-work controls are not claims of exhaustive passage nulls.
"""
import argparse
import hashlib
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET

from prepare_causis_benchmark import NS, SKIP

LATIN_REVISION = "b90cd90b1721c76bbf692540a9d006a2373c1e8a"
LATIN_FILES = {
    "la": ("phi1348.abo011.perseus-lat2.xml", 115147, "1c5bed719c5f27248406c44f031dafeec2f936aa5bbefec1ad665b2bd9eccb54", "69c11e05770b504c2fab1264f076e533f2b399bc"),
    "en": ("phi1348.abo011.perseus-eng2.xml", 193348, "3f858d88b8e6ce07cde29c79bcd0badea0e9b10108d7697769ce1c709c5ebc05", "ad2964aee61715dc4f431e26222aedb2ade302ed"),
}
ARABIC_WORKS = ("alcorpus-alex-sens","alcorpus-fara-int","alcorpus-kindi-som","alcorpus-zahel-elect")
LICENCE = "https://creativecommons.org/licenses/by-sa/4.0/"
def digest(raw):return hashlib.sha256(raw).hexdigest()


def reading(node):
    tag = node.tag.rsplit("}",1)[-1]
    if tag in SKIP | {"bibl","gap","del"}:
        return ""
    if tag == "choice":
        children=sorted(c.tag.rsplit("}",1)[-1] for c in node)
        if children==["abbr","expan"]: selected=node.find(NS+"expan")
        elif children==["corr","sic"]: selected=node.find(NS+"corr")
        else: raise ValueError("Unreviewed editorial choice")
        return reading(selected)
    if tag not in {"body","div","p","l","q","foreign","hi","placeName","persName","expan","ex","sic","corr"}:
        raise ValueError(f"Unreviewed reading tag: {tag}")
    text = node.text or ""
    for c in node:
        value = reading(c)
        if c.tag.rsplit("}",1)[-1] in {"div","p","l"}:value=" "+value+" "
        text += value+(c.tail or "")
    return text


def windows(node, lang):
    text=reading(node)
    if lang=="la":text=re.sub(r"(?<=\w)-\s*\n\s*(?=\w)","",text)
    words=text.split()
    if not words:raise ValueError("Empty reading")
    return [" ".join(words[i:i+32]) for i in range(0,len(words),32)]


def verified(raw, size, sha):
    if (len(raw),digest(raw))!=(size,sha):raise ValueError("Unverified witness")
    root=ET.fromstring(raw)
    if not any(n.get("target")==LICENCE for n in root.iter(NS+"licence")):
        raise ValueError("Missing edition-specific licence")
    return root


def latin_panel(directory):
    sides={}; audit={}
    for lang,(name,size,sha,blob) in LATIN_FILES.items():
        raw=(directory/name).read_bytes()
        root=verified(raw,size,sha)
        if hashlib.sha1(f"blob {len(raw)}\0".encode()+raw).hexdigest()!=blob:
            raise ValueError("Incorrect Git blob")
        body=root.find(NS+"text/"+NS+"body/"+NS+"div")
        expected="lat" if lang=="la" else "eng"
        if body is None or body.get("{http://www.w3.org/XML/1998/namespace}lang")!=expected or body.get("type")!=("edition" if lang=="la" else "translation"):
            raise ValueError("Incorrect edition identity")
        chapters=[x for x in body.iter(NS+"div") if x.get("subtype")=="chapter"]
        refs=[str(i) for i in range(1,90)]
        if [x.get("n") for x in chapters] != refs+([] if lang=="la" else ["appendix"]):
            raise ValueError("Unexpected chapter census")
        sides[lang]=[dict(ref=x.get("n"),windows=windows(x,lang)) for x in chapters[:16]]
        audit[lang]={"file":name,"bytes":size,"sha256":sha,"gitBlob":blob,
                     "editors":[" ".join("".join(e.itertext()).split()) for e in root.findall(".//"+NS+"teiHeader//"+NS+"editor")]}
    return sides,{"work":"Suetonius, Divus Julius","repository":"PerseusDL/canonical-latinLit",
                  "revision":LATIN_REVISION,"licence":"CC-BY-SA-4.0","witnesses":audit,
                  "referenceIds":[str(i) for i in range(1,17)],
                  "referenceType":"Common editorial chapter proxies; not adjudicated spans"}


def arabic_panel(directory):
    registry=json.loads(Path(__file__).with_name("alcorpus_works.json").read_text())
    records={r["id"]:r for r in registry["works"]}
    sides={};audits={}
    for work in ARABIC_WORKS:
        sides[work]={};audits[work]={}
        for lang in ("ar","la"):
            r=records[work+"."+lang];raw=(directory/(r["id"]+".xml")).read_bytes()
            root=verified(raw,r["bytes"],r["sha256"])
            body=root.find(NS+"text/"+NS+"body")
            if body is None:raise ValueError("No body")
            all_windows=windows(body,lang)
            # Partition the actual document independently by side into eight
            # consecutive pools. Deterministically sample at most six windows
            # across each pool, retaining beginning and end. No pseudo-gold.
            if len(all_windows)<8:raise ValueError("Insufficient reading windows")
            units=[]
            for i in range(8):
                lo=len(all_windows)*i//8;hi=len(all_windows)*(i+1)//8
                n=hi-lo
                picked=list(range(lo,hi)) if n<=6 else [lo+(n-1)*j//5 for j in range(6)]
                units.append(dict(ref=f"{work}:{lang}:{i}",windows=[all_windows[j] for j in picked]))
            sides[work][lang]=units
            audits[work][lang]={"id":r["id"],"sha256":r["sha256"],"bytes":r["bytes"],"credit":r["credit"],
                                "fullWindows":len(all_windows),"sampledWindows":sum(len(u["windows"]) for u in units)}
    return sides,{"source":"Arabic and Latin Corpus v0.4.0","mirrorRevision":registry["revision"],
                  "doi":"10.5281/zenodo.21065898","licence":"CC-BY-SA-4.0","works":audits,
                  "referenceType":"Same-work versus different-work identity only; no passage gold"}


def prepare(directory):
    latin,la_audit=latin_panel(directory); arabic,ar_audit=arabic_panel(directory)
    data={"latin":latin,"arabic":arabic}
    strings=list(dict.fromkeys(w for panel in [latin,*arabic.values()] for side in panel.values() for u in side for w in u["windows"]))
    encode=lambda obj:json.dumps(obj,ensure_ascii=False,separators=(",",":")).encode()
    manifest=encode({"pairs":{"windows":{"rows":[{"source":w,"target":w} for w in strings]}}})
    units=encode(data)
    return manifest,units,{"latin":la_audit,"arabic":ar_audit,"manifestSha256":digest(manifest),
                           "unitsSha256":digest(units),"uniqueWindows":len(strings),"windowWords":32}


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("sources",type=Path);p.add_argument("output",type=Path)
    a=p.parse_args();manifest,units,audit=prepare(a.sources)
    a.output.mkdir(parents=True,exist_ok=True)
    (a.output/"encoding.json").write_bytes(manifest);(a.output/"units.json").write_bytes(units)
    print(json.dumps(audit,indent=2))


if __name__=="__main__":main()
