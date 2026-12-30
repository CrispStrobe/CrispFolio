"""Audit exact TEI structural availability without deriving gold from order."""
import argparse
from collections import Counter
import json
from pathlib import Path
import xml.etree.ElementTree as ET
from prepare_alcorpus_paragraph_splits import NS, digest, REVISION

CANDIDATES={
 "alcorpus-avic-qual":"Arabic section headings and Latin part/chapter headings correspond topically; Latin part 1 has duplicate chapter number 4, so reference mapping needs an explicit heading audit, not order-only matching.",
 "alcorpus-avic-caelo":"Arabic numbered chapters; Latin unnumbered divisions. Equal counts are insufficient to establish translation correspondence.",
 "alcorpus-alpet-celorum":"Unequal segmentation; no common unique chapter identifiers established.",
 "alcorpus-avic-vircord":"Many unnumbered divisions, unequal counts; do not infer missing content from boundaries.",
 "alcorpus-ibntum-unione":"Unnumbered divisions, unequal counts; explicit cross-witness mapping required.",
 "alcorpus-theod-habit":"Single unnumbered body on both sides; no independent segment reference."
}


def audit(root):
    registry=json.loads(Path(__file__).with_name("alcorpus_works.json").read_text())
    if registry["revision"]!=REVISION:raise ValueError("Unexpected registry revision")
    out={}
    for work,note in CANDIDATES.items():
        sides={}
        for lang in ("ar","la"):
            row=next(r for r in registry["works"] if r["id"]==work+"."+lang)
            raw=(root/f"{work}.{lang}.xml").read_bytes()
            if digest(raw)!=row["sha256"]:raise ValueError("Unverified witness")
            tree=ET.fromstring(raw)
            if not any(n.get("target")=="https://creativecommons.org/licenses/by-sa/4.0/"
                       for n in tree.iter(NS+"licence")):raise ValueError("Missing licence")
            divs=list(tree.iter(NS+"div"))
            sides[lang]={"sha256":row["sha256"],"editionCredit":row["credit"],
              "divisions":len(divs),"types":dict(Counter(n.get("type") or "untyped" for n in divs)),
              "numberedDivisions":sum(bool(n.get("n")) for n in divs),
              "divisionHeadings":sum(n.find(NS+"head") is not None for n in divs)}
        out[work]={"status":"not yet independent gold","reason":note,"witnesses":sides}
    return {"source":"Arabic and Latin Corpus v0.4.0","mirrorRevision":REVISION,
            "licence":"CC-BY-SA-4.0","works":out}


def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("source_dir",type=Path)
    print(json.dumps(audit(p.parse_args().source_dir),indent=2))


if __name__=="__main__":main()
