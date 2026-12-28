#!/usr/bin/env python3
"""Loss-accounted reader conversion of Dan Be'eri's explicitly SA-3.0 DOCX.

Numbering belongs to the source edition, not to the Romm Mishnah. Preserve
source order, repeat labels with occurrence suffixes, preserve editor notes,
and keep the exact original editable document as a separately credited asset.
"""
from collections import Counter
import hashlib
import html
import io
import json
from pathlib import Path
import re
import unicodedata
import zipfile
import xml.etree.ElementTree as ET

W = "{http://schemas.openxmlformats.org/wordprocessingml/2006/main}"
HEADER = re.compile(r"^מסכת\s+(.+?)\s+פרק\s+([א-ת]+)\s+משנה\s+([א-ת]+)(.*)$")
CHAPTER = re.compile(r"^(?:מסכת\s+.+?\s+)?פרק\s+[א-ת]+$")
LETTERS = dict(zip("אבגדהוזחטיכלמנסעפצקרשת", [1,2,3,4,5,6,7,8,9,10,20,30,40,50,60,70,80,90,100,200,300,400]))
LETTERS.update(zip("ךםןףץ", [20,40,50,80,90]))
SPELLINGS = {"דמאי":"דמי", "מדות":"מידות", "מקואות":"מקוות", "עוקצים":"עקצים"}
ITEM = "MishnaCorrectedKaufman00WHOLE"
DOCX = "MishnaCorrectedKaufman00Whole.docx"
SOURCE = f"https://archive.org/download/{ITEM}/{DOCX}"
SOURCE_PAGE = f"https://archive.org/details/{ITEM}"
LICENCE = "CC-BY-SA-3.0"
LICENSE_URL = "https://creativecommons.org/licenses/by-sa/3.0/"
SOURCE_SHA = "5d0c23722ce7f32155772c4284615ddd6761587d743102103ca584846ae03a33"
SOURCE_SHA1 = "f21badd0df582210f35e45a0a0a397a35aca49d0"
SOURCE_BYTES = 1651097
ATTACHMENT = f"audit/judaica_witnesses/{ITEM}/{DOCX}"
CREDIT = ("Rabbi Dan Be'eri, Mishna Corrected Kaufman 00 WHOLE (2017), "
          f"{SOURCE_PAGE}, {LICENCE}, {LICENSE_URL}. Source order and headings retained; "
          "DOCX paragraphs grouped into reader units, plain text, typography omitted. "
          "Underlying Kaufmann manuscript; editor's corrections and explanations retained as text.")

def digest(data):
    return hashlib.sha256(data).hexdigest()

def dump(data):
    # Deterministic independent source derivative. Do not sort the text map:
    # insertion order is source order, which can differ from canonical order.
    return (json.dumps(data, ensure_ascii=False, indent=2)+"\n").encode()

def name(s):
    return "".join(c for c in unicodedata.normalize("NFD", s) if not unicodedata.combining(c)).strip()

def label(s):
    return " ".join(s.split())

def number(s):
    if not s or any(c not in LETTERS for c in s):
        raise ValueError(f"unrecognised Hebrew reference number {s!r}")
    return sum(LETTERS[c] for c in s)

def docx_paragraphs(raw):
    if len(raw) != SOURCE_BYTES or digest(raw) != SOURCE_SHA or hashlib.sha1(raw).hexdigest() != SOURCE_SHA1:
        raise ValueError("Kaufmann source bytes differ from reviewed edition")
    with zipfile.ZipFile(io.BytesIO(raw)) as z:
        f=z.getinfo("word/document.xml")
        if f.file_size > 100_000_000:
            raise ValueError("unexpected oversized document.xml")
        body=ET.fromstring(z.read(f)).find(W+"body")
        if body is None or any(e.tag not in (W+"p",W+"sectPr") for e in body):
            raise ValueError("document has unknown body blocks")
        for t in ("footnoteReference","endnoteReference","drawing","del","ins","instrText"):
            if next(body.iter(W+t),None) is not None:
                raise ValueError("unhandled content type: "+t)
        out=[]
        for p in body:
            if p.tag!=W+"p":
                continue
            s=[]
            for e in p.iter():
                if e.tag==W+"t":
                    s.append(e.text or "")
                elif e.tag==W+"tab":
                    s.append("\t")
                elif e.tag in (W+"br",W+"cr") and e.get(W+"type") not in ("page","column"):
                    s.append("\n")
            out.append("".join(s))
        return out

