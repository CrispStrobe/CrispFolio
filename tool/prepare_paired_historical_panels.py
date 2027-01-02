"""Fresh work-level Arabic–Latin structural holdout; local edition text only.

Fixed source correspondences checked against printed headings, numbering and
opening topics before any encoder scores. Reference metadata is not encoded.
Edition-level structural proxies, not independent word/span annotations.
"""
import argparse
from pathlib import Path
import re
import xml.etree.ElementTree as ET
import json

from benchmark_tatoeba_retrieval import digest, json_bytes
from prepare_alcorpus_paragraph_splits import NS, REVISION, reading
from prepare_boundary_bridge_panels import normalize_arabic

ROOT = Path(__file__).parent.parent / "docs" / "benchmarks"
AUDIT = ROOT / "paired-historical-source-audit.json"
WIDTH = 32
SAMPLES = 4
PANELS = {
    "albumasar-conjunctions-ii": (
        "alcorpus-albu-coni",
        ["kingdom succession", "direction of transferred rule", "duration and strength of rule",
         "rulers' nativities", "length of rule", "causes of setbacks",
         "time of setbacks and succession", "conjunctions and earthly events"],
        "Tractatus II, eight numbered differentiae. Matching printed topics; "
        "exclude the initial heading paragraph on each side."),
    "avic-qualities-i": (
        "alcorpus-avic-qual",
        ["order of elements", "conditions of the sea", "alternation of heat and cold",
         "size and strength of bodies", "actions/passions of four qualities",
         "ripening, putrefaction and combustion", "cooking, evaporation and melting",
         "liquefaction and solidification", "moist and dry"],
        "Part I: Arabic nine printed sections and Latin nine chapters; "
        "the Latin sixth is misnumbered 4, matched by ripening/putrefaction heading."),
    "gazali-metaphysics-divisions": (
        "alcorpus-gazali-maqasid",
        ["substance and accident", "universal and particular", "one and many",
         "prior and posterior", "cause and caused", "finite and infinite",
         "potential and actual", "necessary and possible"],
        "Arabic part 2 article 1; Latin pars 1 tractatus 1, eight numbered "
        "divisions. Opening topics checked independently; logic section omitted "
        "from this Latin witness, not treated as false links."),
    "aristotle-parts-xiii": (
        "alcorpus-aris-anim2",
        ["teeth", "horns", "head and neck", "internal organs", "blood vessels",
         "lung", "paired internal organs", "bladder"],
        "Book XIII, numbered sections 1–8, verified opening topics. Group "
        "all following unnumbered paragraphs until the next numbered section. "
        "Different paragraph segmentation is not separate gold."),
}


def one(nodes):
    nodes = list(nodes)
    if len(nodes) != 1:
        raise ValueError(f"Expected exactly one structural selector, got {len(nodes)}")
    return nodes[0]


def direct(node, kind, number=None):
    return [d for d in node.findall(NS+"div")
            if d.get("type") == kind and (number is None or d.get("n") == number)]


def find(root, kind, number=None):
    return [d for d in root.iter(NS+"div")
            if d.get("type") == kind and (number is None or d.get("n") == number)]


def body(node, *, skip_title=False):
    paragraphs = list(node.iter(NS+"p"))
    if skip_title:
        paragraphs = paragraphs[1:]
    return " ".join(reading(p) for p in paragraphs)


def groups(root, lang, name):
    """Fixed edition-specific selectors. Never inferred using embedding scores."""
    if name == "albumasar-conjunctions-ii":
        nodes = direct(one(find(root, "tractatus", "II")), "differentia")
        if [d.get("n") for d in nodes] != [str(i) for i in range(1,9)]:
            raise ValueError("Unexpected conjunctions structural IDs")
        return [body(d, skip_title=True) for d in nodes]
    if name == "avic-qualities-i":
        if lang == "ar":
            # The first chapter is the general preface; second is Part I.
            chapters = find(root, "chapter")
            if len(chapters) != 3:
                raise ValueError("Unexpected Arabic part census")
            nodes = direct(chapters[1], "section")
        else:
            nodes = direct(one(find(root, "part", "1")), "chapter")
            if [d.get("n") for d in nodes] != ["1","2","3","4","5","4","7","8","9"]:
                raise ValueError("Unexpected Latin printed-number anomaly")
        if len(nodes) != 9:
            raise ValueError("Unexpected qualities chapter census")
        return [body(d) for d in nodes]
    if name == "gazali-metaphysics-divisions":
        p = one(find(root, "part" if lang=="ar" else "pars", "2" if lang=="ar" else "1"))
        a = one(direct(p, "article" if lang=="ar" else "tractatus", "1"))
        nodes = direct(a, "division" if lang=="ar" else "divisio")
        if [d.get("n") for d in nodes] != [str(i) for i in range(1,9)]:
            raise ValueError("Unexpected division numbering")
        return [body(d) for d in nodes]
    if name == "aristotle-parts-xiii":
        books = find(root, "book" if lang=="ar" else "liber")
        if len(books) != 4:
            raise ValueError("Unexpected Parts of Animals census")
        # Printed XI–XIV, independently checked in both headings.
        numbered = {}
        ref = None
        for p in books[2].findall(NS+"p"):
            if p.get("n"):
                ref = p.get("n")
                if ref in numbered:
                    raise ValueError("Duplicate section")
                numbered[ref] = []
            if ref is None:
                raise ValueError("Unassigned paragraph")
            numbered[ref].append(reading(p))
        if list(numbered) != [str(i) for i in range(1,16)]:
            raise ValueError("Unexpected Book XIII section census")
        return [" ".join(numbered[str(i)]) for i in range(1,9)]
    raise ValueError("Unknown panel")


