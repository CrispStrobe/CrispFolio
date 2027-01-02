#!/usr/bin/env python3
"""Mirror individually reviewed SARIT text witnesses; preserve exact XML and licence."""
import argparse
from collections import Counter
import hashlib
import json
from pathlib import Path
import re
import xml.etree.ElementTree as ET

from mirror_dcgas_arabic import merge, publish
from mirror_indic_pg import get_source, git_blob

REGISTRY = Path(__file__).with_name("indic_sarit_b03.json")
PREFIX = "indic-sarit-b03"
BATCHES = {"b03": (REGISTRY, PREFIX), "b04": (REGISTRY.with_name("indic_sarit_b04.json"), "indic-sarit-b04")}
Q = lambda t: "{http://www.tei-c.org/ns/1.0}" + t
XML_LANG = "{http://www.w3.org/XML/1998/namespace}lang"

def sha(raw):
    return hashlib.sha256(raw).hexdigest()

def validate(row, raw):
    if (len(raw), sha(raw), git_blob(raw)) != (row["bytes"], row["sha256"], row["git_blob"]):
        raise ValueError("Pinned XML changed")
    if b"<!DOCTYPE" in raw or b"<!ENTITY" in raw:
        raise ValueError("Unexpected XML declarations")
    root = ET.fromstring(raw)
    if root.tag != Q("TEI"):
        raise ValueError("Not TEI")
    header, text = root.find(Q("teiHeader")), root.find(Q("text"))
    if header is None or text is None:
        raise ValueError("Missing header or text")
    body = text.find(Q("body"))
    availability = header.find(".//"+Q("availability"))
    version = row["licence"].rsplit("-", 1)[1]
    if row["licence"] not in ("CC-BY-SA-3.0", "CC-BY-SA-4.0") or availability is None or not any(
        el.get("target", "").rstrip("/") in (f"http://creativecommons.org/licenses/by-sa/{version}", f"https://creativecommons.org/licenses/by-sa/{version}") for el in availability.iter()):
        raise ValueError("Individual source licence absent")
    if body is None or text.get(XML_LANG) != row["source_language_tag"] or any(el.tag.startswith("{http://www.w3.org/2001/XInclude}") for el in body.iter()):
        raise ValueError("Text structure or language changed")
    counts = dict(Counter(el.tag.split("}")[-1] for el in body.iter()))
    if counts != row["body_counts"] or not "".join(body.itertext()).strip():
        raise ValueError("Text extent changed")

def record(r, prefix=PREFIX):
    a,w,s = (r[k] for k in ("author_id","work_id","source_id"))
    if not all(re.fullmatch(r"[a-z0-9][a-z0-9-]*", v) for v in (a,w,s)) or r["language"] not in ("sa","pra") or r["tier"] != "B":
        raise ValueError("Invalid catalogue identity")
    variant = r["language"]+"-tei"
    sid = f"{a}/{w}/{s}"
    path = f"authors/{a}/works/{w}/{s}/{variant}.xml"
    if path != r["path"] or s != "sarit-"+r["sha256"][:12]:
        raise ValueError("Invalid path")
    credit = f"{r['credit']}; {r['edition']}; {r['licence']}; {r['source_url']}"
    shared = dict(licence=r["licence"],tier="B",credit=credit,notes=r["scope"],quality=r["quality"])
    return dict(authors=dict(id=a,name=r["author"],works_path=f"authors/{a}/works"),
                works=dict(id=f"{a}/{w}",author=a,work=w,title=r["title"],directory=f"authors/{a}/works/{w}"),
                sources=dict(id=sid,author=a,work=w,source=s,title=r["title"],edition=r["edition"],publisher="SARIT",url=r["source_url"],collection=prefix,rights=dict(uri="https://creativecommons.org/licenses/by-sa/"+r["licence"].rsplit("-",1)[1]+"/",evidence=("Individual TEI availability; independently reviewed historical edition or manuscript" if prefix == PREFIX else "Individual TEI availability; reviewed edition, scope and explicit licence grant")),**shared),
                variants=dict(id=sid+"/"+variant,author=a,work=w,source=s,variant=variant,path=path,language=r["language"],script=r["script"],format="xml",bytes=r["bytes"],sha256=r["sha256"],source_url=r["source_url"],**shared))

def restore_batch(output,tables,registry,prefix):
    audit=registry.read_bytes()
    reg=json.loads(audit)
    paths=[output/r["path"] for r in reg["works"]]
    audits=list((output/"audit").glob(prefix+"-*.json"))
    if not audits and not any(p.exists() for p in paths):
        previous=output/"catalog"/"variants.jsonl"
        wanted={r["path"] for r in reg["works"]}
        if previous.is_file() and any(json.loads(line).get("path") in wanted for line in previous.read_text(encoding="utf-8").splitlines() if line.strip()):
            raise ValueError("Missing previously indexed SARIT payload")
        return 0
    if len(audits)!=1 or audits[0].name!=prefix+"-"+sha(audit)+".json" or audits[0].read_bytes()!=audit:
        raise ValueError("Missing or changed SARIT audit")
    rows=[]
    for r,p in zip(reg["works"],paths):
        validate(r,p.read_bytes())
        rows.append(record(r,prefix))
    merge(tables,{},rows)
    return len(rows)

def restore(output,tables):
    return sum(restore_batch(output,tables,registry,prefix) for registry,prefix in BATCHES.values())

def main():
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--output",type=Path,required=True)
    parser.add_argument("--publish",action="store_true")
    parser.add_argument("--batch",choices=BATCHES,default="b03")
    args=parser.parse_args()
    registry,prefix=BATCHES[args.batch]
    audit=registry.read_bytes()
    rows=[]
    for row in json.loads(audit)["works"]:
        raw=get_source(dict(id=row["file"],source_repository=row["source_repository"],source_git_blob=row["git_blob"],source_bytes=row["bytes"]))
        validate(row,raw)
        rec=record(row,prefix)
        path=args.output/row["path"]
        path.parent.mkdir(parents=True,exist_ok=True)
        if path.exists() and path.read_bytes()!=raw:
            raise ValueError("Refusing to overwrite staged XML")
        path.write_bytes(raw)
        rows.append(rec)
    print("Verified",len(rows),"Indic original-language witnesses;",sum(r["variants"]["bytes"] for r in rows),"bytes",flush=True)
    if args.publish:
        publish(args.output,rows,audit,audit_prefix=prefix,message=f"Add {len(rows)} original-language SARIT TEI witnesses ({prefix})")

if __name__=="__main__":
    main()
