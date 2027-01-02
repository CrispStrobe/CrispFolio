"""Second independent structural cohort; fixed before confirmation scores."""
import argparse
import json
from pathlib import Path
from prepare_paired_historical_panels import NS, reading, one, direct, find, body, prepare

PANELS={
 "avic-de-caelo":("alcorpus-avic-caelo",
    ["powers of simple and compound bodies","three kinds of natural motion",
     "ascending and descending motion","circular motion and rupture",
     "visible celestial bodies","opinions on celestial motion",
     "circular motion and changing position","earth at rest",
     "heavy and light","plurality of worlds"],
    "Arabic chapters 1–10; Latin ten unnumbered divisions. "
    "Opening propositions checked in both witnesses, not inferred from equal counts."),
 "albucasis-chirurgia-i":("alcorpus-albucasis-chirurgia",
    ["head cautery I","head cautery II","recent hemicrania","chronic hemicrania",
     "ear pain","facial affliction","chronic apoplexy","forgetfulness",
     "paralysis","epilepsy","melancholia","eye affliction"],
    "Arabic part I subdivisions 1–12; Latin chapters II–XIII. "
    "Matching printed topical headings independently checked. "
    "Exclude the Latin introductory chapter and Arabic general part introduction."),
 "ibn-tumart-union":("alcorpus-ibntum-unione",
    ["creed","first guide on divine unity","second guide on divine unity",
     "first praise","second praise"],
    "Five directly corresponding units; Latin main tractate, Murshida I/II "
    "and two laudes matched by opening and ending topics. Exclude three "
    "Latin closing/translator/scribe colophon paragraphs; no omission claim."),
}

def extract(root,lang,name):
    if name=="avic-de-caelo":
        if lang=="ar":
            nodes=find(root,"chapter")
            if [x.get("n") for x in nodes]!=[str(i) for i in range(1,11)]:
                raise ValueError("Unexpected Arabic chapter numbering")
        else:
            nodes=[d for d in root.iter(NS+"div") if d.findall(NS+"p")]
        if len(nodes)!=10:raise ValueError("Unexpected De caelo census")
        return [body(d) for d in nodes]
    if name=="albucasis-chirurgia-i":
        if lang=="ar":
            nodes=direct(one(find(root,"chapter","1")),"subchapter")[:12]
            if [x.get("n") for x in nodes]!=[str(i) for i in range(1,13)]:
                raise ValueError("Unexpected Arabic cautery census")
        else:
            parts=find(root,"part")
            if len(parts)!=3:raise ValueError("Unexpected Latin parts")
            nodes=parts[0].findall(NS+"div")[1:13]
        if len(nodes)!=12:raise ValueError("Unexpected topic census")
        return [body(d) for d in nodes]
    if name=="ibn-tumart-union":
        nodes=[d for d in root.iter(NS+"div") if d.findall(NS+"p")]
        if len(nodes)!=5:raise ValueError("Unexpected creed divisions")
        out=[]
        for i,node in enumerate(nodes):
            ps=node.findall(NS+"p")
            if i==4 and lang=="la":
                if len(ps)!=4:raise ValueError("Unexpected Latin colophon census")
                ps=ps[:1]
            out.append(" ".join(reading(p) for p in ps))
        return out
    raise ValueError("Unknown panel")

def main():
    p=argparse.ArgumentParser(description=__doc__);p.add_argument("sources",type=Path);p.add_argument("output",type=Path)
    args=p.parse_args()
    m,u,a=prepare(args.sources,panels=PANELS,extract=extract)
    args.output.mkdir(parents=True,exist_ok=True)
    (args.output/"encoding.json").write_bytes(m);(args.output/"units.json").write_bytes(u)
    print(json.dumps(a,indent=2))

if __name__=="__main__":main()
