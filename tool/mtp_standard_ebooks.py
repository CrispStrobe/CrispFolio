#!/usr/bin/env python3
"""Stage pinned Macaulay Herodotus sources and a canonical, note-bearing TEI view."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import urllib.request
import zipfile
import xml.etree.ElementTree as ET

REGISTRY = Path(__file__).with_name("mtp_macaulay.json")
H = lambda tag: "{http://www.w3.org/1999/xhtml}"+tag
T = lambda tag: "{http://www.tei-c.org/ns/1.0}"+tag
EP = "{http://www.idpf.org/2007/ops}type"
XML_ID = "{http://www.w3.org/XML/1998/namespace}id"
XML_LANG = "{http://www.w3.org/XML/1998/namespace}lang"
ET.register_namespace("", "http://www.tei-c.org/ns/1.0")


def sha(raw):
    return hashlib.sha256(raw).hexdigest()


def validate(item, raw):
    blob = hashlib.sha1(f"blob {len(raw)}\0".encode()+raw).hexdigest()
    if (len(raw),sha(raw),blob) != (item["bytes"],item["sha256"],item["git_blob"]):
        raise ValueError("Source pin mismatch: "+item["path"])
    if b"<!DOCTYPE" in raw or b"<!ENTITY" in raw:
        raise ValueError("Unexpected XML declarations")
    return raw


def append(el, text):
    if not text:
        return
    if len(el):
        el[-1].tail = (el[-1].tail or "") + text
    else:
        el.text = (el.text or "") + text


def without_backlink(el):
    out = [el.text or ""]
    for ch in el:
        if ch.get(EP) != "backlink":
            out.append(without_backlink(ch))
        out.append(ch.tail or "")
    return "".join(out)


def inline_nodes(el):
    """Emit source text, hard line breaks, exact chapter IDs and note IDs."""
    if el.text:
        yield ("text",el.text)
    for ch in el:
        ident = ch.get("id","")
        if ch.tag == H("span") and re.fullmatch(r"chapter-\d+-\d+",ident):
            # Keep source numbering as metadata; not part of the prose.
            book, number = ident.split("-")[1:]
            if (ch.text or "").strip() != number+"." or len(ch):
                raise ValueError("Malformed chapter number "+ident)
            yield ("anchor",book+"."+number)
        elif ch.tag == H("a") and ch.get(EP) == "noteref":
            href = ch.get("href","")
            m = re.fullmatch(r"endnotes\.xhtml#(note-\d+)", href)
            if not m:
                raise ValueError("Unsupported note reference")
            yield ("note",m[1])
        elif ch.tag == H("br"):
            yield ("break","")
        else:
            yield from inline_nodes(ch)
        if ch.tail:
            yield ("text",ch.tail)


def body_paragraphs(section):
    for el in section:
        if el.tag in (H("hgroup"),H("h2"),H("hr")):
            continue
        if el.tag == H("p"):
            yield el
        elif el.tag == H("blockquote"):
            yield from body_paragraphs(el)
        else:
            raise ValueError("Unsupported body structure "+el.tag)


def tei(reg, files):
    header = ET.Element(T("TEI"))
    fd = ET.SubElement(ET.SubElement(header,T("teiHeader")),T("fileDesc"))
    ts = ET.SubElement(fd,T("titleStmt"))
    ET.SubElement(ts,T("title")).text = "Histories"
    ET.SubElement(ts,T("author")).text = "Herodotus"
    resp = ET.SubElement(ts,T("respStmt"))
    ET.SubElement(resp,T("resp")).text = "English translation"
    ET.SubElement(resp,T("name")).text = reg["translator"]
    pub = ET.SubElement(fd,T("publicationStmt"))
    avail = ET.SubElement(pub,T("availability"))
    ET.SubElement(avail,T("licence"),{"target":"https://creativecommons.org/publicdomain/zero/1.0/"}).text = reg["rights"]
    ET.SubElement(ET.SubElement(fd,T("sourceDesc")),T("p")).text = reg["edition"]+"; "+reg["source_url"]+"; pinned Git commit "+reg["revision"]
    body = ET.SubElement(ET.SubElement(header,T("text"),{XML_LANG:"en"}),T("body"))

    notes = {}
    for li in ET.fromstring(files["endnotes.xhtml"]).iter(H("li")):
        ident = li.get("id","")
        if not re.fullmatch(r"note-\d+",ident) or ident in notes:
            raise ValueError("Invalid or duplicate endnote ID")
        notes[ident] = [without_backlink(p).strip() for p in li.iter(H("p"))]
    used_notes = set()
    seen_refs = []
    prose = []

    for book in range(10):
        filename = "preface.xhtml" if not book else f"book-{book}.xhtml"
        source = ET.fromstring(files[filename])
        section = source.find(H("body")+"/"+H("section"))
        if section is None:
            raise ValueError("Missing book section")
        dest = ET.SubElement(body,T("div"),{"type":"preface"} if not book else {"type":"book","n":str(book)})
        if book:
            title = " ".join((source.find(H("head")+"/"+H("title")).text or "").split())
        else:
            title = "Preface"
        ET.SubElement(dest,T("head")).text = title
        current = dest
        book_refs = []
        for source_p in body_paragraphs(section):
            paragraph = None
            def ensure():
                nonlocal paragraph
                if paragraph is None:
                    paragraph = ET.SubElement(current,T("p"))
                return paragraph
            for kind,value in inline_nodes(source_p):
                if kind=="anchor":
                    b,n = map(int,value.split("."))
                    if b!=book or (book_refs and n<=book_refs[-1]):
                        raise ValueError("Unexpected chapter order "+value)
                    book_refs.append(n)
                    current = ET.SubElement(dest,T("div"),{"type":"section","n":str(n),XML_ID:"ref-"+value})
                    paragraph = None
                elif kind=="note":
                    if value not in notes or value in used_notes:
                        raise ValueError("Missing or repeated note "+value)
                    used_notes.add(value)
                    note=ET.SubElement(ensure(),T("note"),{"n":value.removeprefix("note-")})
                    for txt in notes[value]:
                        ET.SubElement(note,T("p")).text = txt
                elif kind=="break":
                    ET.SubElement(ensure(),T("lb"))
                    prose.append(" ")
                else:
                    if value.strip() or paragraph is not None:
                        append(ensure(),value)
                    prose.append(value)
            prose.append(" ")
        if book:
            seen_refs.extend(f"{book}.{n}" for n in book_refs)
            if len(book_refs)!=reg["expected_refs"][book-1]:
                raise ValueError("Book reference extent changed")
            missing=[f"{book}.{n}" for n in range(1,max(book_refs)+1) if n not in book_refs]
            if missing != [x for x in reg["missing_refs"] if x.startswith(f"{book}.")]:
                raise ValueError("Unreviewed source reference gap")
    if len(used_notes)!=reg["expected_notes"] or used_notes != set(notes):
        raise ValueError("Endnote coverage mismatch")
    # Verify the derived reading text against source event stream; notes are separate.
    def reading(el):
        if el.tag in (T("note"),T("head")):
            return ""
        if el.tag == T("lb"):
            return " "
        parts=[el.text or ""]
        for ch in el:
            parts.extend((reading(ch),ch.tail or ""))
            if ch.tag==T("p"):
                parts.append(" ")
        return "".join(parts)
    norm=lambda s: " ".join(s.split())
    if norm("".join(prose))!=norm(reading(body)):
        raise ValueError("Reader prose differs from source stream")
    return ET.tostring(header,encoding="utf-8",xml_declaration=True),dict(
        canonical_sections=len(seen_refs), notes=len(used_notes), missing_refs=reg["missing_refs"])


def prepare(reg, output, cache=None):
    if reg["tier"]!="A" or reg["licence"]!="CC0-1.0" or not re.fullmatch(r"[a-f0-9]{40}",reg["revision"]):
        raise ValueError("Unreviewed source")
    if reg["repository"]!="standardebooks/herodotus_histories_g-c-macaulay":
        raise ValueError("Unexpected repository")
    files={}
    for item in reg["files"]:
        path=item["path"]
        if not re.fullmatch(r"(LICENSE\.md|src/epub/content\.opf|src/epub/text/[a-z0-9-]+\.xhtml)",path):
            raise ValueError("Unexpected source path")
        name=Path(path).name
        if cache:
            raw=(cache/name).read_bytes()
        else:
            url=f"https://raw.githubusercontent.com/{reg['repository']}/{reg['revision']}/{path}"
            with urllib.request.urlopen(url,timeout=90) as r:
                raw=r.read(item["bytes"]+1)
        files[name]=validate(item,raw)
    if b"CC0 1.0 Universal Public Domain Dedication" not in files["LICENSE.md"] or b"G. C. Macaulay" not in files["content.opf"]:
        raise ValueError("Rights or attribution absent")
    raw,stats=tei(reg,files)
    output.mkdir(parents=True,exist_ok=True)
    for name,payload in files.items():
        dest=output/"original"/name
        dest.parent.mkdir(parents=True,exist_ok=True)
        dest.write_bytes(payload)
    (output/"en-tei.xml").write_bytes(raw)
    archive = output/"source-xhtml.zip"
    with zipfile.ZipFile(archive,"w",compression=zipfile.ZIP_STORED) as z:
        for item in sorted(reg["files"],key=lambda x:x["path"]):
            info=zipfile.ZipInfo(item["path"],date_time=(1980,1,1,0,0,0))
            info.create_system=3
            info.external_attr=0o100644<<16
            z.writestr(info,files[Path(item["path"]).name])
    archive_raw=archive.read_bytes()
    stats.update(tei_bytes=len(raw),tei_sha256=sha(raw),original_bytes=sum(map(len,files.values())),
                 archive_bytes=len(archive_raw),archive_sha256=sha(archive_raw))
    if "expected_output" in reg and stats!=reg["expected_output"]:
        raise ValueError("Derived output pin mismatch")
    return stats


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--output",type=Path,required=True)
    p.add_argument("--cache",type=Path)
    a=p.parse_args()
    print(json.dumps(prepare(json.loads(REGISTRY.read_bytes()),a.output,a.cache)))