def tractate_map(asut):
    mapping={}
    for r in asut:
        if not r.get("base_reader_id","").startswith("sefaria.mishnah."):
            continue
        heb=name(r["heTitle"].removeprefix("משנה "))
        heb=SPELLINGS.get(heb,heb)
        if heb in mapping:
            raise ValueError("duplicate authority key")
        mapping[heb]=r
    if len(mapping)!=63:
        raise ValueError("expected 63 reviewed Mishnah tractates")
    return mapping

def partition(paragraphs,mapping):
    # All source paragraphs, including the edition preface and terminal
    # colophon, are assigned once; source line breaks are kept in the derivative.
    labels=[label(s) for s in paragraphs]
    heads=[(i,HEADER.fullmatch(s)) for i,s in enumerate(labels) if HEADER.fullmatch(s)]
    boundaries=[(i,name(s.removeprefix("מסכת "))) for i,s in enumerate(labels)
                if s.startswith("מסכת ") and name(s.removeprefix("מסכת ")) in mapping]
    if len(boundaries)!=len(mapping) or set(t for _,t in boundaries)!=set(mapping):
        raise ValueError("missing or duplicate tractate headings")
    units={}
    assigned=[]
    for k,(begin,tract) in enumerate(boundaries):
        end=boundaries[k+1][0] if k+1<len(boundaries) else len(paragraphs)
        hd=[(i,m) for i,m in heads if begin<=i<end]
        if not hd or any(name(m.group(1))!=tract for _,m in hd):
            raise ValueError("source heading not in tractate: "+tract)
        # Keep chapter headings with the following unit, not the preceding one.
        starts=[begin if k else 0]
        for j,(i,m) in enumerate(hd[1:],1):
            start=i
            lo=hd[j-1][0]+1
            q=i-1
            while q>=lo and (not labels[q] or CHAPTER.fullmatch(labels[q])):
                if CHAPTER.fullmatch(labels[q]):
                    start=q
                q-=1
            starts.append(start)
        entries=[]
        seen=Counter()
        bases=[f"{number(m.group(2))}.{number(m.group(3))}" for _,m in hd]
        frequencies=Counter(bases)
        for j,((h,m),base) in enumerate(zip(hd,bases)):
            start=starts[j]
            stop=starts[j+1] if j+1<len(starts) else end
            if not start<=h<stop:
                raise ValueError("invalid source heading range")
            seen[base]+=1
            ref=base if seen[base]==1 else f"{base}~{seen[base]}"
            content=[s for s in paragraphs[start:stop] if s.strip()]
            if not content:
                raise ValueError("empty source unit")
            # Escape literal editor angle brackets before storing line breaks as
            # recognised markup. No inferred text, corrections, or renumbering.
            text="<br>".join(html.escape(s,quote=False).replace("\n","<br>") for s in content)
            entries.append(dict(ref=ref,source_ref=base,heading=labels[h],occurrence=seen[base],
                                repeated=frequencies[base]>1,qualifier=m.group(4).strip(),
                                first_paragraph=start,last_paragraph_exclusive=stop,
                                heading_paragraph=h,nonempty_paragraphs=len(content),
                                paragraph_sha256=digest(dump(content)),text=text))
            assigned.extend(range(start,stop))
        units[tract]=entries
    if assigned!=list(range(len(paragraphs))) or sum(len(a) for a in units.values())!=len(heads):
        raise ValueError("paragraph assignment lost, duplicated, or reordered content")
    return units

def pointing(payload):
    words=marked=0
    for s in payload["text"].values():
        s=html.unescape(re.sub("<br>"," ",s))
        for w in re.findall(r"[\u05d0-\u05ea\u0591-\u05c7]+",s):
            if not re.search(r"[\u05d0-\u05ea]",w): continue
            words+=1; marked+=bool(re.search(r"[\u05b0-\u05bd\u05bf\u05c1\u05c2\u05c7]",w))
    return dict(hebrew_script_words=words,marked_words=marked)

