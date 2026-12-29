#!/usr/bin/env python3
"""Publish the independently cleared Macaulay edition; original ZIP and TEI."""
import argparse
import json
import re
import urllib.request
from pathlib import Path
import tempfile

from mtp_standard_ebooks import REGISTRY, prepare, sha, validate
from mirror_dcgas_arabic import merge, publish

PREFIX="mtp-macaulay-1890"
PIN=REGISTRY.with_name("mtp_macaulay_revision.json")
REV=re.compile(r"[a-f0-9]{40}")
BASE="https://huggingface.co/datasets/cstr/crispfolio-sources/resolve/"


def records(reg):
    stats=reg["expected_output"]
    a,w,s="herodotus","histories","standard-ebooks-macaulay-"+reg["revision"][:12]
    sid=f"{a}/{w}/{s}"
    credit=f"{reg['edition']}; Standard Ebooks contributors (CC0 1.0); {reg['source_url']}; {reg['repository']}@{reg['revision']}"
    scope="All nine books and preface with 1,454 notes; source anchor 7.35 absent. Explicit source anchors only. Original XHTML retained; TEI flattens inline typography and web hyperlinks."
    shared=dict(licence="CC0-1.0",tier="A",credit=credit,quality="edited-transcription",notes=scope)
    author=dict(id=a,name="Herodotus",works_path=f"authors/{a}/works")
    work=dict(id=f"{a}/{w}",author=a,work=w,title="Histories",directory=f"authors/{a}/works/{w}")
    source=dict(id=sid,author=a,work=w,source=s,title="Histories — Macaulay",edition=reg["edition"],
        translator=reg["translator"],publisher="Standard Ebooks",url=reg["source_url"],collection=PREFIX,
        rights=dict(uri="https://creativecommons.org/publicdomain/zero/1.0/",evidence=reg["rights"]),**shared)
    for variant,filename,fmt,bytes_key,sha_key in (
        ("en-tei","en-tei.xml","xml","tei_bytes","tei_sha256"),
        ("source-xhtml","source-xhtml.zip","zip","archive_bytes","archive_sha256")):
        v=dict(id=f"{sid}/{variant}",author=a,work=w,source=s,variant=variant,language="en",
            format=fmt,path=f"authors/{a}/works/{w}/{s}/{filename}",bytes=stats[bytes_key],
            sha256=stats[sha_key],source_url=reg["source_url"],**shared)
        yield dict(authors=author,works=work,sources=source,variants=v)


def stage(reg, output, cache=None):
    rows=list(records(reg))
    with tempfile.TemporaryDirectory() as d:
        local=Path(d)
        prepare(reg,local,cache)
        for row in rows:
            v=row["variants"]
            path=output/v["path"]
            data=(local/path.name).read_bytes()
            if (len(data),sha(data))!=(v["bytes"],v["sha256"]):
                raise ValueError("Derived pin mismatch")
            path.parent.mkdir(parents=True,exist_ok=True)
            if path.exists() and path.read_bytes()!=data:
                raise ValueError("Immutable local collision")
            path.write_bytes(data)
    return rows


def restore(output,tables,registry=REGISTRY):
    raw=registry.read_bytes()
    rows=list(records(json.loads(raw)))
    paths=[output/r["variants"]["path"] for r in rows]
    audits=list((output/"audit").glob(PREFIX+"-*.json"))
    ids={r["variants"]["id"] for r in rows}
    previous=output/"catalog"/"variants.jsonl"
    indexed=previous.exists() and any(json.loads(line)["id"] in ids
        for line in previous.read_text().splitlines() if line.strip())
    if not audits and not any(p.exists() for p in paths) and not indexed:
        return 0
    expected=output/"audit"/(PREFIX+"-"+sha(raw)+".json")
    if audits!=[expected] or expected.read_bytes()!=raw:
        raise ValueError("Missing or altered batch audit")
    for row,path in zip(rows,paths):
        v=row["variants"]
        data=path.read_bytes()
        if (len(data),sha(data))!=(v["bytes"],v["sha256"]):
            raise ValueError("Altered Macaulay payload")
    merge(tables,{},rows)
    return len(rows)


