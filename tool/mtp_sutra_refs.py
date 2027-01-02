#!/usr/bin/env python3
"""Compare unique, explicitly labelled sūtras with the Bhoja Book IV offset."""
import argparse
from collections import defaultdict
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET

from mirror_mtp_sarit import REGISTRY, validate, Q

XML_ID = "{http://www.w3.org/XML/1998/namespace}id"
REF = re.compile(r"\.sū\.(\d+\.\d+)\.?\Z")


def index(root, tag, types=None):
    candidates = defaultdict(list)
    rejected = []
    body = root.find(".//"+Q("body"))
    if tag == "div":
        labels = {"1.18": "||samādhi 18||", "2.15": "||sādhana 15||", "4.1": "||kaivalya 1||"}
        for para in body.iter(Q("p")):
            if not len(para) or para[-1].tag != Q("seg") or para[-1].get("type") != "sutra":
                continue
            seg = para[-1]
            ident = seg.get(XML_ID, "")
            number = ident.strip().removeprefix("rājamārtaṇḍa.sū.")
            if ident.startswith("rājamārtaṇḍa.sū.") and labels.get(number) == (seg.tail or "").strip():
                candidates[number].append(ident)
    for el in body.iter(Q(tag)):
        ident = el.get(XML_ID, "")
        untyped = ident == "rājamārtaṇḍa.sū.2.19" and el.get("type") is None
        if not untyped and types is not None and el.get("type") not in types:
            continue
        paragraphs = el.findall(Q("p"))
        if len(paragraphs) != 1:
            rejected.append(ident)
            continue
        printed = "".join(paragraphs[0].itertext()).strip()
        m = REF.search(ident.strip())
        number = m[1] if m else None
        corrections = {
            "pātañjalayogaśāstra.sū.": ("[YS 2.33]", "2.33"),
            "rājamārtaṇḍa.sū.1.4.": ("||samādhi 48||", "1.48"),
            "rājamārtaṇḍa.sū.2.3.": ("||sādhana 30||", "2.30"),
            "rājamārtaṇḍa.sū.2.4.": ("||sādhana 49||", "2.49"),
        }
        if ident.strip() in corrections:
            suffix, corrected = corrections[ident.strip()]
            if printed.endswith(suffix):
                number = corrected
        if not number or (untyped and not printed.endswith("||sādhana 19||")):
            rejected.append(ident)
            continue
        candidates[number].append(ident)
    unique = {k:v[0] for k,v in candidates.items() if len(v)==1}
    duplicate = {k:v for k,v in candidates.items() if len(v)>1}
    return unique, duplicate, rejected


def compare(left,right):
    l,ld,lr = left
    r,rd,rr = right
    order = lambda k: tuple(map(int,k.split(".")))
    pairs = []
    remaining = set(r)
    for k in sorted(l, key=order):
        book, n = order(k)
        if book == 4 and n == 16:
            continue
        key = f"4.{n-1}" if book == 4 and n > 16 else k
        if key in remaining:
            pairs.append(dict(reference=k, right_reference=key,
                              left_xml_id=l[k], right_xml_id=r[key]))
            remaining.remove(key)
    return dict(status="unreviewed-structural-candidates", candidates=pairs,
                left_only=sorted(l.keys()-{p["reference"] for p in pairs},key=order),
                right_only=sorted(remaining,key=order),
                left_duplicate=ld,right_duplicate=rd,left_unparsed=lr,right_unparsed=rr,
                note="Bhoja 4.16–33 corresponds to Bhāṣya 4.17–34. Includes three explicitly labelled inline quotations.")


def report(cache):
    entries = json.loads(REGISTRY.read_bytes())["works"]
    docs = {r["file"]:validate(r,(cache/r["file"]).read_bytes()) for r in entries
            if r["file"] in ("patanjalayogasastra.xml","bhoja-rajamartanda.xml")}
    return compare(index(docs["patanjalayogasastra.xml"],"quote",{"sutra","base-text"}),
                   index(docs["bhoja-rajamartanda.xml"],"div",{"sūtra","sutra"}))


if __name__=="__main__":
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("cache", type=Path)
    p.add_argument("output", type=Path)
    a=p.parse_args()
    a.output.write_text(json.dumps(report(a.cache),ensure_ascii=False,indent=2)+"\n")