def build(raw,base_rows,out):
    paras=docx_paragraphs(raw)
    mapping=tractate_map(base_rows)
    units=partition(paras,mapping)
    out=Path(out)
    attachment=out/ATTACHMENT
    attachment.parent.mkdir(parents=True,exist_ok=True)
    attachment.write_bytes(raw)
    results=[]
    audit=[]
    for heb,entries in units.items():
        parent=mapping[heb]
        work=parent["work"]
        source="archive-kaufmann-2017"
        path=f"authors/mishnah/works/{work}/{source}/he-json.json"
        payload=dict(title=parent["title"],heTitle=parent["heTitle"],
                     language="he",versionTitle="Dan Be'eri, Kaufmann manuscript (2017)",
                     licence=LICENCE,versionSource=SOURCE_PAGE,
                     sectionNames=["Source reference"],
                     text={e["ref"]:e["text"] for e in entries},
                     source_map=[{k:v for k,v in e.items() if k!="text"} for e in entries],
                     source_document={"attachment":ATTACHMENT,"sha256":SOURCE_SHA,"license":LICENCE},
                     numbering="source headings; repeated references suffixed ~2, ~3; no canonical alignment claimed")
        data=dump(payload)
        dest=out/path;dest.parent.mkdir(parents=True,exist_ok=True);dest.write_bytes(data)
        scope=("Edited and vocalized Kaufmann witness, source-native numbering; "
               "repeated labels retained with occurrence suffixes; source typography omitted; no independent proofreading or canonical alignment")
        row=dict(id=f"kaufmann-2017-{work}",kind="kaufmann-docx",title=parent["title"],heTitle=parent["heTitle"],
                 author="mishnah",author_name="Mishnah",work=work,source_id=source,variant="he-json",language="he",
                 licence=LICENCE,tier="B",path=path,sha256=digest(data),bytes=len(data),credit=CREDIT,
                 source_url=SOURCE_PAGE,version=payload["versionTitle"],categories=["Mishnah","Kaufmann manuscript"],
                 pointing=pointing(payload),nonempty_segments=len(entries),empty_segments=0,scope=scope,
                 source_document=ATTACHMENT,source_sha256=SOURCE_SHA,source_licence_url=LICENSE_URL,
                 source_reference_notes={"repeated_occurrences":sum(e["occurrence"]>1 for e in entries),
                                         "qualified_headings":sum(bool(e["qualifier"]) for e in entries)})
        results.append(row)
        audit.append(dict(id=row["id"],tractate=heb,unit_count=len(entries),unique_source_refs=len({e["source_ref"] for e in entries}),
                          repeated_occurrences=row["source_reference_notes"]["repeated_occurrences"],
                          qualified_headings=row["source_reference_notes"]["qualified_headings"],
                          nonempty_paragraphs=sum(e["nonempty_paragraphs"] for e in entries)))
    assert sum(x["nonempty_paragraphs"] for x in audit)==sum(bool(p.strip()) for p in paras)
    return results,dict(source_sha256=SOURCE_SHA,source_sha1=SOURCE_SHA1,source_bytes=SOURCE_BYTES,
                        source_licence=LICENCE,paragraph_count=len(paras),
                        nonempty_paragraphs=sum(bool(p.strip()) for p in paras),tractates=audit,
                        source_unit_count=sum(x["unit_count"] for x in audit),
                        repeated_occurrences=sum(x["repeated_occurrences"] for x in audit),
                        qualified_headings=sum(x["qualified_headings"] for x in audit),
                        scope="Source-reference audit; no inferred canonical or semantic alignment.")

if __name__=="__main__":
    import argparse
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("docx",type=Path);parser.add_argument("base",type=Path);parser.add_argument("output",type=Path)
    parser.add_argument("registry",type=Path);parser.add_argument("audit",type=Path)
    a=parser.parse_args()
    rows,audit=build(a.docx.read_bytes(),json.loads(a.base.read_text())["works"],a.output)
    a.registry.write_bytes(dump({"works":rows}));a.audit.write_bytes(dump(audit))
    print("verified source",len(rows),"tractates",audit["source_unit_count"],"units; repeated",audit["repeated_occurrences"],
          "qualified",audit["qualified_headings"],"nonempty paragraphs",audit["nonempty_paragraphs"])
