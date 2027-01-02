"""Pinned locally sampled overlapping-window work identity diagnostic.

The previous qualification roster is explicitly *development* here. The
new qualification roster has not appeared in either work-identity protocol.
Same-work identity is not evidence that arbitrary passages overlap.
"""
import argparse
import json
from pathlib import Path
import re

from prepare_excerpt_comparability import NS, digest, verified, reading

PANELS={
    "development": ("alcorpus-averiunior-int", "alcorpus-avic-log",
                    "alcorpus-avic-qual", "alcorpus-gazali-maqasid",
                    "alcorpus-ibntum-unione"),
    "qualification": ("alcorpus-avic-an", "alcorpus-avic-met",
                      "alcorpus-avic-caelo", "alcorpus-aver-epparv"),
}
STRATA=6
WIDTH=64
STRIDE=32
WINDOWS=3
BLOCK=WIDTH+STRIDE*(WINDOWS-1)


def sample(words):
    """Select a complete contiguous central block independently per stratum."""
    if len(words)<STRATA*BLOCK:
        raise ValueError("Insufficient words for complete strata")
    groups=[]
    for i in range(STRATA):
        lo,hi=len(words)*i//STRATA,len(words)*(i+1)//STRATA
        start=lo+(hi-lo-BLOCK)//2
        groups.append([" ".join(words[start+j*STRIDE:start+j*STRIDE+WIDTH])
                       for j in range(WINDOWS)])
    return groups


def prepare(source,split):
    registry=json.loads(Path(__file__).with_name("alcorpus_works.json").read_text())
    if registry["licence"]!="CC-BY-SA-4.0" or registry["tier"]!="B":
        raise ValueError("Unexpected corpus licence")
    records={r["id"]:r for r in registry["works"]}
    data,witnesses={},{}
    for work in PANELS[split]:
        data[work],witnesses[work]={},{}
        for lang in ("ar","la"):
            r=records[work+"."+lang]
            if r["licence"]!="CC-BY-SA-4.0" or r["language"]!=lang:
                raise ValueError("Unexpected witness licence/language")
            raw=(source/(r["id"]+".xml")).read_bytes()
            root=verified(raw,r["bytes"],r["sha256"])
            body=root.find(NS+"text/"+NS+"body")
            if body is None:raise ValueError("Missing edition body")
            txt=reading(body)
            if lang=="la":txt=re.sub(r"(?<=\w)-\s*\n\s*(?=\w)","",txt)
            words=txt.split()
            groups=sample(words)
            data[work][lang]=groups
            witnesses[work][lang]={"id":r["id"],"sha256":r["sha256"],
                "bytes":r["bytes"],"credit":r["credit"],
                "totalWords":len(words),"uniqueWordPositions":STRATA*BLOCK,
                "encodedWindows":STRATA*WINDOWS}
    strings=list(dict.fromkeys(w for panel in data.values() for side in panel.values()
                               for group in side for w in group))
    enc=lambda x:json.dumps(x,ensure_ascii=False,separators=(",",":")).encode()
    manifest=enc({"pairs":{"windows":{"rows":[{"source":w,"target":w} for w in strings]}}})
    units=enc(data)
    return manifest,units,{"split":split,"source":"Arabic and Latin Corpus v0.4.0",
        "revision":registry["revision"],"doi":"10.5281/zenodo.21065898",
        "licence":"CC-BY-SA-4.0","witnesses":witnesses,
        "manifestSha256":digest(manifest),"unitsSha256":digest(units),
        "strata":STRATA,"windowWords":WIDTH,"strideWords":STRIDE,
        "windowsPerStratum":WINDOWS,"uniqueWindows":len(strings),
        "referenceType":"Independently sampled whole-work identity only; not exhaustive passage-null gold."}


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("source",type=Path);p.add_argument("split",choices=PANELS)
    p.add_argument("out",type=Path)
    a=p.parse_args()
    m,u,audit=prepare(a.source,a.split)
    a.out.mkdir(parents=True,exist_ok=True)
    (a.out/"encoding.json").write_bytes(m);(a.out/"units.json").write_bytes(u)
    print(json.dumps(audit,indent=2))


if __name__=="__main__":main()
