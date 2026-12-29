#!/usr/bin/env python3
"""Propose only exact, unique source-ID correspondences; never lexical gold."""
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
    for el in body.iter(Q(tag)):
        if types is not None and el.get("type") not in types:
            continue
        ident = el.get(XML_ID, "")
        m = REF.search(ident.strip())
        if not m:
            rejected.append(ident)
            continue
        candidates[m[1]].append(ident)
    unique = {k:v[0] for k,v in candidates.items() if len(v)==1}
    duplicate = {k:v for k,v in candidates.items() if len(v)>1}
    return unique, duplicate, rejected


def compare(left,right):
    l,ld,lr = left
    r,rd,rr = right
    order = lambda k: tuple(map(int,k.split(".")))
    return dict(status="unreviewed-exact-reference-candidates",
                candidates=[dict(reference=k,left_xml_id=l[k],right_xml_id=r[k])
                            for k in sorted(l.keys()&r.keys(),key=order)],
                left_only=sorted(l.keys()-r.keys(),key=order),
                right_only=sorted(r.keys()-l.keys(),key=order),
                left_duplicate=ld,right_duplicate=rd,left_unparsed=lr,right_unparsed=rr,
                note="Same numbered source references are candidates only; variants, numbering shifts and unmatched passages require scholarly review.")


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
