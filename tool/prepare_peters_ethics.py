#!/usr/bin/env python3
"""Convert the verified OLL Peters 1893 reading XHTML into edition-local TEI.

Only historical reading content; no images or publisher material. Original
book/chapter/paragraph milestones are Peters references, never Bekker lines.
"""
import argparse
import hashlib
import json
import re
import xml.etree.ElementTree as ET
import zipfile
from pathlib import Path

EPUB_SHA = "207580a4643b45c0d6f140cffea6b041510907bd5d130a1af24d8161811e7f96"
MEMBER_SHA = "8d3b2bb866d5f5dad3c88779419298ccb2c6e50849949460222c728eb58585c2"
SOURCE = "https://dev.oll.libertyfund.org/titles/peters-the-nicomachean-ethics/read"
BOOKS = dict(zip("I II III IV V VI VII VIII IX X".split(), range(1, 11)))
def local(e):
    return e.tag.rsplit("}", 1)[-1]

def add_text(e, s):
    if s:
        if len(e):
            e[-1].tail = (e[-1].tail or "") + s
        else:
            e.text = (e.text or "") + s

def norm(s):
    return " ".join(s.split())

def sha(data):
    return hashlib.sha256(data).hexdigest()

def convert(epub):
    assert sha(epub.read_bytes()) == EPUB_SHA, "Unexpected source EPUB"
    with zipfile.ZipFile(epub) as z:
        data = z.read("Aristotle_0328.html")
    assert sha(data) == MEMBER_SHA, "Unexpected reading XHTML"
    root = ET.fromstring(data)
    doc = next(e for e in root.iter() if e.get("class") == "document")
    by_id = {e.get("id"): e for e in doc.iter() if e.get("id")}
    out = ET.Element("TEI", {"xmlns": "http://www.tei-c.org/ns/1.0"})
    header = ET.SubElement(out, "teiHeader")
    fd = ET.SubElement(header, "fileDesc")
    ts = ET.SubElement(fd, "titleStmt")
    ET.SubElement(ts, "title").text = "The Nicomachean Ethics of Aristotle"
    ET.SubElement(ts, "author").text = "Aristotle"
    ET.SubElement(ts, "respStmt").text = "Translation by F. H. Peters, fifth edition (1893)."
    ps = ET.SubElement(fd, "publicationStmt")
    ET.SubElement(ps, "availability").text = "Public domain; historical reading text from Online Library of Liberty"
    ET.SubElement(ET.SubElement(fd, "sourceDesc"), "p").text = SOURCE
    body = ET.SubElement(ET.SubElement(out, "text"), "body")
    refs, chapters = [], []
    counts = dict(books=0, chapters=0, milestones=0, footnotes=0, marginalia=0, pages=0, omitted_figures=0)
    def visit(src, dst, in_note=False):
        tag, cls = local(src), src.get("class", "")
        if cls == "type-marginalia":  # contents reattached at the original call-out
            return
        if cls == "figure":
            counts["omitted_figures"] += 1
            ET.SubElement(dst, "gap", {"reason": "figure omitted", "unit": "figure"})
            return
        if cls == "milestone":
            m = re.fullmatch(r"Peters1893: ([IVX]+)\.\s*(\d+),\s*(\d+)", norm("".join(src.itertext())))
            assert m is not None, ET.tostring(src)
            ref = f"{BOOKS[m[1]]}.{m[2]}.{m[3]}"
            assert ref not in refs, ref
            refs.append(ref)
            counts["milestones"] += 1
            ET.SubElement(dst, "milestone", {"unit": "peters", "n": ref})
            return
        if cls == "pb":
            m = re.search(r"\[([^\]]+)\]", "".join(src.itertext()))
            assert m, ET.tostring(src)
            ET.SubElement(dst, "pb", {"n": m[1]})
            counts["pages"] += 1
            return
        if cls.startswith("footnote-link "):
            typ = "marginalia" if cls.endswith("marginalia") else "footnote"
            counts[typ + "s" if typ == "footnote" else typ] += 1
            target = src.get("href").removeprefix("#")
            note = ET.SubElement(dst, "note", {"type": typ, "n": norm("".join(src.itertext())), "source": "#" + target})
            original = by_id[target]
            add_text(note, original.text)
            for child in original:
                if local(child) != "a":
                    visit(child, note, True)
                add_text(note, child.tail)
            return
        if cls == "type-chapter":
            counts["chapters"] += 1
            chapters.append(src.get("id"))
            first = next(e for e in src.iter() if e.get("class") == "milestone")
            chapter = re.fullmatch(r"Peters1893: ([IVX]+)\.\s*(\d+),\s*(\d+)", norm("".join(first.itertext())))
            assert chapter
            dst = ET.SubElement(dst, "div", {"type": "chapter", "n": chapter[2], "source": "#" + src.get("id")})
        elif cls == "type-part":
            dst = ET.SubElement(dst, "div", {"type": "section", "source": "#" + src.get("id")})
        elif tag in ("p", "h2", "li", "ul") or cls in ("cit", "ital", "csc", "sc"):
            newtag = {"p": "p", "h2": "head", "li": "l", "ul": "lg"}.get(tag, "hi" if cls in ("ital", "csc", "sc") else "quote")
            dst = ET.SubElement(dst, newtag)
            if newtag == "hi":
                dst.set("rend", cls)
        add_text(dst, src.text)
        for child in src:
            visit(child, dst, in_note)
            add_text(dst, child.tail)
    active = False
    for child in doc:
        if child.get("class") == "type-part":
            active = True
            counts["books"] += 1
            visit(child, body)
        elif active and child.get("class") == "pb" and counts["books"] < 10:
            visit(child, body)
        elif child.get("class") == "meta back":
            break
    assert (counts["books"], counts["chapters"], counts["milestones"], counts["footnotes"], counts["marginalia"]) == (10, 116, 1205, 261, 4), counts
    # Compare visible prose independently from the recursive conversion. Tail
    # text belongs to the surrounding block, even after an excluded element.
    def prose(e, skip):
        if skip(e):
            return ""
        return (e.text or "") + "".join(prose(c, skip) + (c.tail or "") for c in e)
    source_text = "".join(prose(c, lambda e: local(e) == "h2" or e.get("class", "") in ("milestone","pb","type-marginalia","figure") or e.get("class","").startswith("footnote-link ")) for c in doc if c.get("class") == "type-part")
    result_text = prose(body, lambda e: local(e) in ("head", "note", "milestone", "pb", "gap"))
    assert norm(source_text) == norm(result_text), "Reading text changed during conversion"
    # The first page may be in the omitted front matter boundary; do not infer it.
    return ET.tostring(out, encoding="utf-8", xml_declaration=True), counts

if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("epub", type=Path)
    p.add_argument("output", type=Path)
    args = p.parse_args()
    payload, counts = convert(args.epub)
    args.output.write_bytes(payload)
    print(json.dumps({**counts, "bytes": len(payload), "sha256": sha(payload)}, indent=2))