def windows(text, lang):
    if lang == "la":
        text = re.sub(r"(?<=\w)-\s*\n\s*(?=\w)", "", text)
    tokens = text.split()
    if not tokens:
        raise ValueError("Empty historical unit")
    # Use up to four nonoverlapping distributed 32-word windows; for shorter
    # units retain every word. Long-unit evidence is sampled, not full text.
    if len(tokens) <= WIDTH*SAMPLES:
        return [" ".join(tokens[i:i+WIDTH]) for i in range(0,len(tokens),WIDTH)]
    start = [(len(tokens)-WIDTH)*i//(SAMPLES-1) for i in range(SAMPLES)]
    if any(b-a<WIDTH for a,b in zip(start,start[1:])):
        raise AssertionError("Overlapping samples")
    return [" ".join(tokens[i:i+WIDTH]) for i in start]


def prepare(sources, *, panels=PANELS, extract=groups):
    registry = json.loads(Path(__file__).with_name("alcorpus_works.json").read_text())
    if registry["revision"] != REVISION:
        raise ValueError("Unverified registry revision")
    entries = {row["id"]:row for row in registry["works"]}
    data, audit, strings = {}, {}, {}
    for name,(work,topics,note) in panels.items():
        data[name] = {}; witnesses = {}
        for lang in ("ar","la"):
            row=entries[work+"."+lang]; raw=(sources/f"{work}.{lang}.xml").read_bytes()
            if digest(raw)!=row["sha256"] or row["licence"]!="CC-BY-SA-4.0":
                raise ValueError("Unverified edition")
            source=ET.fromstring(raw)
            if not any(n.get("target")=="https://creativecommons.org/licenses/by-sa/4.0/"
                       for n in source.iter(NS+"licence")):
                raise ValueError("Missing edition licence")
            units=extract(source,lang,name)
            if len(units)!=len(topics):
                raise ValueError("Unexpected reference census")
            records=[]
            for i,text in enumerate(units):
                raw_windows=windows(text,lang)
                norm_windows=[normalize_arabic(w) if lang=="ar" else w for w in raw_windows]
                if any(not w.strip() or len(w.split())!=len(r.split())
                       for r,w in zip(raw_windows,norm_windows)):
                    raise ValueError("Normalization changed sampled token boundaries")
                for w in raw_windows+norm_windows:
                    strings.setdefault(w,None)
                records.append(dict(ref=str(i+1),raw=raw_windows,norm=norm_windows))
            data[name][lang]=records
            witnesses[lang]={k:row[k] for k in ("sha256","credit","path","licence")}
        audit[name]=dict(work=work,referenceType="Source-verified structural proxy, not reviewed span gold",
                         mapping=note,topics=topics,witnesses=witnesses,
                         referenceEdges=[[str(i+1),str(i+1)] for i in range(len(topics))],
                         windowCounts={l:[len(x["raw"]) for x in data[name][l]] for l in ("ar","la")})
    manifest=json_bytes({"pairs":{"windows":{"rows":[{"source":w,"target":w} for w in strings]}}})
    units=json_bytes(data)
    return manifest,units,dict(source="Arabic and Latin Corpus v0.4.0",
        doi="10.5281/zenodo.21065898",mirrorRevision=REVISION,licence="CC-BY-SA-4.0",
        width=WIDTH,maxSamplesPerUnit=SAMPLES,manifestSha256=digest(manifest),
        unitsSha256=digest(units),uniqueWindows=len(strings),panels=audit)


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("sources",type=Path);p.add_argument("output",type=Path)
    args=p.parse_args()
    manifest,units,audit=prepare(args.sources)
    args.output.mkdir(parents=True,exist_ok=True)
    (args.output/"encoding.json").write_bytes(manifest)
    (args.output/"units.json").write_bytes(units)
    print(json.dumps(audit,indent=2))


if __name__=="__main__":
    main()