def verify(registry,read):
    raw=registry.read_bytes()
    rows=list(records(json.loads(raw)))
    if read("audit/"+PREFIX+"-"+sha(raw)+".json")!=raw:
        raise ValueError("Registry mismatch")
    tables={}
    for table in ("authors","works","sources","variants","manifest"):
        path="manifest.jsonl" if table=="manifest" else f"catalog/{table}.jsonl"
        items=[json.loads(line) for line in read(path).splitlines() if line.strip()]
        idx={v["id"]:v for v in items}
        if len(idx)!=len(items):
            raise ValueError("Duplicate catalogue row")
        tables[table]=idx
    for row in rows:
        v,s=row["variants"],row["sources"]
        a=tables["authors"][row["authors"]["id"]]
        w=tables["works"][row["works"]["id"]]
        nested=dict(id=v["id"],author=a,work=w,source=s,
                    variant={k:x for k,x in v.items() if k not in ("author","work","source")})
        if (w["author"]!=a["id"] or tables["sources"][s["id"]]!=s
                or tables["variants"][v["id"]]!=v or tables["manifest"][v["id"]]!=nested):
            raise ValueError("Catalogue mismatch")
        data=read(v["path"])
        if (len(data),sha(data))!=(v["bytes"],v["sha256"]):
            raise ValueError("Payload mismatch")
    return len(rows)


def rows(root=REGISTRY.parent):
    raw=(root/REGISTRY.name).read_bytes()
    pin=root/PIN.name
    if not pin.exists():
        return
    receipt=json.loads(pin.read_bytes())
    rev=receipt.get("hf_revision","")
    if receipt.get("registry_sha256")!=sha(raw) or not REV.fullmatch(rev):
        raise ValueError("Missing immutable Macaulay receipt")
    reg=json.loads(raw)
    v=next(r["variants"] for r in records(reg) if r["variants"]["format"]=="xml")
    cells=["tlg0016.tlg001.macaulay-eng1","en",max(1,round(v["bytes"]/1000)),
        "Herodotus","Histories",reg["edition"],"|".join((v["path"],rev,v["sha256"])),
        v["licence"],v["credit"],"plain","","","",v["notes"].replace("Explicit source anchors only.",
            "The reader separates 7.35 at Xerxes’ reaction using both Godley editions."),reg["source_url"]]
    yield [re.sub(r"\s+"," ",str(cell)).strip() for cell in cells]


def verify_remote(rev,registry=REGISTRY):
    if not REV.fullmatch(rev):
        raise ValueError("Immutable HF revision required")
    def read(path):
        url=BASE+rev+"/"+path
        req=urllib.request.Request(url,headers={"User-Agent":"CrispFolio historical text verifier/1.0"})
        with urllib.request.urlopen(req,timeout=120) as res:
            data=res.read(100_000_001)
        if len(data)>100_000_000:
            raise ValueError("Excessive remote payload")
        return data
    count=verify(registry,read)
    print(json.dumps(dict(hf_revision=rev,registry_sha256=sha(registry.read_bytes()),
        witnesses=count,verification="Complete TEI, original archive, audit, catalogue and manifest readback")))


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument("--output",type=Path)
    p.add_argument("--verify-revision")
    p.add_argument("--cache",type=Path)
    p.add_argument("--publish",action="store_true")
    a=p.parse_args()
    if a.verify_revision:
        verify_remote(a.verify_revision)
        return
    if not a.output:
        p.error("--output required")
    raw=REGISTRY.read_bytes()
    rows=stage(json.loads(raw),a.output,a.cache)
    print("Validated",len(rows),"Macaulay variants",flush=True)
    if a.publish:
        publish(a.output,rows,raw,audit_prefix=PREFIX,message="Herodotus Macaulay 1890, independently cleared Tier A")


if __name__=="__main__":
    main()
