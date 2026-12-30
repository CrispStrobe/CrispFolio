"""Fresh independently numbered Arabic–Latin chapter reference panel.

Heading-only audit: Arabic printed ordinals and Latin editorial IDs are checked
before extraction. Translation correspondence is a chapter-level proxy, not
exhaustive span gold. No text/windows are published.
"""
import argparse
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET

from prepare_alcorpus_paragraph_splits import NS, REVISION, reading, digest

WORK="alcorpus-avic-gen"
SHA={"ar":"3306aea0e3b73dbf538913fcf8cba4e8f61f2a034a3a17e03256d99d3729bf26",
     "la":"59dce0eded9941d34066d2479f72a69670b8d1d5f71215803a3748a00d925ef8"}
ORDINALS=("الأول","الثاني","الثالث","الرابع","الخامس","السادس","السابع","الثامن",
          "التاسع","العاشر","الحادى عشر","الثانى عشر","الثالث عشر","الرابع عشر","الخامس عشر")
# Last six complete chapters chosen before inference to cap the CPU/model budget.
REFS=[str(i) for i in range(10,16)]


def read(path, lang):
    raw=path.read_bytes()
    if digest(raw)!=SHA[lang]: raise ValueError("Unverified witness")
    root=ET.fromstring(raw)
    if not any(n.get("target")=="https://creativecommons.org/licenses/by-sa/4.0/"
               for n in root.iter(NS+"licence")):
        raise ValueError("Missing edition licence")
    chapters=[n for n in root.iter(NS+"div") if n.get("type")=="chapter"]
    if len(chapters)!=15: raise ValueError("Unexpected chapter census")
    rows=[]
    for i,c in enumerate(chapters,1):
        h=c.find(NS+"head")
        if h is None: raise ValueError("Missing independently printed chapter heading")
        heading=" ".join("".join(h.itertext()).split())
        if lang=="ar" and not heading.startswith("الفصل "+ORDINALS[i-1]+" "):
            raise ValueError("Unexpected Arabic ordinal")
        if lang=="la" and c.get("n")!=str(i):
            raise ValueError("Unexpected Latin chapter id")
        if str(i) not in REFS: continue
        text=reading(c)
        if lang=="la":text=re.sub(r"(?<=\w)-\s*\n\s*(?=\w)","",text)
        words=text.split()
        windows=[" ".join(words[j:j+32]) for j in range(0,len(words),32)]
        if not windows:raise ValueError("Empty chapter")
        rows.append({"ref":str(i),"windows":windows})
    return rows


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("source_dir",type=Path);p.add_argument("output",type=Path)
    a=p.parse_args()
    rows={l:read(a.source_dir/f"{WORK}.{l}.xml",l) for l in ("ar","la")}
    strings=list(dict.fromkeys(w for units in rows.values() for r in units for w in r["windows"]))
    manifest={"pairs":{"windows":{"rows":[{"source":w,"target":w} for w in strings]}}}
    encoding=json.dumps(manifest,ensure_ascii=False,separators=(",",":")).encode()
    units=json.dumps(rows,ensure_ascii=False,separators=(",",":")).encode()
    registry=json.loads(Path(__file__).with_name("alcorpus_works.json").read_text())
    credits={r["language"]:r["credit"] for r in registry["works"] if r["id"].rsplit(".",1)[0]==WORK}
    if set(credits)!={"ar","la"}:raise ValueError("Missing edition credits")
    a.output.mkdir(parents=True,exist_ok=True)
    (a.output/"encoding.json").write_bytes(encoding);(a.output/"units.json").write_bytes(units)
    print(json.dumps({"work":WORK,"source":"Arabic and Latin Corpus v0.4.0",
      "doi":"10.5281/zenodo.21065898","mirrorRevision":REVISION,"licence":"CC-BY-SA-4.0",
      "witnessSha256":SHA,"editionCredits":credits,"manifestSha256":digest(encoding),
      "unitsSha256":digest(units),"referenceIds":REFS,"fullHeadingCensus":15,
      "uniqueWindows":len(strings),"windowWidthWords":32,
      "referenceType":"Independently numbered chapter headings, cross-checked by topic; not reviewed span gold."},indent=2))


if __name__=="__main__":main()
