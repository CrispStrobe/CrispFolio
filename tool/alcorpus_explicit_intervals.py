"""Edition-specific editorial interval link receipt, no semantic inference.

The approved pair is Ibn al-Jazzār's On Forgetfulness (Bos's printed
Arabic/Latin editions). Arabic edRef="#la" cites Bos's Latin paragraphs.
Only consecutive explicit boundary events define closed intervals. A
Latin paragraph inside an interval maps to the INTERVAL, not an exact
Arabic paragraph or word. Unknown leading/trailing material stays unknown.
"""
import argparse
import json
from pathlib import Path
from prepare_excerpt_comparability import verified
from prepare_pooled_retrieval import explicit_spans

WORK="alcorpus-jazzar-obl"
MARKERS=[2,3,4,5,7,8,10,13,14,16,17,18,19,20,21,22,24,27]


def build(source):
    registry=json.loads(Path(__file__).with_name("alcorpus_works.json").read_text())
    if registry["licence"]!="CC-BY-SA-4.0" or registry["tier"]!="B":
        raise ValueError("Unexpected source rights")
    records={r["id"]:r for r in registry["works"]}
    roots,metadata={},{}
    for lang in ("ar","la"):
        r=records[WORK+"."+lang]
        if r["licence"]!=registry["licence"] or r["language"]!=lang:
            raise ValueError("Unexpected witness")
        raw=(source/(r["id"]+".xml")).read_bytes()
        roots[lang]=verified(raw,r["bytes"],r["sha256"])
        metadata[lang]={k:r[k] for k in ("id","sha256","bytes","credit","path")}
    _,audit=explicit_spans(roots)
    links=[]
    for row in audit["closedIntervals"]:
        lo,hi=map(int,row["id"].split(":"))
        refs=row["latinParagraphs"]
        if refs!=list(range(lo,hi)):
            raise ValueError("Unverified interval")
        links.append({"id":row["id"],"relation":"source-cited-editorial-interval",
          "arabic":{"edition":WORK+".ar","edRef":"#la","unit":"paragraph","start":lo,"endExclusive":hi},
          "latin":{"edition":WORK+".la","unit":"paragraph","paragraphs":refs},
          "scope":"closed cited range; not a claim of word-level correspondence"})
    receipt={"schema":"crispfolio-explicit-editorial-interval-v1",
      "source":"Arabic and Latin Corpus v0.4.0","revision":registry["revision"],
      "licence":registry["licence"],"tier":registry["tier"],"witnesses":metadata,
      "editorialReference":"Bos 1994, pp. 226–232; Arabic edRef=#la",
      "arabicMarkers":audit["arabicMarkers"],"latinMarkers":audit["latinMarkers"],
      "links":links,
      "unknown":"Arabic unclosed prefix/suffix and finer offsets; Latin paragraphs outside closed intervals.",
      "readerPromotion":False}
    validate(receipt)
    return receipt


def validate(r):
    if (r["schema"]!="crispfolio-explicit-editorial-interval-v1" or r["licence"]!="CC-BY-SA-4.0"
        or r["tier"]!="B" or r["readerPromotion"] is not False):
        raise ValueError("Unexpected interval receipt")
    registry=json.loads(Path(__file__).with_name("alcorpus_works.json").read_text())
    records={w["id"]:w for w in registry["works"]}
    expected={lang:{k:records[WORK+"."+lang][k] for k in ("id","sha256","bytes","credit","path")}
              for lang in ("ar","la")}
    if r["revision"]!=registry["revision"] or r["witnesses"]!=expected:
        raise ValueError("Wrong pinned witness metadata")
    a,b=r["arabicMarkers"],r["latinMarkers"]
    if a!=MARKERS or b!=list(range(1,32)) or not set(a)<=set(b):
        raise ValueError("Invalid cited marker census")
    if len(r["links"])!=len(a)-1:
        raise ValueError("Incomplete closed interval census")
    for x,lo,hi in zip(r["links"],a,a[1:]):
        if (x["id"]!=f"{lo}:{hi}" or x["relation"]!="source-cited-editorial-interval"
            or x["arabic"]!={"edition":WORK+".ar","edRef":"#la","unit":"paragraph","start":lo,"endExclusive":hi}
            or x["latin"]!={"edition":WORK+".la","unit":"paragraph","paragraphs":list(range(lo,hi))}):
            raise ValueError("Invalid interval evidence")
    return r


def lookup(r,lang,marker):
    validate(r)
    if type(marker) is not int or marker<1 or lang not in ("ar","la"):
        raise ValueError("Expected positive milestone number and edition language")
    # Arabic exact starts only; Latin contained paragraph maps to entire
    # closed interval. No positional interpolation, including unknowns.
    matches=[x for x in r["links"] if (x["arabic"]["start"]==marker if lang=="ar"
                                      else marker in x["latin"]["paragraphs"])]
    if len(matches)>1:raise ValueError("Ambiguous cited interval")
    return matches[0] if matches else None


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("source",type=Path)
    p.add_argument("--lookup",choices=("ar","la"))
    p.add_argument("--marker",type=int)
    a=p.parse_args()
    receipt=build(a.source)
    if (a.lookup is None)!=(a.marker is None):
        raise ValueError("Provide both lookup language and marker")
    out=lookup(receipt,a.lookup,a.marker) if a.lookup else receipt
    print(json.dumps(out,ensure_ascii=False,indent=1,sort_keys=True))


if __name__=="__main__":main()
